## Hypothesis

Specializing the centroid scan for scalar queries will reduce median CPU time for `BM_td_quantile_lognormal_dist/500/10000000` by more than its 18.31% A/A noise floor by keeping the cursor and accumulated weight in registers and moving mean loads out of the scan.

## Change

In `t-digest-c/src/tdigest.c`, retain `td_internal_iterate_centroids_to_index` for `td_quantiles`. Add a `static inline double td_internal_scalar_quantile(const td_histogram_t *h, double index, double left_centroid_weight, int total_centroids)` immediately before `td_quantile`.

Copy the shared helper’s endpoint checks and final interpolation into the scalar helper, keeping their expressions and order. Move the load of `right_centroid_mean` to the two branches that use it. Replace the pointer-backed loop with the following structure, using the existing singleton checks and interpolation body where indicated. In that body, substitute the local `weight_so_far` for `*weightSoFar` and `next_center` for `*weightSoFar + dw`.

```c
double weight_so_far = left_centroid_weight / 2;
double node_weight = left_centroid_weight;
for (int i = 0; i < total_centroids - 1; ++i) {
    const double node_weight_next = (double)h->nodes_weight[i + 1];
    const double dw = (node_weight + node_weight_next) / 2;
    const double next_center = weight_so_far + dw;

    if (next_center > index) {
        const double node_mean = h->nodes_mean[i];
        const double node_mean_next = h->nodes_mean[i + 1];
        /* Existing singleton checks and interpolation. */
    }
    weight_so_far = next_center;
    node_weight = node_weight_next;
}
```

In `td_quantile`, replace the two cursor locals and the call at the end with `return td_internal_scalar_quantile(h, index, left_centroid_weight, n);`.

## Expected effect and where

Estimate 20–25% lower CPU time on the `/500/10000000` row and 10–25% lower across the other four rows. Higher centroid counts give repeated scan steps a larger share of query time. These are predictions for Codex (GPT-6, runtime version undisclosed), with the largest uncertainty coming from how much of the same optimization the baseline compiler already performs.

## Risk

The baseline compiler may already sink the mean loads or specialize the scalar call, leaving little room for improvement. The second scan body also increases maintenance cost. Preserve the strict `next_center > index` comparison, the original floating-point operation order, and both singleton comparison operators. These details determine the result at exact centroid boundaries.

## How to prove it wrong

Run the correctness gate and compare scalar results at centroid centers, their immediate floating-point neighbors, singleton boundaries, and both tails. Compare release disassembly to see whether the candidate’s continuing scan avoids cursor stores and uses one weight load per iteration. Reject if the primary row improves by 18.31% or less, or another row regresses by more than its floor plus one percentage point. If timing clears the gate, seek independent confirmation from sample attribution in the timed binaries. Counter access on this machine limits the strongest verdict to PARK.
