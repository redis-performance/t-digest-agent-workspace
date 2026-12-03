**Hypothesis**

Carrying the converted next-centroid weight forward and keeping the scan cursor in locals will reduce CPU time for `BM_td_quantile_lognormal_dist/500/10000000` by at least 20% by removing redundant weight loads and conversions from the steady-state scan.

**Change**

In `td_internal_iterate_centroids_to_index`, leave the endpoint checks and final interpolation in place. Replace the loop setup with local `int i = *node_pos` and `double cumulative_weight = *weightSoFar`. If `i < total_centroids - 1`, initialize `double node_weight = (double)h->nodes_weight[i]` and enter a `do` loop:

```c
const double node_weight_next = (double)h->nodes_weight[i + 1];
const double dw = (node_weight + node_weight_next) / 2;
const double next_cumulative_weight = cumulative_weight + dw;
```

If `next_cumulative_weight > index`, write `i` and `cumulative_weight` to the cursor pointers, load the two centroid means, and run the existing singleton and interpolation logic. In that logic use `cumulative_weight` for `*weightSoFar` and `next_cumulative_weight` for `*weightSoFar + dw`. Otherwise assign `cumulative_weight = next_cumulative_weight`, `node_weight = node_weight_next`, and increment `i`. Continue while `i < total_centroids - 1`. Write the final cursor values to the pointers before the existing final interpolation. Keep the strict `>` comparison and the original floating-point addition order.

**Expected effect and where**

The compression-500 row is the primary target. I expect 20–25% lower CPU time there against its 18.31% A/A floor. I expect 5–20% lower CPU time on rows 100–400, with smaller gains where each query scans fewer centroids.

**Risk**

The compiler may already eliminate redundant work when it specializes the helper for scalar calls, and the cumulative addition still serializes the scan. The batched caller reuses the cursor on every query, so the writebacks must record the current centroid on a match and the exhausted cursor on fallthrough.

**How to prove it wrong**

Run the release and sanitizer correctness gate with fuzz replay. Compare scalar and batched results at exact centroid boundaries, immediately adjacent quantiles, singleton transitions, and exhaustion. Inspect the timed binaries for one new weight load and conversion per steady-state iteration. Reject on any correctness difference, a primary gain at or below the 18.31% floor, or a regression above the applicable floor plus one percentage point. Confirm the mechanism independently with a sampling profile of the timed binaries if counters become available. A timing pass with counters unavailable can reach PARK.
