# Standalone reproductions

One minimal C program per finding goes here (AGENTS.md, security workflow, step 3), with the
command that builds it and what it printed.

`repro.c` holds one small case per finding in [`../FINDINGS.md`](../FINDINGS.md). It was written
on 2026-12-03 from the snippets there; the programs used during the original triage were not
retained. It links the library source directly and needs nothing but a C compiler.

```bash
mkdir -p build
cc -O1 -g -w -I t-digest-c/src security/repros/repro.c t-digest-c/src/tdigest.c -lm -o build/repro
for f in 1 2 3 4 5 6 7 8 9; do build/repro $f; echo "F$f exit=$?"; done

# with sanitizers (gcc or clang):
cc -O1 -g -w -fsanitize=address,undefined -I t-digest-c/src security/repros/repro.c t-digest-c/src/tdigest.c -lm -o build/repro-san
ASAN_OPTIONS=allocator_may_return_null=1:detect_leaks=0 DEBUGINFOD_URLS= build/repro-san 1
```

Case 6 maps about 46 GB of memory that it never touches. It ran in well under a second here; do
not run it under a memory limit you care about.

## What it printed (2026-12-03, x86-64 laptop, gcc 15.2, clang 21.1)

| Finding | Pinned library, gcc `-O1` and `-O3`, no sanitizer | Pinned library, clang `-O1`, no sanitizer | Pinned library, gcc ASan + UBSan | Upstream `master` (`daf1f4a`), gcc `-O1` |
|---|---|---|---|---|
| F1 | silent: the read returns 0 | silent | `heap-buffer-overflow`, `tdigest.c:678` | silent (not fixed) |
| F2 | SIGSEGV (exit 139) | SIGSEGV | `member access within null pointer`, `tdigest.c:196`, SEGV | not reproduced (fixed) |
| F3 | reproduced: `td_size` = -1 | reproduced | reproduced, plus `signed integer overflow`, `tdigest.c:25` | reproduced (not fixed) |
| F4 | reproduced: `td_size` = `LLONG_MIN` | reproduced | reproduced | reproduced (not fixed) |
| F5 | reproduced: `td_new(1e300)` and `td_new(inf)` return a histogram | not reproduced: all four values rejected | reproduced, as without a sanitizer | not reproduced (fixed) |
| F6 | reproduced: `cap` = -1401391716, `td_add` = 33 | reproduced | reproduced | not reproduced (fixed) |
| F7 | reproduced | reproduced | reproduced | reproduced (not fixed) |
| F8 | reproduced: 49 | reproduced | reproduced | reproduced (not fixed) |
| F9 | reproduced: `inf` | reproduced | reproduced | reproduced (not fixed) |

Read with care:

- **Eight of the nine are visible without a sanitizer** in the gcc build (seven in the clang
  build, where F5 has no symptom). F1 needs AddressSanitizer.
- F5 depends on the compiler, which is what undefined behaviour means: gcc 15 lets `1e300` and
  `inf` through, clang rejects them. `FINDINGS.md` records the clang behaviour.
- gcc's `-fsanitize=undefined` does not include the float-cast check, so the gcc sanitizer build
  prints no report for F4 and F5. The reports quoted in `FINDINGS.md` came from clang, which the
  fuzz build uses (`scripts/build-fuzz.sh`).
- The upstream column was built from upstream's `src/` at `daf1f4a`; it confirms that F2, F5 and
  F6 are fixed there and the other six are not.
