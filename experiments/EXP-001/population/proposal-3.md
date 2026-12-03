**Hypothesis**

On `BM_td_quantile_lognormal_dist/500/10000000`, an exact integer scan of doubled centroid midpoints will reduce median CPU time by more than the 18.31% A/A floor by removing per-pair integer-to-double conversions and the floating-point accumulation dependency.

**Change**

In `t-digest-c/src/tdigest.c`, add a scalar-scan flag to `td_internal_iterate_centroids_to_index`. Pass true from `td_quantile` and false from `td_quantiles`. After the existing right-edge checks and immediately before the existing centroid loop, add this scan for the scalar caller. Use `<stdint.h>` for the unsigned arithmetic.

```c
if (scalar_scan && index >= 1.0 && index < 0x1p52) {
    const uint64_t limit = UINT64_C(1) << 53;
    const uint64_t threshold = (uint64_t)(index * 2.0);
    uint64_t current = (uint64_t)h->nodes_weight[0];
    if (current <= limit) {
        uint64_t midpoint = current;
        int i = 0;
        for (; i < total_centroids - 1; ++i) {
            const uint64_t next = (uint64_t)h->nodes_weight[i + 1];
            const uint64_t boundary = midpoint + current + next;
            if ((boundary | next) > limit || boundary > threshold) {
                break;
            }
            midpoint = boundary;
            current = next;
        }
        *weightSoFar = (double)midpoint * 0.5;
        *node_pos = i;
    }
}
```

The existing loop resumes at the first pair that may bracket the quantile or whose arithmetic falls outside the exact domain. Every skipped pair uses nonnegative weights and a doubled midpoint at most `2^53`. Within that domain, the original additions and halvings are exact, and `boundary > floor(2 * index)` preserves the original strict comparison. The unsigned guard rejects negative or oversized next weights, including when the unsigned sum wraps. Endpoint handling, singleton handling, and interpolation continue through the existing code.

**Expected effect and where**

Predict 20–35% lower CPU time on the primary `/500/10000000` row and 10–30% on `/100` through `/400`, with greater gains where more centroid pairs are scanned. These are estimates. The CPU Performance Engineering consultation at revision `3f2337bf7cb1` surfaced dependency-chain evidence from Apple M4 Pro and supplied no direct evidence for the magnitude on this Intel P-core.

**Risk**

The added integer guard and second comparison may offset the savings, especially for short scans. A compiler could also leave the scalar flag as a runtime branch in the batched caller. Check both callers in the release disassembly.

**How to prove it wrong**

Run the correctness gate, then compare baseline and candidate outputs at centroid boundaries and their adjacent representable quantiles, including singleton pairs, NaN quantiles, and weights crossing the fast scan’s exactness limit. Run the pinned interleaved A/B benchmark and reject the hypothesis if the `/500` gain is at or below 18.31% or another row regresses beyond its floor plus one percentage point. Compare release disassembly to verify that the hot scan uses integer accumulation without per-pair conversions. Independent sampling of the timed binaries, if available, should show less CPU time in the scalar scan. With counters unavailable, the strongest verdict is PARK.
