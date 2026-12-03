# Experiment Ledger

One entry per experiment, appended in order. **Rejections are logged too** — a documented
dead end is worth as much as a win, and it stops the next agent from re-running it.

Template: [`TEMPLATE.md`](TEMPLATE.md). Performance experiments are rounds of
[the optimization loop](../AGENTS.md#the-optimization-loop): each has a folder
`experiments/<EXP>/` with its `population/` records, and an entry here with the verdict.

Identifiers: maintainers number `EXP-NNN` (performance) and `SEC-NNN` (security). Participants
use `EXP-<initials>-NN` and log under [Participant experiments](#participant-experiments), with
the full record in `experiments/<identifier>/README.md`
([`docs/PARTICIPANTS.md`](../docs/PARTICIPANTS.md)). The two series never share a number.

---

## SEC-001 — Bring up a fuzz suite (2026-07-27) · **ACCEPT**

*Written before the experiment template existed: it has no agent, machine or consultation fields,
and its raw material (the standalone repro programs, the 1473 soak artifacts, the calibration
runs) was not retained.*

**Hypothesis.** `t-digest-c` has no fuzzing at all. A contract-checking suite over the public
API will find memory-safety and UB issues quickly, because every input path
(compression, values, weights, quantiles, merged digests) crosses a trust boundary in
RedisBloom with no validation layer in front of it.

**What was built.** Four libFuzzer targets in `t-digest-c/tests/fuzz/`, carrying shadow
models rather than being crash-only: `fuzz_td_api` (opcode program over two histograms),
`fuzz_td_quantile` (read path vs a sorted reference), `fuzz_td_merge`, `fuzz_td_init`.
30 hand-encoded seeds, a standalone driver so the corpus replays under gcc without libFuzzer,
CMake wiring behind `-DBUILD_FUZZERS=ON`, and a GitHub Actions workflow (in the fork branch; not
proposed upstream).

**Result. 9 findings** — see [`../security/FINDINGS.md`](../security/FINDINGS.md).
2 memory-safety (heap OOB read, NULL deref), 3 UB (signed overflow inside the overflow guard,
`double`→`long long` out of range, float-cast-overflow), 4 logic/contract.
Three of four targets fired on the **seed corpus alone**, before any mutation.

**Cost.** ~2 min of fuzzing for 8 of the 9. F9 needed a 6-minute soak plus signature-bucketed
triage over 1473 artifacts.

**Notes.**
- Two harness false positives were found and fixed before any finding was believed: the
  rank oracle compared against a single rank instead of a rank *interval* (breaks on ties),
  and the accuracy bound was a fixed constant instead of scaling with compression. Both are
  now calibrated against measured error — see
  [`../.workspace-memory/rank-accuracy-calibration.md`](../.workspace-memory/rank-accuracy-calibration.md).
- Four seeds appeared to hang. They were `llvm-symbolizer` stalling on network debuginfod
  fetches, not the library. See
  [`../.workspace-memory/fuzzing-environment.md`](../.workspace-memory/fuzzing-environment.md).
- Crash minimization drifts between bugs when several oracles can fire on one input.
  `scripts/triage-crashes.sh` buckets by signature first; minimize within a bucket.

**Next.** As written at the time: "SEC-002: fix F1–F4 (the high-severity set) and open the
upstream PRs". No SEC-002 was run in this workspace; see the next entry for what happened
upstream instead.

---

## Upstream pull requests since the baseline (2026-07-27 to 2026-07-29) · **not run through this workspace**

Recorded on 2026-12-03 from the public upstream repository. These are not experiments of this
workspace: there is no gate log, benchmark, review record or experiment folder for any of them
here. They are logged so that nobody repeats them. Lineage:
[`../.workspace-memory/tdigest-upstream-prs.md`](../.workspace-memory/tdigest-upstream-prs.md).

- **#41** (merged): capacity computed and validated in 64 bits before narrowing. Fixes F5 and F6.
- **#42** (from the fork, closed unmerged): quadratic compress on duplicate input. Superseded by #45.
- **#43** (from the fork, merged): GitHub Actions build/test with ASan/UBSan; CMake test build fix.
- **#44** (from the fork, merged): `td_init` tests and the `td_free(NULL)` guard. Fixes F2.
- **#45** (merged): `td_qsort` replaced by an introsort; `td_add` rejects non-finite means.

The submodule pin was not moved, so the pinned library still has F2, F5, F6 and the old sorter.
Open on upstream `master`: F1, F3, F4, F7, F8, F9.

---

## Performance

- **Reference baselines (2026-11-30 to 2026-12-02).** Folded-stack profiles of the seven benchmark
  families (`baselines/profiles/`) and 21 TMA runs, on one reference machine, of the pinned
  library. Method, numbers and caveats: [`../docs/BASELINES.md`](../docs/BASELINES.md). Not an
  experiment: nothing was changed.
- **Population rounds.** One so far.

### EXP-001 — Integer centroid scan for scalar `td_quantile` (2026-12-03) · **REJECT**

The first recorded round of [the optimization loop](../AGENTS.md#the-optimization-loop).
Coordinator: Codex, following the `optimize` skill; three Codex subagents as the population.
Record: [`EXP-001/README.md`](EXP-001/README.md); brief, proposals, ballots and the exact agent
calls: [`EXP-001/population/`](EXP-001/population/).

- Vote: proposal 3 won on the rank sum, lowest outright (2, against 3 and 4), no blocking
  objection, no revision.
- Gate: passed for base and candidate, same seven failing fuzz replay tests. The round ran the
  gate of that day; the saved patch also passes the present, stricter gate (re-run afterwards).
- Benchmark: one family (`BM_td_quantile_lognormal_dist`, five rows), three rounds, CPU 2. The
  row declared as primary before the run (compression 500) was 8.39% faster, inside its noise
  floor (18.31% in the A/A, 63.47% with the A/B spread). One other row (compression 200, -21.27%)
  was beyond its floor; no row regressed. Step 7 needs the targeted row to gain at least 2% and
  more than its noise floor: the second condition failed, so REJECT; reverted.
- Second verification: not reached (step 8 follows a yes at step 7). A profile was attempted
  anyway and `perf record` was refused; no top-down collection was attempted. No profile, no TMA.
- Machine and limits: a busy 14-CPU hybrid laptop (Intel Core Ultra 7 155U, one P-core, governor
  powersave, load average 4 to 10), `perf_event_paranoid=4`, no root. With A/A floors of 15% to
  32% a 2% effect cannot be shown here, and without counters the strongest possible verdict was
  PARK. The idea is not disproved: it is worth a round on a quiet machine with counters.

---

## Participant experiments

One line per experiment, newest last: identifier, title, date, verdict, link to its folder.

<!-- - [EXP-AB-01](EXP-AB-01/README.md) — <title> (YYYY-MM-DD) · REJECT: within noise, floor N% -->
