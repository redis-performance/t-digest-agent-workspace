/* Standalone reproductions of the findings in security/FINDINGS.md, one per number.
 *
 *   cc -O1 -g -I t-digest-c/src security/repros/repro.c t-digest-c/src/tdigest.c -lm -o build/repro
 *   build/repro 3          # one finding, 1..9
 *
 * Each case prints what it observed and ends with one of:
 *   REPRODUCED      the wrong behaviour is visible in the output, with or without a sanitizer
 *   NEEDS-SANITIZER an out-of-bounds read with no visible symptom; build with
 *                   -fsanitize=address to see it (F1 only)
 *   NOT REPRODUCED  nothing wrong is visible in this build
 * F2 crashes the process (SIGSEGV) when it reproduces. Written 2026-12-03 from the snippets in
 * FINDINGS.md; see security/repros/README.md for what each printed and on which library.
 */
#include <errno.h>
#include <limits.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "tdigest.h"

static td_histogram_t *g; /* freed by verdict(), so a sanitizer build reports only the finding */

static int verdict(int reproduced) {
    td_free(g ? g : td_new(1));
    puts(reproduced ? "REPRODUCED" : "NOT REPRODUCED");
    return 0;
}

static td_histogram_t *fifty(void) {
    td_histogram_t *h = g = td_new(100);
    for (int i = 0; i < 50; i++) td_add(h, i, 1);
    td_compress(h);
    return h;
}

int main(int argc, char **argv) {
    const int f = argc > 1 ? atoi(argv[1]) : 0;
    switch (f) {
    case 1: { /* td_centroids_weight_at: no bounds check */
        td_histogram_t *h = g = td_new(1);
        for (int i = 0; i < 20; i++) td_add(h, i, 1);
        td_compress(h);
        const int pos = h->cap + 1000;
        printf("cap=%d, reading weight at index %d\n", h->cap, pos);
        volatile long long w = td_centroids_weight_at(h, pos);
        printf("returned %lld (0 would be a bounds-checked answer)\n", (long long)w);
        td_free(h);
        puts("NEEDS-SANITIZER");
        return 0;
    }
    case 2: /* td_free(NULL) */
        puts("calling td_free(NULL); a crash here is the finding");
        fflush(stdout);
        td_free(NULL);
        puts("NOT REPRODUCED");
        return 0;
    case 3: { /* negative weight accepted */
        td_histogram_t *h = g = td_new(100);
        const int rc = td_add(h, 1.0, -1);
        printf("td_add(h, 1.0, -1) = %d, td_size = %lld\n", rc, td_size(h));
        return verdict(rc == 0 && td_size(h) < 0);
    }
    case 4: { /* LLONG_MAX weight corrupts merged_weight */
        td_histogram_t *h = g = td_new(100);
        const int rc = td_add(h, 1.0, LLONG_MAX);
        const int rc2 = td_compress(h);
        printf("td_add(LLONG_MAX) = %d, td_compress = %d, td_size = %lld\n", rc, rc2, td_size(h));
        return verdict(rc == 0 && td_size(h) != LLONG_MAX);
    }
    case 5: { /* compression cast before validation */
        const double bad[] = {NAN, -1.0, 1e300, INFINITY};
        int accepted = 0;
        for (int i = 0; i < 4; i++) {
            td_histogram_t *h = td_new(bad[i]);
            printf("td_new(%g) = %s\n", bad[i], h ? "a histogram" : "NULL");
            accepted += h != NULL;
            if (h) td_free(h);
        }
        if (accepted) return verdict(1);
        puts("every value was rejected in this build. In the pinned library the cast that decides");
        puts("it is undefined behaviour: clang -fsanitize=float-cast-overflow reports it.");
        puts("NOT REPRODUCED");
        return 0;
    }
    case 6: { /* capacity truncated into int. Maps tens of GB of untouched memory. */
        td_histogram_t *h = g = td_new(482262595.7431832);
        if (!h) {
            puts("td_new(482262595.74) = NULL (rejected, or the allocation was refused)");
            puts("NOT REPRODUCED");
            return 0;
        }
        const int rc = td_add(h, 1.0, 1);
        printf("td_new(482262595.74) succeeded, cap = %d, td_add = %d\n", h->cap, rc);
        return verdict(h->cap < 0);
    }
    case 7: { /* td_quantiles does not validate q */
        td_histogram_t *h = g = fifty();
        const double q[2] = {-5.0, 2.0};
        double out[2] = {0, 0};
        td_quantiles(h, q, out, 2);
        printf("q=-5: td_quantile=%g td_quantiles=%g\n", td_quantile(h, -5.0), out[0]);
        printf("q= 2: td_quantile=%g td_quantiles=%g\n", td_quantile(h, 2.0), out[1]);
        return verdict(!isnan(out[0]) || !isnan(out[1]));
    }
    case 8: { /* td_quantile(NaN) */
        td_histogram_t *h = g = fifty();
        const double v = td_quantile(h, NAN);
        printf("td_quantile(h, NaN) = %g\n", v);
        return verdict(!isnan(v));
    }
    case 9: { /* td_cdf interpolation overflows */
        td_histogram_t *h = g = td_new(5);
        const double m[5] = {-5.4861240738980503e+303, -255000000000.0, -6.5017667844522977,
                             2241.166666666667, 13300};
        const long long w[5] = {16712194, 65536, 283, 6, 1};
        memcpy(h->nodes_mean, m, sizeof m);
        memcpy(h->nodes_weight, w, sizeof w);
        h->merged_nodes = 5;
        h->unmerged_nodes = 0;
        h->merged_weight = 16778020;
        h->unmerged_weight = 0;
        h->min = m[0];
        h->max = m[4];
        const double c = td_cdf(h, -5.4312628331590698e+303);
        printf("td_cdf = %g (a probability must be in [0, 1])\n", c);
        return verdict(!(c >= 0.0 && c <= 1.0));
    }
    default:
        fprintf(stderr, "usage: %s <finding 1..9>\n", argv[0]);
        return 2;
    }
}
