#!/usr/bin/env bash
# Correctness gate for a performance change: run it before any timed run, on the library as it
# is in t-digest-c/ right now. Nothing is benchmarked if this fails.
#
#   scripts/perf-gate.sh                 # unit suite: debug + AddressSanitizer, then release
#   FUZZ=1 scripts/perf-gate.sh base     # also replay the fuzz corpus; remember the result as "base"
#   FUZZ=1 scripts/perf-gate.sh cand     # ... and compare the failing set with "base"
#
# First it checks that nothing but the library's own source changed: in t-digest-c/, a performance
# change may touch src/*.c and src/*.h and nothing else. Every other difference from the pinned
# commit is refused: the tests, the benchmark, the fuzz suite, the bundled benchmark library
# (tests/vendor), every build file, and any new file (ignored names included; t-digest-c/build/ is
# the one exception), and any file hidden from git with an index flag. A build-flag change would
# otherwise look like a speed-up.
#   REFEREE_ONLY=1 scripts/perf-gate.sh  # only that check (scripts/perf-build.sh runs it too)
# The unit suite (tests/unit/td_test.c) must pass in both builds. The release build is the one
# with the optimizer on, which is what a performance change is timed with.
#
# The fuzz corpus replay is red at the baseline commit on purpose (README.md: it reproduces the
# open security findings), so it cannot be "green". What it can show is that a change did not
# make it worse: the set of failing replay tests after the change must equal the set before.
# Use the same compiler for both runs: the libFuzzer (clang) and standalone (gcc) builds do not
# fail the same tests.
#
# Builds go to build/perf-gate-*; nothing here needs root. The library's own `make test` is not
# used: it needs lcov, and the unit test does not compile in a plain release build on current
# toolchains (strict -std=c99 hides clock_gettime; -D_DEFAULT_SOURCE below restores it).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/t-digest-c"
NAME="${1:-current}"
[[ "$NAME" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || { echo "usage: [FUZZ=1] $0 [name]" >&2; exit 2; }
mkdir -p "$ROOT/build"

# Only src/*.c and src/*.h are the candidate's to edit. Everything else in t-digest-c/ must be
# byte-identical to the commit this workspace pins, and nothing may be added.
export GIT_NO_REPLACE_OBJECTS=1
PINNED="$(git -C "$ROOT" ls-tree HEAD t-digest-c | awk '{print $3}')"
ALLOWED='^src/[^/]+\.[ch]$'
# Tracked files that differ from the pin; a nested submodule counts when its commit moved or its
# tree is dirty or has new files.
changed="$(git -C "$SRC" diff --name-only --ignore-submodules=none "$PINNED" -- . | grep -Ev "$ALLOWED" || true)"
# New files, ignored names included. build/ (an in-tree build some documents use) is not source.
added="$(git -C "$SRC" ls-files --others -- . | grep -Ev "$ALLOWED|^build/" || true)"
# Index entries marked assume-unchanged or skip-worktree are invisible to the comparison above, so
# any such mark is refused, in the library and in the bundled benchmark library.
hidden=""
for repo in "$SRC" "$SRC/tests/vendor/google/benchmark"; do
    [[ -e "$repo/.git" ]] || continue
    marks="$(git -C "$repo" ls-files -v | grep -v '^H ' || true)"
    [[ -n "$marks" ]] && hidden+="$marks"$'\n'
done
if [[ -n "$changed$added$hidden" ]]; then
    [[ -n "$changed" ]] && printf 'changed: %s\n' $changed >&2
    [[ -n "$added" ]] && printf 'new:     %s\n' $added >&2
    [[ -n "$hidden" ]] && printf 'hidden from git (assume-unchanged or skip-worktree):\n%s' "$hidden" >&2
    echo "GATE FAILED: t-digest-c differs from the pinned commit ${PINNED:0:7} outside src/*.c and src/*.h." >&2
    echo "In the performance loop only src/*.c and src/*.h may change. New fuzz regression inputs are a" >&2
    echo "security-track change to the referee: commit them in the submodule, move the pin in a" >&2
    echo "maintainer change, and take a new baseline gate run (AGENTS.md, Workflow rules)." >&2
    exit 1
fi
echo "== only src/*.c and src/*.h differ from ${PINNED:0:7} (tests, benchmark library and build files untouched)"
[[ -n "${REFEREE_ONLY:-}" ]] && exit 0

unit() { # <dir> <description> <cmake args...>
    local dir="$ROOT/build/$1" what="$2"
    # Paths are printed relative to the repository root, so a saved gate log names no home directory.
    echo "== unit suite, $what (log: build/$1/gate.log)"
    shift 2
    mkdir -p "$dir"
    if ! { cmake -S "$SRC" -B "$dir" -DBUILD_TESTS=ON -DBUILD_BENCHMARK=OFF -DBUILD_EXAMPLES=OFF \
               -DBUILD_STATIC=OFF "$@" && cmake --build "$dir" -j "$(nproc)"; } >"$dir/gate.log" 2>&1; then
        tail -30 "$dir/gate.log" >&2
        echo "GATE FAILED: the $what build did not compile" >&2
        exit 1
    fi
    if ! "$dir/tests/td_test" >"$dir/td_test.log" 2>&1; then
        tail -30 "$dir/td_test.log" >&2
        echo "GATE FAILED: td_test, $what" >&2
        exit 1
    fi
    echo "   $(grep -E '^[0-9]+ tests' "$dir/td_test.log" || echo passed)"
}

unit perf-gate-asan "debug + AddressSanitizer" -DCMAKE_BUILD_TYPE=Debug -DENABLE_SANITIZERS=ON
unit perf-gate-release "release (-O3)" -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS=-D_DEFAULT_SOURCE

if [[ "${FUZZ:-0}" == "1" ]]; then
    if ! command -v "${CC:-clang}" >/dev/null; then
        echo "no ${CC:-clang}: falling back to ENGINE=standalone CC=gcc"
        export ENGINE=standalone CC=gcc CXX=g++
    fi
    echo "== fuzz corpus replay (builds the fuzz targets; under a minute, quiet while it runs)"
    "$ROOT/scripts/build-fuzz.sh" >/dev/null
    FUZZ_BUILD="$(cat "$ROOT/build/.last-fuzz-build")"
    # Same environment as scripts/run-fuzz.sh; without DEBUGINFOD_URLS="" every report stalls.
    export ASAN_OPTIONS="${ASAN_OPTIONS:-allocator_may_return_null=1}" DEBUGINFOD_URLS=""
    ctest --test-dir "$FUZZ_BUILD" >"$ROOT/build/perf-gate-fuzz-$NAME.log" 2>&1 || true
    failed="$ROOT/build/perf-gate-fuzz-$NAME.failed"
    grep -E '^ *[0-9]+/[0-9]+ Test' "$ROOT/build/perf-gate-fuzz-$NAME.log" | grep -v ' Passed ' |
        sed -E 's/^.*Test +#[0-9]+: ([A-Za-z0-9_]+) .*/\1/' | sort >"$failed"
    total="$(grep -cE '^ *[0-9]+/[0-9]+ Test' "$ROOT/build/perf-gate-fuzz-$NAME.log" || true)"
    echo "   $(wc -l <"$failed") of $total replay tests fail (list: build/perf-gate-fuzz-$NAME.failed)"
    [[ "$total" -gt 0 ]] || { echo "GATE FAILED: the fuzz replay did not run" >&2; exit 1; }
    base="$ROOT/build/perf-gate-fuzz-base.failed"
    if [[ "$NAME" != "base" ]]; then
        [[ -f "$base" ]] || { echo "GATE FAILED: no base result; run 'FUZZ=1 $0 base' on the unchanged library first" >&2; exit 1; }
        if ! diff "$base" "$failed" >/dev/null; then
            diff "$base" "$failed" >&2 || true
            echo "GATE FAILED: the failing set differs from base (< base, > $NAME)" >&2
            exit 1
        fi
        echo "   same failing set as base"
    fi
fi

echo "GATE PASSED ($NAME)"
