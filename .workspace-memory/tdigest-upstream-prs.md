---
name: tdigest-upstream-prs
description: Lineage of pull requests against upstream t-digest-c since the workspace baseline - what merged, from where, and what it makes off-limits
metadata:
  type: project
---

Pull requests against `RedisBloom/t-digest-c` since the baseline `50edef3`, read from the public
repository on 2026-12-03 (upstream `master` = `daf1f4a`). The submodule pin has **not** moved.

| # | Opened from | State | What it does | Finding |
|---|---|---|---|---|
| 41 | an upstream branch | merged 2026-07-27 | validates `compression` and computes the capacity in 64 bits before narrowing to `int` | F5, F6 |
| 42 | the fork, `fix-quadratic-sort-duplicates` | closed, not merged | quadratic compress on duplicate or low-cardinality input | superseded by 45 |
| 43 | the fork, `ci-github-actions-sanitizers` | merged 2026-07-29 | GitHub Actions build and test with ASan/UBSan; fixes the CMake test build | none |
| 44 | the fork, `td-init-tests-and-free-null` | merged 2026-07-29 | more `td_init` tests; `td_free(NULL)` guard | F2 |
| 45 | an upstream branch | merged 2026-07-29 | replaces `td_qsort` with an introsort (three-way partition, median of three, heapsort fallback); `td_add` rejects non-finite means | none (the "Not findings" note on `td_qsort`) |

What this means here:

- F2, F5 and F6 are fixed upstream; F1, F3, F4, F7, F8 and F9 are not (the `src/` diff from the
  baseline to `daf1f4a` does not touch their lines).
- `td_qsort`, `partition`, the capacity logic of `td_init`, `td_free` and the non-finite check in
  `td_add` are off-limits for new experiments and fixes.
- The fuzz suite (fork branch `fuzz-suite`, the pin) has not been proposed upstream.
- No experiment record or upstream-review record exists in this workspace for 42, 43 or 44; they
  were not run through it. Add a row here for every new pull request (AGENTS.md, "Before going
  upstream").

See [[tdigest-baseline]].
