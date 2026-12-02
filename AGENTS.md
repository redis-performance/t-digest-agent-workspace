# Agent Notes — t-digest-agent-workspace

Conventions for agent loops hardening and optimizing **t-digest-c**.
Mirrors the M.O. of `hdr-agent-workspace` (immutable benchmark referee, git as the
experiment ledger, adversarial upstream review before any PR).

> **PUBLIC REPO.** No secrets, credentials, tokens, private IPs, internal hostnames,
> customer names, Slack, or ticket references. Describe machines generically (arch only).

> **Minimum model: Opus 4.8 (`claude-opus-4-8`)** for every agent in every phase.

---

## Goals

Two tracks against `t-digest-c/src/tdigest.c`:

1. **Security / robustness** (current focus). The library is reachable from untrusted input
   through RedisBloom's `TDIGEST.*` commands: compression, values, weights, quantiles, and
   merged digests all cross a trust boundary. Fuzz it, triage what falls out, fix it, PR it.
2. **Performance.** `td_add` on the write path; `td_compress`/`td_qsort` on every capacity
   overflow; `td_quantile`/`td_cdf`/`td_quantiles` on the read path.

---

## Mandatory performance MCP use — every session

Every performance investigation or optimization work session, whether run by Codex or Claude,
must use the `cpu-perf` performance MCP from
[usamahz/cpu-performance-engineering](https://github.com/usamahz/cpu-performance-engineering).
This is a required part of the investigation, not an optional reference.

At session start, discover the server/tools and check `library_status`; before
proposing changes or interpreting performance, call `ask` with the actual question
and relevant measured counters, assembly or compiler output. Use its source lookup
and evidence-checking tools as needed. Record the calls, source/version information,
findings, limitations and resulting decisions in the experiment record.
Follow [docs/PERFORMANCE-MCP.md](docs/PERFORMANCE-MCP.md) for the shared workflow.
If unavailable, record the attempted connection and concrete blocker, use the linked
primary sources as a disclosed fallback, and restore MCP use when possible. Never
claim a consultation happened when it did not. Keep indexing and retrieval off the
benchmark runner; the immutable referee and existing acceptance gates remain.

The `cpu-perf`, `topdown`, `pyroscope` and `topdown-shared` servers are already wired for Claude
and Codex; see [docs/MCP-SETUP.md](docs/MCP-SETUP.md) for how they start and where topdown stores
runs, [docs/PYROSCOPE.md](docs/PYROSCOPE.md) for pushing and reading sampling profiles, and
[docs/TOPDOWN-SHARED.md](docs/TOPDOWN-SHARED.md) for pushing TMA runs to the shared server.

Not a maintainer (an exercise participant, a new team member, an outside contributor)? Read
[docs/PARTICIPANTS.md](docs/PARTICIPANTS.md) first: it says what to do without the benchmark fleet or the
shared servers, and which rules here do not apply to you.

---

## Required TMA classification — every experiment

Codex and Claude must use [topdown-profiler](https://github.com/redis-performance/topdown-profiler)
to assess further experiments. Every performance experiment's Markdown report must contain a
**TMA classification**: Frontend_Bound, Bad_Speculation, Backend_Bound and Retiring,
with their measured shares of total pipeline slots, plus measured child categories.
The four L1 categories sum to 100% within reported rounding/measurement error.
Show baseline and candidate separately; link raw captures, tool revision, binary,
CPU/collector scope, workload, run IDs and collection quality. Follow
[docs/TMA-REPORTING.md](docs/TMA-REPORTING.md). Never substitute hotspot sample
shares, IPC, instruction counts, another machine, or illustrative numbers for TMA.
If unsupported or uncollected, show all four as unavailable and state the blocker.
Reports written before this rule are not rewritten.

---

## Validation

**Security changes** must pass, in order:

1. `ctest` green (unit suite + fuzz corpus replay).
2. The fuzz suite clean on the seed corpus **and** on `regressions/` — a fix that silences
   the oracle by weakening it is a regression, not a fix.
3. A fresh soak (≥ 15 min per target) surfacing no new finding in the same area.
4. The finding's entry in `security/FINDINGS.md` updated with the fix and the commit.

**Performance changes** must first pass the correctness gate, `scripts/perf-gate.sh`: the referee
files untouched, the unit suite green under AddressSanitizer and in the release build, and
(`FUZZ=1`) the fuzz corpus replay failing exactly the tests it failed before the change — it is
red at the baseline on purpose, so "no new failure" is the rule, not "green". Then both:

1. **Benchmark** — same-session base vs patch, `tests/benchmark/histogram_benchmark.cpp`,
   built with `scripts/perf-build.sh` and run interleaved with `scripts/perf_bench.py`.
   ≥ +2% on the targeted path, no regression > 1% elsewhere, and beyond the A/A noise floor
   measured in the same session.
2. **Profile** — confirm the expected bottleneck actually shifted. Profile a
   `PROFILE=1 scripts/perf-build.sh` build (release flags plus `-g -fno-omit-frame-pointer`)
   with `perf record --call-graph fp`; never the library's `ENABLE_PROFILE` / `make profile`
   build, which drops `-DNDEBUG`.

The commands, in order, are in [docs/PARTICIPANTS.md](docs/PARTICIPANTS.md#the-loop-in-commands).

Before any upstream PR: the adversarial review must return MERGE-READY.

---

## Workflow Rules

- Edit `t-digest-c/src/*.c` and `src/tdigest.h`. **Never** edit
  `tests/benchmark/histogram_benchmark.cpp` — the immutable referee.
- **Never weaken a fuzz oracle to make a target pass.** If an oracle is wrong, prove it with
  a standalone repro and say so in the commit; if it is right, fix the library.
- **Reproduce before reporting.** Every entry in `security/FINDINGS.md` must have a minimal
  standalone repro that was actually run — never one inferred from reading the source.
- Correctness first: `scripts/perf-gate.sh` before benchmarking, never benchmark broken code.
  (The library's own `make` and `make test` do not build the unit test on current toolchains.)
- New fuzz findings get a **minimized** input in `t-digest-c/tests/fuzz/regressions/`
  (`-minimize_crash=1`), named for the bug, not the hash.
- Log every experiment in `experiments/EXPERIMENTS.md`, failures included.
- Commit accepted changes **in the submodule** (`git -C t-digest-c commit`); revert with
  `git -C t-digest-c checkout -- .`. The submodule tip = best accepted state.
- Bump the submodule pointer + log in the parent repo when a change is accepted.
- Never force-push.

---

## Fuzzing Gotchas

Learned the hard way; do not rediscover them.

- `export DEBUGINFOD_URLS=""`. Otherwise `llvm-symbolizer` fetches debuginfo over the
  network on every sanitizer report — each finding stalls ~20 s and reads as a hang.
- `export ASAN_OPTIONS=allocator_may_return_null=1`. A fuzzed compression legitimately
  requests enormous capacities; without this, ASan aborts on the allocation instead of
  letting the library's failure path run, and it masks every other finding.
- libFuzzer requires the **output corpus directory to already exist** — it exits immediately
  otherwise, which looks like a clean run.
- Build with `-DFUZZ_RECOVER=ON` for triage sweeps (keeps going past UBSan reports, so one
  pass enumerates every site) and the default halting build for CI.
- `-fork=2 -ignore_crashes=1` for soaks, so one known finding does not end the run.

---

## Persistent Memory — `.workspace-memory/`

All memory lives in `.workspace-memory/` so every agent backend shares context.
`MEMORY.md` is the index; one file per entry. Commit memory updates alongside results.
**Sanitize before committing** — public repo.

---

## Submodule & Upstream

- `t-digest-c/` → fork `redis-performance/t-digest-c` (`origin`), upstream
  `RedisBloom/t-digest-c` (`upstream`).
- Portable fixes → PR from the fork to upstream, **only after** the adversarial review
  passes. Track lineage in `.workspace-memory/tdigest-upstream-prs.md`.
- Baseline: `50edef3` (`MOD-13821 Fix compression with total_weight=1`).

---

## Build / Run Requirements

Runs locally; no remote runners.

- `cmake` ≥ 3.10, `make`, `clang` (libFuzzer + sanitizers), `gcc`
- `perf` for the performance track — `sudo apt install linux-tools-generic`
- `python3` ≥ 3.10, `taskset`; [uv](https://docs.astral.sh/uv/) for the MCP servers

For perf counter access: `echo -1 | sudo tee /proc/sys/kernel/perf_event_paranoid`. Installing
packages and this setting are the only things that need root; no script here calls `sudo`.
Without it there is no profile and no TMA: [docs/PARTICIPANTS.md](docs/PARTICIPANTS.md) says what
to record instead.

Prefer a dedicated benchmark box for soaks and long benchmarks; pin to a core (`taskset`)
to cut variance.

## Required Secrets

None — fully OSS, runs locally.
