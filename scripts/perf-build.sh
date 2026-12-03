#!/usr/bin/env bash
# Build the benchmark referee against the library as it is in t-digest-c/ right now.
#
#   scripts/perf-build.sh base               # release build     -> build/perf-base
#   scripts/perf-build.sh cand               # after your change -> build/perf-cand
#   PROFILE=1 scripts/perf-build.sh base     # same flags plus -g -fno-omit-frame-pointer
#                                            #                   -> build/perf-base-prof
#
# The build is out of tree (build/ is ignored by git), so several variants can sit side by
# side and be run in turn by scripts/perf_bench.py. Nothing here needs root.
#
# Why not the library's own `make`, `make test` or `make profile`:
#   - `make` and `make test` also build the unit test, which fails to compile in a release
#     build on current toolchains and needs lcov in a coverage build. scripts/perf-gate.sh
#     builds and runs it the way that works.
#   - `make profile` sets ENABLE_PROFILE=ON, which removes -DNDEBUG and adds vectorizer report
#     flags: it is a different binary from the one that was timed. PROFILE=1 here keeps the
#     release flags and only adds debug info and frame pointers to the library.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/t-digest-c"

LABEL="${1:-}"
if [[ ! "$LABEL" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
    echo "usage: [PROFILE=1] [CC=gcc] $0 <label>     (label: letters, digits, . _ -)" >&2
    exit 2
fi
[[ -f "$SRC/tests/vendor/google/benchmark/CMakeLists.txt" ]] || {
    echo "the benchmark submodule is missing: git submodule update --init --recursive" >&2
    exit 1
}

# The timed binary must come from the pinned referee and build files: check again here, so a file
# changed after the gate ran cannot reach a benchmark.
REFEREE_ONLY=1 "$ROOT/scripts/perf-gate.sh" >/dev/null

EXTRA=""
if [[ "${PROFILE:-0}" == "1" ]]; then
    LABEL="$LABEL-prof"
    EXTRA="-g -fno-omit-frame-pointer"
fi
BUILD="$ROOT/build/perf-$LABEL"
mkdir -p "$BUILD"

echo "configuring $BUILD (log: $BUILD/configure.log)"
cmake -S "$SRC" -B "$BUILD" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_C_FLAGS="$EXTRA" \
    -DBUILD_BENCHMARK=ON \
    -DBUILD_TESTS=OFF \
    -DBUILD_EXAMPLES=OFF \
    -DBUILD_STATIC=OFF \
    >"$BUILD/configure.log" 2>&1 || { tail -20 "$BUILD/configure.log" >&2; exit 1; }

echo "building (google-benchmark is compiled on the first build of a label: about a minute; log: $BUILD/build.log)"
cmake --build "$BUILD" -j "$(nproc)" >"$BUILD/build.log" 2>&1 || { tail -30 "$BUILD/build.log" >&2; exit 1; }

{
    echo "label:      $LABEL"
    echo "built:      $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "library:    $(git -C "$SRC" rev-parse HEAD)$(git -C "$SRC" diff --quiet -- src || echo ' + uncommitted changes in src/')"
    # LC_ALL=C fixes the order the glob lists the files in, so the hash does not depend on the locale.
    echo "src sha256: $(LC_ALL=C bash -c 'cat "$1"/src/*.c "$1"/src/*.h' _ "$SRC" | sha256sum | cut -d' ' -f1)"
    echo "compiler:   $(grep -m1 '^CMAKE_C_COMPILER:' "$BUILD/CMakeCache.txt" | cut -d= -f2) ($("$(grep -m1 '^CMAKE_C_COMPILER:' "$BUILD/CMakeCache.txt" | cut -d= -f2)" --version | head -1))"
    echo "library $(grep -m1 '^C_FLAGS' "$BUILD/src/CMakeFiles/tdigest.dir/flags.make")"
    echo "binary:     build/perf-$LABEL/tests/histogram_benchmark"
    echo "bin sha256: $(sha256sum "$BUILD/tests/histogram_benchmark" | cut -d' ' -f1)"
    echo "lib sha256: $(sha256sum "$BUILD/src/libtdigest.so" | cut -d' ' -f1)"
} | tee "$BUILD/BUILD-INFO.txt"
