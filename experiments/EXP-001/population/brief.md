# EXP-001 — Scalar quantile read path

Coordinator: Codex (GPT-6, runtime version undisclosed). One person-supplied idea: reduce CPU time in the scalar `td_quantile` path. In the reference folded profile `baselines/profiles/td_quantile_lognormal_dist.folded`, `td_quantile` accounted for 45.6% of self samples. That profile is from the reference machine. The pinned baseline is `fa47431`.

Machine: Intel(R) Core(TM) Ultra 7 155U (x86_64), logical CPU 2, performance core (P); cpu_core CPUs are 0-3, SMT siblings 2-3, governor powersave. Busy laptop, load averages at start ['7.49', '4.04', '3.96'] and finish ['10.00', '5.75', '4.57']. `perf_event_paranoid=4`, with no root. Scope: filter `^BM_td_quantile_lognormal_dist/`, three rounds each for A/A and interleaved A/B, CPU 2 throughout. The benchmark uses a random seed per process. There are no prior population rounds recorded.

Baseline A/A CPU-time medians and per-row floors:

```text
A/A (same build twice): a=base  b=base  rounds=3  metric=cpu_time, median over rounds
delta = b vs a on time: negative is faster. spread = (max-min)/median over the rounds.

row                                               a median        b median  spread a%  spread b%   delta %  noise floor %
BM_td_quantile_lognormal_dist/100/10000000    6.347e+08 ns    7.532e+08 ns      39.83      10.19    +18.68  19.91
BM_td_quantile_lognormal_dist/200/10000000    9.416e+08 ns    9.624e+08 ns      31.00      22.87     +2.21  15.50
BM_td_quantile_lognormal_dist/300/10000000    1.119e+09 ns    1.019e+09 ns      15.08      37.31     -8.96  18.66
BM_td_quantile_lognormal_dist/400/10000000    1.196e+09 ns    1.584e+09 ns      20.32      37.08    +32.44  32.44
BM_td_quantile_lognormal_dist/500/10000000    1.437e+09 ns     1.42e+09 ns      36.63      29.72     -1.18  18.31
```

One change under `t-digest-c/src/` only. Preserve the public API and results, evaluation semantics at centroid boundaries, and behavior relied on by the batched path. The upstream changes to sorting (including duplicate-input mitigation), `td_add` non-finite checks, capacity logic, `td_free`, CI and test builds are off limits. Referee files are immutable. Apply the acceptance rule in AGENTS.md (optimization loop): pass the correctness gate, target improvement at least 2% and beyond its noise floor, no other row regressing by more than its floor plus 1%, and independent empirical confirmation for ACCEPT. With unavailable counters the strongest verdict is PARK. Nominate your primary target row if your prediction is specific to one size.

Return exactly one proposal with the headings **Hypothesis** (one falsifiable sentence), **Change** (precise lines or diff), **Expected effect and where** (rows and magnitude), **Risk**, and **How to prove it wrong**. You have read-only access to library source and referee code. Do not read other experiment records or edit files. Propose a change in enough detail that the coordinator can apply it without making design choices.
