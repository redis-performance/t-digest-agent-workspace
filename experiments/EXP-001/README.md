# EXP-001 — Integer centroid scan for scalar quantile (2026-12-03) · **REJECT**

**Agent.** Codex, GPT-6 (runtime build and token usage undisclosed). All three population members inherited the coordinator's model.

**Population.** [Brief](population/brief.md), [proposal 1](population/proposal-1.md), [proposal 2](population/proposal-2.md), [proposal 3](population/proposal-3.md), and [ballots and aggregate](population/votes.md). Proposal 3 won on the rank sum, lowest outright: 2 (ranks 1 and 1), against 3 for proposal 2 (ranks 2 and 1) and 4 for proposal 1 (ranks 2 and 2). No blocking objections. No revision rounds. The three agents were started with `collaboration.spawn_agent({task_name:"proposer_N",fork_turns:"none",message:…})` for N=1, 2, 3. Their initial task context was the brief, with read access to relevant library and referee files. Voting resumed each of the same agents with `collaboration.followup_task({target:"proposer_N",message:…})`; each read the brief and the other two proposals. There was no shell command for agent execution. [Exact agent call arguments](population/agent-calls.md).

**Machine.** Intel Core Ultra 7 155U, x86-64, logical CPU 2 on a P-core, SMT siblings 2–3, powersave governor, turbo enabled. Other laptop work was active, with one-minute load averages of 7.49 → 10.00 for A/A and 5.12 → 3.83 for A/B. A/A ran at 01:38–01:39 UTC, A/B at 01:41–01:42 UTC. GCC 15.2.0, release `-O3 -DNDEBUG`. Full captures and build hashes are in the [A/A machine record](runs-aa/machine.json), [A/B machine record](runs-ab/machine.json), [base build record](build-base.txt) and [candidate build record](build-cand.txt).

**Consultation.** The CPU Performance Engineering MCP status and both coordinator questions succeeded. The consultation described access controls and did not establish the expected gain or verify a mechanism. [Calls, inputs, revision and retrieval limits](consultation.md).

**Hypothesis.** On `BM_td_quantile_lognormal_dist/500/10000000`, an exact integer scan of doubled centroid midpoints will reduce median CPU time by more than the 18.31% A/A floor by removing per-pair integer-to-double conversions and the floating-point accumulation dependency.

**Change.** The scalar caller enables an integer scan while doubled midpoints are within the exact domain. The existing loop handles the first pair the integer scan cannot skip and still handles the batched caller. Only `t-digest-c/src/tdigest.c` changed. [Patch](change.patch).

**Correctness.** `FUZZ=1 scripts/perf-gate.sh base` and `FUZZ=1 scripts/perf-gate.sh cand` both passed before their respective timing runs. Referee unchanged. Each ASan and release unit suite reported 20 tests, 5,002,006 assertions and zero failures. Fuzz corpus and regression replay had the same seven failing tests out of eight. The supplemental check matched 67,404 scalar results across 108 synthetic digests, including singleton and centroid boundaries, adjacent quantiles, NaN, and weights around the integer fast-scan limit. Comparisons required matching floating-point bits or two NaNs. [Base gate](gate-base.log), [candidate gate](gate-cand.log), [base replay set](fuzz-base.failed), [candidate replay set](fuzz-cand.failed), [boundary check](boundary-check.py).

**Noise floor.** Same build in both slots, alternated across rounds. Each row processes 10 million quantiles. Pair order for both A/A and A/B was a/b, b/a, a/b. The referee seeds each process separately. Raw JSON and logs are under `runs-aa/` and `runs-ab/`.

```bash
scripts/perf_bench.py run --cpu 2 --rounds 3 --filter '^BM_td_quantile_lognormal_dist/' --out experiments/EXP-001/runs-aa base base
scripts/perf_bench.py compare experiments/EXP-001/runs-aa
```

| Compression | A/A noise floor |
|---:|---:|
| 100 | 19.91% |
| 200 | 15.50% |
| 300 | 18.66% |
| 400 | 32.44% |
| 500 | 18.31% |

[A/A medians and spreads](compare-aa.txt).

**Benchmark and improvement decision.** All three proposals specified compression 500 as primary before A/B. Negative deltas are lower CPU time. The compare tool increases the A/A floor when either A/B slot has a larger half-spread.

```bash
scripts/perf_bench.py run --cpu 2 --rounds 3 --filter '^BM_td_quantile_lognormal_dist/' --out experiments/EXP-001/runs-ab base cand
scripts/perf_bench.py compare experiments/EXP-001/runs-ab --noise experiments/EXP-001/runs-aa
```

```text
A/B: a=base  b=cand  rounds=3  metric=cpu_time, median over rounds
delta = b vs a on time: negative is faster. spread = (max-min)/median over the rounds.

row                                               a median        b median  spread a%  spread b%   delta %  verdict
BM_td_quantile_lognormal_dist/100/10000000    5.856e+08 ns    5.094e+08 ns      26.71      60.91    -13.01  within noise (30.45%)
BM_td_quantile_lognormal_dist/200/10000000    8.197e+08 ns    6.454e+08 ns      20.69      27.68    -21.27  faster, beyond noise (15.50%)
BM_td_quantile_lognormal_dist/300/10000000    9.447e+08 ns     8.16e+08 ns      10.64       9.60    -13.61  within noise (18.66%)
BM_td_quantile_lognormal_dist/400/10000000    1.135e+09 ns     1.05e+09 ns       6.63      20.55     -7.54  within noise (32.44%)
BM_td_quantile_lognormal_dist/500/10000000    1.274e+09 ns    1.167e+09 ns     126.94      23.03     -8.39  within noise (63.47%)

These verdicts compare each delta with its noise floor only. Whether the change is an improvement
is decided by step 7 of "The optimization loop" in AGENTS.md, applied to this table.
```

Step 7 of the loop asks two things of the targeted row and one of every other row:

| Step 7 condition | Measured | Met |
|---|---|---|
| targeted row (compression 500) at least 2% faster | 8.39% faster | yes |
| targeted row faster by more than its noise floor | 8.39% against 18.31% (A/A); 63.47% once the A/B spread is counted | **no** |
| no other row slower by more than 1% beyond its floor | all four other rows were faster | yes |

Not an improvement, because the targeted row did not clear its noise floor. Compression 200 was 21.27% faster, beyond its 15.50% floor, but it was not the row named before the run, so it does not decide the round. Only this one benchmark family was measured.

**Second empirical verification.** Not obtained, and not required for this verdict: step 8 follows only a yes at step 7. It was attempted anyway. No sampling profile was collected, because `perf record` was refused on this machine (below). No top-down breakdown was collected or attempted: it needs the same hardware events. Sampling was attempted on both timed binaries. The generic event resolved to an event on the E-core PMU and was refused. Explicitly selecting the P-core PMU also returned exit status 255 for both binaries. Commands, with `v` set to `base` and then `cand` for each:

```bash
perf record -e cycles:u -F 999 --call-graph fp -o "build/exp001-$v.data" -- taskset -c 2 "build/perf-$v/tests/histogram_benchmark" '--benchmark_filter=^BM_td_quantile_lognormal_dist/500/10000000$'
perf record -e cpu_core/cycles/u -F 999 --call-graph fp -o "build/exp001-core-$v.data" -- taskset -c 2 "build/perf-$v/tests/histogram_benchmark" '--benchmark_filter=^BM_td_quantile_lognormal_dist/500/10000000$'
```

```text
Missing support for build id in kernel mmap events.
Disable this warning with --no-buildid-mmap
Error:
Failure to open event 'cpu_core/cycles/u' on PMU 'cpu_core' which will be removed.
Access to performance monitoring and observability operations is limited.
```

[Generic base refusal](perf-base.log), [generic candidate refusal](perf-cand.log), [P-core base refusal](perf-core-base.log), [P-core candidate refusal](perf-core-cand.log). No folded stacks were produced. Static disassembly of the timed shared libraries shows the candidate's continuing integer loop uses integer adds and comparisons, with a conversion after exit. The baseline continuing loop uses integer-to-double conversion and floating-point addition. This identifies the emitted instructions. Sample attribution and the source of the measured timing differences remain unverified. [Base assembly](td-quantile-base.asm), [candidate assembly](td-quantile-cand.asm).

**TMA.** Not run. Collection is unavailable with `perf_event_paranoid=4`, no root, and hardware event access refused on CPU 2. No child categories, TMA captures, run IDs or uploads.

| Pipeline slots | Baseline | Candidate |
|---|---|---|
| Frontend_Bound | unavailable | unavailable |
| Bad_Speculation | unavailable | unavailable |
| Backend_Bound | unavailable | unavailable |
| Retiring | unavailable | unavailable |

**Verdict.** **REJECT** (loop step 7: no improvement). The targeted row, compression 500, was 8.39% faster against a noise floor of 18.31%. The patch was reversed and the workspace library has a clean status. No commits or pushes.

**Notes.** The initial build stopped because the nested google-benchmark checkout was missing. `git submodule update --init --recursive` reported “Read-only file system” while locking the library submodule configuration and could not set `core.worktree`. The unchanged `scripts/perf-build.sh` was run from a temporary checkout of library pin `fa47431` with google-benchmark at the referee's recorded gitlink `37be1e8252527229cccad9f097afe68572f3c08a`. Its build directory resolved to this workspace's `build/`. The staged candidate was created by applying the saved patch. Both correctness gates ran in the original workspace. Note that the benchmark's 45.6% reference self share is from an earlier capture on a different machine.

**Added after the round, by the sessions that reviewed these records (Claude Code).** The round
ran before two rules took their present form in `AGENTS.md`, so this is what was checked against
the rules as they read now, and what was edited here. The raw files (`runs-aa/`, `runs-ab/`, the
proposals, the ballots, the patch, the logs) are as the round left them, except for the paths
noted below.

- **Vote.** The round was tallied by median rank with the rank sum as tie-break; the loop now
  aggregates by rank sum alone. The ballots give 2, 3 and 4, so the winner is the same. The
  wording above and the last line of `population/votes.md` now cite the rank sum; the ballots and
  the aggregate table are unchanged.
- **Gate.** The saved gate logs are from the gate as it was that day, which checked a list of
  referee files ("referee unchanged since …"). The gate now refuses any difference from the pin
  outside `src/*.c` and `src/*.h`. The saved patch touches `src/tdigest.c` only; applied to the
  pinned library, `FUZZ=1 scripts/perf-gate.sh base` and then `cand` pass the present gate with
  the same counts and the same seven failing replay tests (re-run 2026-12-03; the patch was
  reverted afterwards). The saved gate logs had absolute paths; they were made relative, and
  `scripts/perf-gate.sh` now prints them that way.
- **Numbers.** `scripts/perf_bench.py compare` was run again on the committed `runs-aa/` and
  `runs-ab/`: every median, spread, delta and floor is identical to the tables above.
  `compare-ab.txt` and the block above were regenerated so that the two closing lines are the
  tool's current ones; the older text paraphrased the accept rule loosely.
- **Timed build.** The timed binaries were built from a temporary checkout of the pin (Notes).
  A base build made afterwards from this workspace with the nested benchmark submodule
  initialized has the same library hash as `build-base.txt` (`lib sha256` `6fa7750b…`), so the
  temporary checkout timed the pinned library (checked again from a fresh clone: same `src sha256`
  and `lib sha256`; the benchmark binary's own hash differs and was not investigated). The
  candidate binary was not rebuilt.
- **Not run in this round:** a sampling profile and a top-down (TMA) collection, both refused or
  unavailable for lack of hardware-counter access; any benchmark family other than
  `BM_td_quantile_lognormal_dist`; more than three rounds per side.
