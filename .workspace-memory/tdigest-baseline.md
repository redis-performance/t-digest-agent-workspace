---
name: tdigest-baseline
description: t-digest-c fork/upstream layout, baseline commit, and what the repo did and did not have before this workspace
metadata:
  type: project
---

`t-digest-c/` is a submodule pointing at the fork **`redis-performance/t-digest-c`**
(`origin`). Upstream is **`RedisBloom/t-digest-c`**; a fresh clone has no `upstream` remote
(`git -C t-digest-c remote add upstream https://github.com/RedisBloom/t-digest-c.git`). The fork
was created 2026-07-27; changes reach upstream as pull requests from the fork.

Baseline: **`50edef3`** — upstream pull request #39, "Fix compression with total_weight=1". The
submodule pin is `fa47431`: that commit plus the fuzz suite.

**The pin is behind upstream.** Upstream `master` merged #41, #43, #44 and #45 between 2026-07-27
and 2026-07-29 (see [[tdigest-upstream-prs]]). They fix findings F2, F5 and F6 and replace
`td_qsort`. Those areas are off-limits for new experiments (AGENTS.md).

What the repo had at baseline:
- one minunit correctness suite (`tests/unit/td_test.c`)
- one google-benchmark driver (`tests/benchmark/histogram_benchmark.cpp`) — the immutable
  performance referee
- CircleCI + a release-drafter workflow
- **no fuzzing of any kind**, and no sanitizer job

The whole implementation is 685 lines in `src/tdigest.c`. `td_histogram_t` is declared in the
public header with all fields exposed, which is why the fuzz oracles can assert structural
invariants (`merged_nodes + unmerged_nodes <= cap`) directly rather than inferring them.

See [[fuzzing-environment]], [[rank-accuracy-calibration]] and [[tdigest-upstream-prs]]
(`[[name]]` means the file `name.md` in this directory).
