# Agent Notes — t-digest-agent-workspace

Rules for agents hardening and optimizing **t-digest-c**, the C implementation of t-digest behind
RedisBloom's `TDIGEST.*` commands. This file is the single source of the rules: Codex reads it
directly, and Claude Code reads it through the import in `.claude/CLAUDE.md`.

> **PUBLIC REPO.** No secrets, credentials, tokens, e-mail addresses, private IPs, internal
> hostnames, server names, customer names, chat or ticket references. Describe machines
> generically (CPU model and architecture only).

> **Model.** Claude Code runs Opus 4.8 (`claude-opus-4-8`, the project default in
> `.claude/settings.json`) or a newer Opus; Codex runs the default model of the current Codex
> release or a stronger one. Every member of one population round runs the same model as its
> coordinator, and every record names the agent, the model and its version.

---

## Goals

Two tracks against `t-digest-c/src/tdigest.c`. They are separate workflows:

1. **Security / robustness.** The library is reachable from untrusted input through RedisBloom's
   `TDIGEST.*` commands: compression, values, weights, quantiles, and merged digests all cross a
   trust boundary. Fuzz it, triage what falls out, fix it. This track follows the linear
   [security workflow](#security-workflow); the population loop does **not** apply to it.
2. **Performance.** Every performance change goes through [the optimization loop](#the-optimization-loop).
   The only links between the tracks: the fuzz corpus replay is part of the performance
   correctness gate, and both obey the [before going upstream](#before-going-upstream) rule.

The fuzz oracles, the unit suite and the google-benchmark driver are the **referee**. The library
source is the mutable target.

---

## Codebase map

| Path | Purpose |
|------|---------|
| `t-digest-c/src/tdigest.c` | **Primary target** — 685 lines, the entire implementation |
| `t-digest-c/src/tdigest.h` | Public struct + API. `td_histogram_t` fields are public, so fuzz oracles can read them |
| `t-digest-c/tests/unit/td_test.c` | minunit correctness suite — must stay green |
| `t-digest-c/tests/benchmark/histogram_benchmark.cpp` | **Immutable** google-benchmark referee |
| `t-digest-c/tests/fuzz/` | The fuzz suite — 4 targets, seed corpus, regressions |
| `security/FINDINGS.md` | Triaged findings |
| `experiments/EXPERIMENTS.md` | The ledger: every experiment and every population round |
| `baselines/profiles/`, `docs/BASELINES.md` | Reference profiles and TMA runs of the pinned library |
| `.workspace-memory/` | Persistent notes shared by every agent backend |
| `.claude/skills/`, `.agents/skills/` | The same skills, in the layout each tool loads |

Hot paths:

- `td_add` → `should_td_compress` → (`td_compress`) → append to `nodes_mean`/`nodes_weight`
- `td_compress` → `td_qsort` (hand-rolled, central pivot, parallel arrays) → k-scale merge loop
- `td_quantile`/`td_quantiles` → `td_internal_iterate_centroids_to_index` (linear scan)
- `td_cdf` → its own linear scan with singleton-centroid special cases

### The pin, and what is off-limits

The submodule is pinned at `fa47431` = upstream `50edef3` (upstream pull request #39, "Fix
compression with total_weight=1") plus this workspace's fuzz suite. The reference baselines and
the documented gate results describe that pin; do not move it inside an experiment.

Upstream `master` has merged four pull requests since the pin (checked 2026-12-03, upstream
`daf1f4a`; lineage in [.workspace-memory/tdigest-upstream-prs.md](.workspace-memory/tdigest-upstream-prs.md)).
What they changed is **off-limits for new experiments and new fixes**, because the work is already
done upstream and a result measured against the pinned code would not survive a rebase:

| Upstream change | Off-limits here |
|---|---|
| #45 replaced `td_qsort`/`partition` with an introsort (3-way partition, median of three, heapsort fallback) to fix quadratic compress on duplicate input; `td_add` now rejects non-finite means | Any change to `td_qsort`, `partition`, pivot choice or the duplicate-input slow path; the non-finite check in `td_add` |
| #41 validates `compression` and computes the capacity in 64 bits before narrowing | `cap_from_compression`, the capacity logic of `td_init` (findings F5, F6) |
| #44 guards `td_free(NULL)` and extends `td_init` tests | `td_free` (finding F2) |
| #43 added GitHub Actions build/test with ASan/UBSan and fixed the CMake test build | CI and test build files |

`td_qsort` is the largest single symbol in the reference profiles of the write path (see
README.md). It is still off-limits: pick the merge loop of `td_compress`, the rest of `td_add`, or
the read path (`td_quantile`, `td_cdf`, `td_quantiles`, `td_trimmed_mean`).

---

## The optimization loop

This section is the only definition of the loop and of the accept rule. Every other file points
here. The repo-specific commands are in [docs/PARTICIPANTS.md](docs/PARTICIPANTS.md#working-here-the-loop-in-commands);
the coordinator's step-by-step procedure is the `optimize` skill.

1. **Idea.** A target path plus evidence that it matters (a profile, a top-down breakdown, or a
   baseline row). A person or an agent may bring it. One idea per round.
2. **Coordinator.** The agent session that runs the round. It writes the brief (target, baseline
   numbers, the measured A/A noise floor, constraints, what the experiment log already tried),
   starts the population, tallies the vote and runs the gates. The coordinator never writes a
   proposal and never votes.
3. **Population.** N independent proposer agents, N odd, default 3. Each gets only the brief and
   read access to the source, works without seeing the others, and returns exactly one proposal: hypothesis (one falsifiable
   sentence), the change, the expected effect and where, the risk, and how to prove it wrong.
   Subagents where the tool has them; separate non-interactive runs of the same agent otherwise.
4. **Vote.** Every population member ranks all proposals except its own, best first, and may raise
   one blocking objection (correctness or measurement validity) against any proposal. Aggregate by
   rank sum (lowest wins). With the default three members each proposal gets two ballots.
5. **Agree?** Yes when one proposal has the lowest rank sum outright and carries no blocking
   objection. Otherwise the proposals go back to the population with the ranks and objections for
   revision. At most two revision rounds; after that the round ends as "no agreement" and is logged.
6. **Benchmark.** The correctness gate first, then baseline and candidate interleaved in one
   session, judged against the A/A noise floor measured the same day on the same machine.
7. **Improvement?** Yes when the targeted row improves by at least 2% and by more than the noise
   floor, and no other row regresses by more than 1% beyond the noise floor. No: discard (revert
   the change), log REJECT, and the coordinator starts a new round.
8. **Second empirical verification.** Independent evidence that the mechanism is the one the
   hypothesis named: a sampling profile (the target symbol's share dropped) or a top-down
   breakdown (the predicted bucket moved), collected from the same binaries that were timed.
9. **Confirmed improvement?** Yes: ACCEPT (commit in the target repository, log it). No, the timing
   gain is unexplained or the mechanism is different: it goes back to the population with that
   evidence, once; if still unconfirmed, log PARK. Where hardware counters are unavailable the
   strongest verdict is PARK.
10. **Record.** Every round leaves `experiments/<EXP>/population/` with `brief.md`, one
    `proposal-<n>.md` per member, `votes.md` (each ballot, the aggregate, objections, revision
    rounds) and the verdict in the log entry. A round without these files did not happen.

How the stages map onto this repository:

- **What may change:** `t-digest-c/src/*.c` and `t-digest-c/src/*.h` only. Nothing else in
  `t-digest-c/`: not the tests, the benchmark, the bundled benchmark library, or any build file,
  and no new file anywhere else. A changed compiler flag would look like a speed-up.
- **Correctness gate:** `scripts/perf-gate.sh` — nothing in `t-digest-c/` differs from the pinned
  commit except `src/*.c` and `src/*.h` (it refuses otherwise, and `scripts/perf-build.sh` repeats
  the check before the timed build), the unit suite green
  under AddressSanitizer and in the release build, and (`FUZZ=1`) the fuzz corpus replay failing
  exactly the tests it failed before the change. The replay is red at the pin on purpose, so "the
  same failing set" is the rule, not "green".
- **Benchmark:** `scripts/perf-build.sh` then `scripts/perf_bench.py run` (A/A, then base against
  candidate) and `scripts/perf_bench.py compare --noise`. `compare` prints the delta and the noise
  floor per row; the coordinator applies the thresholds of step 7 to that table.
- **Second verification:** a `PROFILE=1 scripts/perf-build.sh` build profiled with
  `perf record --call-graph fp` and read with `scripts/pyroscope.py top-file` / `diff-file`, or a
  top-down collection with topdown-profiler. Never the library's `ENABLE_PROFILE` / `make profile`
  build, which drops `-DNDEBUG`.
- **ACCEPT** commits in the submodule (`git -C t-digest-c commit`) on a branch of the fork; the
  pin in this repository moves only in a separate, maintainer-reviewed change. **REJECT** reverts
  with `git -C t-digest-c checkout -- src`.

Every round, whatever its verdict, also carries the two records below (the `cpu-perf` consultation
and the TMA classification).

---

## Performance MCP use — every performance session

Every performance investigation or optimization session, with Codex or Claude, uses the `cpu-perf`
MCP from [usamahz/cpu-performance-engineering](https://github.com/usamahz/cpu-performance-engineering).

At session start, discover the server and check `library_status`; before proposing changes or
interpreting performance, call `ask` with the actual question and the measured counters, assembly
or compiler output. Record the calls, source/version information, findings, limits and resulting
decisions in the experiment record. Follow [docs/PERFORMANCE-MCP.md](docs/PERFORMANCE-MCP.md).
If the server is unavailable, record the attempted connection and the concrete blocker, use the
linked primary sources as a disclosed fallback, and never claim a consultation that did not happen.
Keep indexing and retrieval off the benchmark CPU while a timed run is in progress.

Four servers are wired for Claude (`.mcp.json`) and Codex (`.codex/config.toml`): `cpu-perf`,
`topdown` (local TMA runs), `pyroscope` and `topdown-shared`. The last two talk to shared servers
that need credentials from the maintainers; without them they start, report "not configured", and
nothing in the loop depends on them. See [docs/MCP-SETUP.md](docs/MCP-SETUP.md),
[docs/PYROSCOPE.md](docs/PYROSCOPE.md) and [docs/TOPDOWN-SHARED.md](docs/TOPDOWN-SHARED.md).

New here (an exercise participant, a new team member, an outside contributor)? Read
[docs/PARTICIPANTS.md](docs/PARTICIPANTS.md) first.

---

## TMA classification — every performance experiment

Every performance experiment report contains a **TMA classification** collected with
[topdown-profiler](https://github.com/redis-performance/topdown-profiler): Frontend_Bound,
Bad_Speculation, Backend_Bound and Retiring, with their measured shares of total pipeline slots,
plus measured child categories. The four L1 categories sum to 100% within rounding/measurement
error. Show baseline and candidate separately; link raw captures, tool revision, binary,
CPU/collector scope, workload, run IDs and collection quality. Follow
[docs/TMA-REPORTING.md](docs/TMA-REPORTING.md). Never substitute hotspot sample shares, IPC,
instruction counts, another machine, or illustrative numbers for TMA. If unsupported or
uncollected, show all four as `unavailable` and state the blocker.

---

## Security workflow

Separate from the optimization loop: one agent, linear, no population and no vote.

1. **Pick a surface.** Anything crossing a trust boundary: compression, values, weights, quantile
   arrays, merged digests. Not the items [upstream already fixed](#the-pin-and-what-is-off-limits).
2. **Fuzz it.** `scripts/build-fuzz.sh && scripts/run-fuzz.sh`. For triage sweeps build with
   `-DFUZZ_RECOVER=ON` so one pass enumerates every UB site instead of stopping at the first.
3. **Reproduce standalone.** Before anything goes in `security/FINDINGS.md`, write a minimal C
   program that triggers it, *run it*, and commit it under [`security/repros/`](security/repros/README.md). A finding inferred
   from reading the source is not a finding. Record the exact output.
4. **Minimize.** `-minimize_crash=1 -exact_artifact_path=t-digest-c/tests/fuzz/regressions/<bug-name>.bin`.
   Name it for the bug, not the hash. A new regression input changes the referee: see
   [Workflow rules](#workflow-rules).
5. **Fix** in `t-digest-c/src/`, minimal diff, one issue per commit.
6. **Verify**, in order: the unit suite passes; in the fuzz corpus replay (`ctest`, red at the pin
   on purpose) the fixed finding's tests pass and the rest of the failing set is unchanged; a
   fresh soak (`SOAK=1 DURATION=900 scripts/run-fuzz.sh <target>`, at least 15 minutes per
   target) shows no new finding in the same area.
7. **Log** — update the finding in `security/FINDINGS.md` with the fix and the commit, and add a
   `SEC-NNN` entry to `experiments/EXPERIMENTS.md`.

**Never weaken an oracle to make a target pass.** If you believe an oracle is wrong, prove it with
a standalone repro and say so in the commit message. The rank-accuracy bound in `fuzz_td_quantile`
is calibrated against measured worst-case error
([.workspace-memory/rank-accuracy-calibration.md](.workspace-memory/rank-accuracy-calibration.md));
if you change it, re-run the calibration and record the numbers.

### Fuzzing gotchas

- `export DEBUGINFOD_URLS=""`. Otherwise `llvm-symbolizer` fetches debuginfo over the network on
  every sanitizer report — each finding stalls ~20 s and reads as a hang.
- `export ASAN_OPTIONS=allocator_may_return_null=1`. A fuzzed compression legitimately requests
  enormous capacities; without this, ASan aborts on the allocation instead of letting the
  library's failure path run, and it masks every other finding.
- `export UBSAN_OPTIONS=print_stacktrace=1`.
- libFuzzer requires the **output corpus directory to already exist** — it exits immediately
  otherwise, which looks like a clean run.
- `-fork=2 -ignore_crashes=1` for soaks, so one known finding does not end the run:
  `SOAK=1 JOBS=2 scripts/run-fuzz.sh`. Without `SOAK=1` the script runs `-jobs`, and each job
  stops at its first crash.
- `scripts/run-fuzz.sh` sets the three environment variables and creates the corpus directory;
  prefer it over calling the binaries directly.

---

## Workflow rules

- **In the performance loop** edit `t-digest-c/src/*.c` and `t-digest-c/src/*.h` only. Nothing
  else in `t-digest-c/` may change or be added — the rest is the referee, and
  `scripts/perf-gate.sh` refuses to continue if anything outside `src/*.c` and `src/*.h` differs
  from the pinned commit, including the bundled benchmark library and new files (a
  `t-digest-c/build/` directory is the one exception), or if a file is hidden from git with an
  index flag. Inside `src/`, do not add a header named like a system header, and prefix every
  macro you add to `tdigest.h` with `td_` or `TD_`: the benchmark includes `tdigest.h` with `src/` on its
  include path, so either would change how the benchmark itself compiles. Moving the pin is a
  maintainer change and shows in the pull request.
- **In the security track** the oracles, the unit suite and the benchmark are equally untouchable,
  with one exception: a minimized regression input is added under
  `t-digest-c/tests/fuzz/regressions/`. That is a change to the referee, made by a maintainer as
  its own commit in the submodule. Until the pin moves to that commit the performance gate refuses
  the tree, and after it moves every performance round needs a new baseline gate run
  (`FUZZ=1 scripts/perf-gate.sh base`), because the failing set has changed.
- Correctness first: `scripts/perf-gate.sh` before benchmarking, never benchmark broken code. Do
  not use the library's own `make`, `make test`, `make bench` or `make profile`
  ([why](docs/PARTICIPANTS.md#working-here-the-loop-in-commands)).
- One round = one idea = one change. Log every round and every experiment in
  `experiments/EXPERIMENTS.md`, rejections and "no agreement" included.
- Never force-push. Never rewrite history.

---

## Before going upstream

Nothing is opened against `RedisBloom/t-digest-c` by an exercise participant. For maintainers, a
pull request from the fork to upstream needs, first:

1. the change ACCEPTed by the optimization loop (performance) or verified by the security workflow;
2. the change rebased onto current upstream `master`, with the gate re-run there;
3. an **upstream review**: three fresh agent sessions that did not write the change and were not in
   its population, each given only the diff, the experiment or finding record, and upstream's own
   build and test instructions. Each returns `MERGE-READY` or `BLOCK` with file-and-line findings,
   saved as `experiments/<EXP>/upstream-review/review-<n>.md`. The pull request may be opened when
   all three return `MERGE-READY`; a `BLOCK` is fixed and re-reviewed, not outvoted;
4. a line in [.workspace-memory/tdigest-upstream-prs.md](.workspace-memory/tdigest-upstream-prs.md).

No upstream review has been recorded in this workspace yet: the pull requests listed in the lineage
file were opened before this rule required a saved record.

---

## Persistent memory — `.workspace-memory/`

Notes that every agent backend can read; neither tool loads them automatically. At session start
read [.workspace-memory/MEMORY.md](.workspace-memory/MEMORY.md) (the index, one file per entry)
and `experiments/EXPERIMENTS.md`. Commit memory updates alongside results. Sanitize before
committing — public repo.

---

## Submodule and upstream

- `t-digest-c/` is the fork `redis-performance/t-digest-c` (`origin`). A fresh clone has no
  `upstream` remote; add it when you need it:
  `git -C t-digest-c remote add upstream https://github.com/RedisBloom/t-digest-c.git`.
- Fixes and accepted changes reach upstream only through [before going upstream](#before-going-upstream).

---

## Build and run requirements

Everything runs on the machine you are on; there are no remote runners.

- `cmake` ≥ 3.10, `make`, `gcc`/`g++`; `clang` for the libFuzzer build. Without clang,
  `FUZZ=1 scripts/perf-gate.sh` falls back to gcc by itself; `scripts/build-fuzz.sh` needs
  `ENGINE=standalone CC=gcc CXX=g++`
- `python3` ≥ 3.10, `taskset`; [uv](https://docs.astral.sh/uv/) for the MCP servers
- `perf` for profiles and TMA — `sudo apt install linux-tools-generic`

Counter access needs `kernel.perf_event_paranoid` at 1 or lower
(`sudo sysctl kernel.perf_event_paranoid=1`, until the next boot). Installing packages and this
setting are the only things that need root; no script here calls `sudo`. Without counters there is
no profile and no TMA, and the strongest verdict of a round is PARK;
[docs/PARTICIPANTS.md](docs/PARTICIPANTS.md) says what to record instead.

Pin every timed, profiled and TMA run to one CPU (`taskset`, `--cpu`), and prefer a quiet machine.

## Required secrets

None for the loop. The two shared servers are optional and take their credentials from a private
file outside the repository ([docs/MCP-SETUP.md](docs/MCP-SETUP.md)).
