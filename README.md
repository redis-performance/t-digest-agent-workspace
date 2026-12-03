# t-digest-agent-workspace

Performance- and security-hardening workspace for
[t-digest-c](https://github.com/RedisBloom/t-digest-c) — the C implementation of Ted
Dunning's t-digest used by RedisBloom's `TDIGEST.*` commands.

Two tracks. Performance changes go through one loop, defined in
[`AGENTS.md`](AGENTS.md#the-optimization-loop): an idea, a coordinator, a population of three
independent proposals, a vote, a benchmark against a measured noise floor, and a second empirical
verification before anything is accepted. Security work is a separate, linear workflow
([`AGENTS.md`](AGENTS.md#security-workflow)). Every experiment is logged; failures are as valuable
as wins.

> **New here, or taking part in an exercise?** Start with
> [`docs/PARTICIPANTS.md`](docs/PARTICIPANTS.md): what you need, the whole performance loop in
> commands, and what to do on a machine without hardware counters.

> **Public repo:** no secrets, credentials, tokens, e-mail addresses, private IPs, host or server
> names, customer names, chat or ticket references anywhere in this tree.

---

## Status

| Track | State |
|-------|-------|
| **Security — fuzzing** | 4 targets live; **9 findings** in round 1 (2 memory-safety, 3 UB) |
| **Security — fixes** | none made in this workspace. Upstream has since fixed F2, F5 and F6 (pull requests #41 and #44); F1, F3, F4, F7, F8 and F9 are open on upstream `master` as of 2026-12-03 |
| **Performance** | reference TMA runs and profiles of the pinned library captured ([`docs/BASELINES.md`](docs/BASELINES.md)); experiments and population rounds are listed in [`experiments/EXPERIMENTS.md`](experiments/EXPERIMENTS.md) |

**The submodule is pinned behind upstream on purpose.** The pin is upstream `50edef3` plus this
workspace's fuzz suite; the baselines and the gate results describe it. Upstream `master` has
merged pull requests #41, #43, #44 and #45 since. What they changed (the sorter `td_qsort` and the
duplicate-input slow path, the capacity check in `td_init`, `td_free(NULL)`, CI) is off-limits for
new experiments: see [`AGENTS.md`](AGENTS.md#the-pin-and-what-is-off-limits).

---

## Security: fuzzing

Upstream had **no fuzzing** at the baseline commit (`50edef3`). This workspace adds a
four-target suite under [`t-digest-c/tests/fuzz/`](t-digest-c/tests/fuzz/) — placed inside
the library tree so it is upstreamable as-is.

| Target | What it drives |
|--------|----------------|
| `fuzz_td_api` | the whole API as an opcode program over two histograms |
| `fuzz_td_quantile` | the read path against a sorted reference copy of the samples |
| `fuzz_td_merge` | `td_merge` — digests arriving from elsewhere |
| `fuzz_td_init` | the compression parameter, the value most often taken from user input |

The targets are not crash-only. Each carries a shadow model and asserts the contracts
`tdigest.h` documents: capacity bounds, weight accounting, failure atomicity, centroid
ordering, quantile monotonicity and range, cdf range, and batch-vs-scalar agreement. Value
oracles disable themselves automatically when the input voids the numeric contract (NaN
means, negative weights, weights past 2^53), so adversarial input hunts for crashes without
manufacturing false positives.

### Round 1 findings — 9 issues

Full write-up with repros: **[`security/FINDINGS.md`](security/FINDINGS.md)**.

| # | Severity | Where | What |
|---|----------|-------|------|
| F1 | **High** | `td_centroids_weight_at` | unbounded index → heap OOB read (ASan-confirmed) |
| F2 | **High** | `td_free` | `td_free(NULL)` dereferences NULL (SEGV) |
| F3 | **High** | `_tdigest_long_long_add_safe` | signed overflow *inside the overflow guard*; negative weights accepted |
| F4 | **High** | `td_compress` | `double`→`long long` out-of-range conversion corrupts `merged_weight` |
| F5 | Medium | `cap_from_compression` | float-cast-overflow on NaN / negative / huge compression |
| F6 | Medium | `td_init` | `size_t` capacity truncated into `int cap` → multi-GB alloc, unusable digest |
| F7 | Medium | `td_quantiles` | no range validation; disagrees with `td_quantile` on invalid `q` |
| F8 | Low | `td_quantile` | `q = NaN` returns a value instead of NaN |
| F9 | Medium | `td_cdf` | multiply-before-divide overflows the interpolation → `cdf` returns `inf` |

The table describes the pinned library. Upstream has since fixed F2 (#44) and F5 and F6 (#41).

Three of the four targets fired on the **seed corpus alone**, before any mutation. F9 needed
a soak: it returns `inf` for a wide band of `q`, but the endpoints `q=0` and `q=1` are
correct, so nothing short of a dense sweep over a wide-dynamic-range digest finds it.

What a replay of the committed corpus and regressions shows at the pin (2026-12-03, x86-64):
with clang, libFuzzer, ASan and UBSan, 7 of the 8 replay tests fail; with the gcc `standalone`
build and no sanitizer, 5 of 8 fail. The standalone repro programs written during triage were not retained.
[`security/repros/`](security/repros/) holds one rewritten from the snippets in
`security/FINDINGS.md`, with what it printed: built with gcc and no sanitizer, eight of the nine
findings are visible (seven with clang, where F5 has no symptom); F1, an out-of-bounds read, needs
AddressSanitizer.

### Running it

```bash
scripts/build-fuzz.sh          # clang + libFuzzer + ASan/UBSan
scripts/run-fuzz.sh            # all four targets, 60s each
SOAK=1 DURATION=3600 JOBS=8 scripts/run-fuzz.sh fuzz_td_api   # soak one target, past known crashes
ENGINE=standalone CC=gcc CXX=g++ scripts/build-fuzz.sh    # no-clang fallback
```

Crashes land in `security/crashes/<target>/`. `scripts/triage-crashes.sh` buckets a soak's
artifacts by failure signature (the round-1 soak, logged as six minutes, produced 1473 artifacts
for 5 distinct bugs; the artifacts were not retained), and minimized repros are promoted into `t-digest-c/tests/fuzz/regressions/`, which `ctest`
replays on every build. Adding one changes the referee of the performance loop: it is a
maintainer commit in the submodule, followed by a new baseline gate run
([`AGENTS.md`](AGENTS.md#workflow-rules)).

> **`ctest -R fuzz` is red at the baseline commit, on purpose** — the corpus and regressions
> reproduce the findings above at the pin. It goes green as they are fixed. Never make it pass by
> deleting inputs or relaxing an oracle.

---

## Performance

Where the time goes at the pin, from the committed reference profiles
(`scripts/pyroscope.py top-file baselines/profiles/<row>.folded`; self time, captured on the
reference machine of [`docs/BASELINES.md`](docs/BASELINES.md)):

| Benchmark family | Largest symbols, self % |
|---|---|
| `td_add_uniform_dist` | `td_qsort` 62.3, `td_compress` 16.4, `td_add` 9.9 |
| `td_add_lognormal_dist` | `td_qsort` 50.9, `td_add` 10.0, `td_compress` 9.8 |
| `td_merge_lognormal_dist` | `td_qsort` 48.1, `td_add` 24.6, `td_compress` 16.5 |
| `td_quantile_lognormal_dist` | `td_quantile` 45.6, `td_qsort` 24.8, `td_compress` 5.7 |
| `td_trimmed_mean_symmetric_lognormal_dist` | `td_trimmed_mean_symmetric` 47.9, `td_qsort` 23.7, `td_compress` 5.6 |
| `td_quantile_lognormal_dist_given_array` | `td_qsort` 43.3, `td_compress` 10.7, `td_add` 5.4 |
| `td_quantiles_lognormal_dist_given_array` | `td_qsort` 43.6, `td_compress` 9.9, `td_add` 5.1 |

The rest is the benchmark driver and its random-number generation. The two `_given_array` families
spend their profile building the digest, not reading it.

`td_qsort` leads the write path, and it is **off-limits**: upstream replaced it (pull request #45).
Open targets are the merge loop of `td_compress`, the rest of `td_add`, and the read path
(`td_quantile`, `td_trimmed_mean`, `td_cdf`, `td_quantiles`).

The benchmark referee is `tests/benchmark/histogram_benchmark.cpp` (google-benchmark) and is
**immutable** — never edited to make a change look better.

### Running it

```bash
scripts/perf-gate.sh                   # correctness gate: only src/*.c and src/*.h changed, unit suite (ASan + release)
scripts/perf-build.sh base             # release build of the benchmark -> build/perf-base
scripts/perf_bench.py run --cpu 2 --rounds 5 --filter 'BM_td_add_' --out build/runs/aa base base
scripts/perf_bench.py compare build/runs/aa        # A/A noise floor per row
```

To run one family by hand: `taskset -c 2 build/perf-base/tests/histogram_benchmark
--benchmark_filter='^BM_td_add_uniform_dist/'`.

The loop itself — coordinator, population, vote, benchmark, second verification, verdict — is
defined in [`AGENTS.md`](AGENTS.md#the-optimization-loop), and the `optimize` skill is the
coordinator's procedure for one round. Its commands — baseline, A/A noise floor, change, gate,
interleaved timed runs, profile, TMA — are in [`docs/PARTICIPANTS.md`](docs/PARTICIPANTS.md),
written for someone who has never seen this repository. Reference TMA baselines and profiles to compare against are in
[`docs/BASELINES.md`](docs/BASELINES.md). Use these scripts rather than the library's own `make`, `make test`
or `make bench` ([why](docs/PARTICIPANTS.md#working-here-the-loop-in-commands)).

---

## Layout

| Path | Purpose |
|------|---------|
| `t-digest-c/` | submodule → fork `redis-performance/t-digest-c`; upstream is `RedisBloom/t-digest-c` |
| `t-digest-c/tests/fuzz/` | the fuzz suite (upstreamable in place) |
| `security/FINDINGS.md` | triaged findings with repro snippets |
| `security/repros/` | one standalone program reproducing the findings, and what it printed |
| `security/crashes/` | raw fuzzer artifacts, not committed |
| `scripts/` | build / run / seed-generation; `perf-gate.sh`, `perf-build.sh`, `perf_bench.py`, `tma_check.py` for the performance loop |
| `docs/` | participants guide, MCP setup, TMA and profile reporting rules |
| `experiments/` | the ledger, the experiment template, one folder per experiment |
| `baselines/profiles/` | reference folded-stack profiles of the pinned library |
| `.workspace-memory/` | persistent agent memory, backend-agnostic |
| `AGENTS.md` | the rules, for every agent; `.claude/CLAUDE.md` imports it |
| `.claude/skills/`, `.agents/skills/` | the skills (`optimize`), in the layout Claude Code and Codex each load |
| `.mcp.json`, `.codex/config.toml` | the four MCP servers, for Claude Code and Codex |

## Requirements

- `clang` (libFuzzer + ASan/UBSan) — `gcc` works via `ENGINE=standalone`
- `cmake` ≥ 3.10, `make`, `python3` ≥ 3.10, `gcc`/`g++`, `taskset`
- `perf` with counter access for profiles and TMA (optional for the timing loop;
  [`docs/PARTICIPANTS.md`](docs/PARTICIPANTS.md) covers working without it)
- [`uv`](https://docs.astral.sh/uv/) for the MCP servers

Runs locally; the loop needs no secrets. The two shared servers are optional
([`docs/MCP-SETUP.md`](docs/MCP-SETUP.md)).
