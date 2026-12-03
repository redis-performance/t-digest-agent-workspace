# Reference TMA baseline, 2026-12-02

21 top-down (TMA) runs of this workspace's unmodified benchmarks, taken on one reference machine and
stored on the shared topdown server ([TOPDOWN-SHARED.md](TOPDOWN-SHARED.md)) with the label
`experiment=baseline-2026-12-02`. They are there so that your own run has something to stand next to: collect
yours the same way, push it, and compare.

A TMA run says how the pipeline slots were spent. It is not a timing result and decides nothing
about speed; the timed benchmark protocol does that ([TMA-REPORTING.md](TMA-REPORTING.md)).

## What was measured

| | |
|---|---|
| Date | 2026-12-02 |
| Hardware class | Arm Neoverse-V2, bare metal, 96 cores, one thread per core, one NUMA node |
| System | Linux 6.14 (aarch64), glibc 2.39 |
| Compiler | gcc 13.3.0 |
| Collector | topdown-profiler 0.3.3, which runs `perf stat --topdown` (perf 6.17.9) on the process |
| Level | 1. On this CPU `perf stat --topdown` has no deeper level; `--level 2` and above return the same four shares |
| Workspace commit | `bf90f4b` |
| t-digest-c commit | `fa47431` |
| Build | the `make bench` configuration of `t-digest-c` (`-DBUILD_SHARED=ON -DBUILD_STATIC=OFF -DBUILD_TESTS=OFF -DBUILD_BENCHMARK=ON -DBUILD_EXAMPLES=OFF -DENABLE_PROFILE=OFF`, CMake `Release`): library `-O3 -DNDEBUG -std=c99 -fPIC`, benchmark `-O3 -DNDEBUG -O2 -g -ggdb -fno-omit-frame-pointer`, linked against the shared `libtdigest.so` |
| Pinning | `taskset -c 90`; the core was idle before every run |
| Window | 10 one-second intervals, started 30 to 41 s after the benchmark, inside one uninterrupted run of the timed loop (see below) |
| Repetitions | 3 per row, each a new process |
| Machine state | Not dedicated. Another benchmark job ran on other cores; 1-minute load average 1.5 to 12.8 at the start of the runs. Counting was per process |

Every run carries these labels: `experiment=baseline-2026-12-02`, `variant=baseline`, `row=<row>`,
`git=<t-digest-c short sha>`, `workspace_git`, `host=neoverse-v2-metal`, `rep=1|2|3`, `build=release-gcc`,
`compiler=gcc-13.3.0`, `pinned_cpu=90`. The server adds `tenant=tdigest`.

## Rows

One row per benchmark family in `t-digest-c/tests/benchmark/histogram_benchmark.cpp`, at the first
registered argument pair (compression 100, 10,000,000 values). The row name is the family name
without `BM_`, and the benchmark was started as:

```bash
taskset -c <cpu> t-digest-c/build/tests/histogram_benchmark --benchmark_filter='^BM_<row>/100/' --benchmark_min_time=60
```

## Results

Percent of pipeline slots. Each run's value is the mean of its one-second intervals; the first line
of a table is the mean of the three runs and, in brackets, their lowest and highest. The identifiers
are the run ids on the shared server.

### `td_add_uniform_dist`

| | Retiring | Frontend_Bound | Backend_Bound | Bad_Speculation |
|---|---|---|---|---|
| mean of 3 (range) | **27.1** (27.1 to 27.1) | **23.6** (23.6 to 23.7) | **18.7** (18.6 to 18.7) | **30.6** (30.6 to 30.6) |
| rep 1: `b6b4d7fc-d3b9-4e02-bb9f-aeb9d8ac5992` | 27.1 | 23.7 | 18.6 | 30.6 |
| rep 2: `9a9c77f7-dfa8-46ec-a472-c00788108e0c` | 27.1 | 23.6 | 18.7 | 30.6 |
| rep 3: `21a4015c-ebaf-4faa-9c2e-e4a0ac0e5071` | 27.1 | 23.6 | 18.7 | 30.6 |

### `td_add_lognormal_dist`

| | Retiring | Frontend_Bound | Backend_Bound | Bad_Speculation |
|---|---|---|---|---|
| mean of 3 (range) | **27.0** (27.0 to 27.1) | **23.6** (23.5 to 23.7) | **18.7** (18.5 to 18.8) | **30.7** (30.6 to 30.7) |
| rep 1: `be5730fd-2636-4e49-a664-68bd080c9ba7` | 27.0 | 23.5 | 18.8 | 30.6 |
| rep 2: `6b06f487-3a7e-4329-b1ef-c54decaf5ea8` | 27.0 | 23.6 | 18.6 | 30.7 |
| rep 3: `acba5a46-b440-411e-9556-75e23f7c0085` | 27.1 | 23.7 | 18.5 | 30.7 |

### `td_quantile_lognormal_dist`

| | Retiring | Frontend_Bound | Backend_Bound | Bad_Speculation |
|---|---|---|---|---|
| mean of 3 (range) | **43.7** (43.4 to 43.8) | **7.1** (7.0 to 7.2) | **29.0** (28.6 to 29.9) | **20.2** (19.7 to 20.5) |
| rep 1: `6ff4e617-c8b3-4a89-b74f-71e4666dbbf1` | 43.8 | 7.2 | 28.6 | 20.4 |
| rep 2: `6e3948d2-f9bd-4dee-99ad-0df3622082dd` | 43.4 | 7.0 | 29.9 | 19.7 |
| rep 3: `5b1031dc-3714-47c3-8e04-ce1c3641dce8` | 43.8 | 7.1 | 28.6 | 20.5 |

### `td_quantile_lognormal_dist_given_array`

| | Retiring | Frontend_Bound | Backend_Bound | Bad_Speculation |
|---|---|---|---|---|
| mean of 3 (range) | **72.3** (72.2 to 72.3) | **25.2** (25.2 to 25.2) | **2.4** (2.3 to 2.5) | **0.1** (0.1 to 0.1) |
| rep 1: `2ca4674f-b72b-497c-b64c-af29949a9b4a` | 72.3 | 25.2 | 2.4 | 0.1 |
| rep 2: `147e4a97-6d84-4e8d-8f7a-3dde36c7612f` | 72.2 | 25.2 | 2.5 | 0.1 |
| rep 3: `cbb2a23c-c2a9-4eda-95e7-62aec954ea56` | 72.3 | 25.2 | 2.3 | 0.1 |

### `td_quantiles_lognormal_dist_given_array`

| | Retiring | Frontend_Bound | Backend_Bound | Bad_Speculation |
|---|---|---|---|---|
| mean of 3 (range) | **71.7** (71.7 to 71.7) | **26.4** (26.4 to 26.4) | **1.8** (1.8 to 1.9) | **0.1** (0.1 to 0.1) |
| rep 1: `fe5d93f2-d072-4c18-8b9f-742020800816` | 71.7 | 26.4 | 1.8 | 0.1 |
| rep 2: `07860076-2fa5-4c74-a0f9-2fb698d0990c` | 71.7 | 26.4 | 1.9 | 0.1 |
| rep 3: `79357dc0-b66e-4efe-852c-963c0a8a6539` | 71.7 | 26.4 | 1.8 | 0.1 |

### `td_merge_lognormal_dist`

| | Retiring | Frontend_Bound | Backend_Bound | Bad_Speculation |
|---|---|---|---|---|
| mean of 3 (range) | **64.9** (64.7 to 65.0) | **17.2** (16.9 to 17.4) | **17.0** (16.6 to 17.4) | **1.0** (0.8 to 1.2) |
| rep 1: `d616492d-758c-4eea-9918-20151b495de6` | 65.0 | 17.3 | 16.6 | 1.0 |
| rep 2: `2584d77f-5410-44fb-bbc4-fe59500ee9cd` | 64.7 | 17.4 | 16.9 | 1.2 |
| rep 3: `f395a301-269a-45f0-b5b0-914a96a18c33` | 64.9 | 16.9 | 17.4 | 0.8 |

### `td_trimmed_mean_symmetric_lognormal_dist`

| | Retiring | Frontend_Bound | Backend_Bound | Bad_Speculation |
|---|---|---|---|---|
| mean of 3 (range) | **46.8** (46.4 to 47.1) | **6.1** (6.0 to 6.3) | **37.1** (36.6 to 37.5) | **9.9** (9.5 to 10.6) |
| rep 1: `e1f53410-2e0b-422b-b4a2-ad08789415dd` | 46.9 | 6.0 | 37.5 | 9.5 |
| rep 2: `2f726930-d068-46b2-8af6-aedc863baa56` | 47.1 | 6.0 | 37.3 | 9.7 |
| rep 3: `1a5b4e7a-6194-4235-b681-5186761f97f4` | 46.4 | 6.3 | 36.6 | 10.6 |

The largest difference between repetitions of one row is 1.3 points (`td_quantile_lognormal_dist`, Backend_Bound).
A difference between your run and the baseline that is no larger than the range in its row is not a finding.

- Inside each of the 21 runs the intervals agree to under one point, most to 0.1, so the differences between repetitions come with the new process. Five families seed their input from `std::random_device`, so each process times different data; the two `_given_array` families use a fixed seed and repeat to 0.2 point.

## Find the runs

The server lists by start time and defaults to the last 24 hours, so always pass `last_hours`
(8760 is one year):

```bash
scripts/topdown_shared.py call list_profiling_runs '{"last_hours": 8760, "labels": {"experiment": "baseline-2026-12-02", "tenant": "tdigest"}}'
scripts/topdown_shared.py call list_profiling_runs '{"last_hours": 8760, "labels": {"experiment": "baseline-2026-12-02", "tenant": "tdigest", "row": "td_add_uniform_dist"}}'
scripts/topdown_shared.py call get_funnel '{"run_id": "b6b4d7fc-d3b9-4e02-bb9f-aeb9d8ac5992", "level": 1}'
scripts/topdown_shared.py call query_bottlenecks '{"last_hours": 8760, "min_percentage": 0, "labels": {"experiment": "baseline-2026-12-02", "tenant": "tdigest", "row": "td_add_uniform_dist"}}'
```

The other workspaces' baselines carry the same `experiment` label; `tenant` keeps the list to this
one. The list shows ids, start times and process names, not labels, and at most the 20 most recent
matches: add `row` to narrow it, and take the row of a run id from the tables above.

## Compare your run

Collect with the same row, window and labels of your own (`experiment=<EXP>`, `row=<row>`), push it
(`scripts/topdown_shared.py push <run id> --db experiments/<EXP>/tma.db`), then compare by run id,
baseline first:

```bash
scripts/topdown_shared.py call compare_runs '{"run_id_a": "b6b4d7fc-d3b9-4e02-bb9f-aeb9d8ac5992", "run_id_b": "<your pushed run id>"}'
scripts/topdown_shared.py call compare_funnel '{"run_id_a": "b6b4d7fc-d3b9-4e02-bb9f-aeb9d8ac5992", "run_id_b": "<your pushed run id>", "label_a": "baseline-2026-12-02", "label_b": "<EXP>", "level": 1}'
```

Two baseline repetitions against each other show what "no difference" looks like:

```bash
scripts/topdown_shared.py call compare_runs '{"run_id_a": "b6b4d7fc-d3b9-4e02-bb9f-aeb9d8ac5992", "run_id_b": "9a9c77f7-dfa8-46ec-a472-c00788108e0c"}'
```

`compare_by_labels` takes the latest run that matches each label set, which may be someone else's.
Use run ids when it matters.

## Collect the same way

The baseline was built in `t-digest-c/build` with the commands below (the library's CMake file
defaults to `Release` when no build type is given). `scripts/perf-build.sh base` is the same
configuration in `build/perf-base`; in an experiment use that script and
`build/perf-base/tests/histogram_benchmark`, so that nothing is built inside the submodule
([PARTICIPANTS.md](PARTICIPANTS.md#the-loop-in-commands)).

```bash
(cd t-digest-c && git submodule update --init --recursive && mkdir -p build && cd build && \
  cmake -DBUILD_SHARED=ON -DBUILD_STATIC=OFF -DENABLE_CODECOVERAGE=OFF -DBUILD_TESTS=OFF \
        -DBUILD_BENCHMARK=ON -DBUILD_EXAMPLES=OFF -DENABLE_PROFILE=OFF .. && make -j8)

taskset -c <cpu> t-digest-c/build/tests/histogram_benchmark --benchmark_filter='^BM_td_merge_lognormal_dist/100/' --benchmark_min_time=60 > /dev/null &
BP=$!
sleep 30
uvx --from topdown-profiler==0.3.3 topdown collect --process histogram_benchmark --level 1 --duration 10s \
  --db experiments/<EXP>/tma.db --label experiment=<EXP> --label variant=candidate --label row=td_merge_lognormal_dist \
  --label git=<t-digest-c short sha> --label node=<generic name> --label platform=<generic arch>
kill $BP
```

Why 30 s and `--benchmark_min_time=60`: every family builds its input (and, for the quantile,
merge and trimmed-mean families, a 10,000,000-value digest) before the timed loop, and
google-benchmark repeats that setup for each calibration pass. With a 60 s minimum the benchmark is
inside one uninterrupted run of the timed loop from about 25 s to at least 58 s after start on the
reference machine. A window that overlaps setup measures the random-number generator and
`td_add`, not the family. On a slower machine, check where your window fell: the intervals of a
good run agree with each other.

## Caveats

- The reference hardware differs from yours. Compare shapes, not absolute numbers: which category
  dominates, and which way a category moves between your baseline and your candidate on your own
  machine. A share on another CPU, compiler or kernel is a different measurement.
- TMA is not a timing result. Slot shares add up to 100%, so one share falling makes the others
  rise. A higher Retiring share alone is not a speed-up.
- Level 1 only. There are no Memory_Bound, Core_Bound or other children in these runs.
- Three repetitions on a shared machine. The range in each table is all that is known about
  variation; it is not a confidence interval.
- `perf stat --topdown` on this CPU rotates three counter groups, each counting about a third to
  two thirds of the time. When another user of the counters is active on the machine, intervals
  come back with shares missing, and topdown 0.3.3 then files the value under the wrong category.
  Every baseline run was checked: each interval has four shares that sum to 100 (within 3). Check
  yours the same way before you compare: `topdown export --run-id <id> --db <db> -o run.json`, then
  every `timestamp` in `samples` must have all four metric names. `topdown query` shows only the
  run's averages and hides this.
- topdown matches `--process` against every command line on the machine, its own included, so the
  `pid` label lists the benchmark and the collector. Start the benchmark and the collection from a
  script, not from one long shell command that contains the process name, or that shell is counted too.
- By default topdown labels a run with the machine's hostname (`node`, and `platform` when it finds
  no cloud instance type). Pass `--label node=<generic name> --label platform=<generic arch>`, as
  above, before pushing a run to a shared server.
- Run ids are the server's. The local ids from the collection machine are in each run's
  `source_run_id` label.


## Reference sampling profiles

`baselines/profiles/<row>.folded` holds one folded-stack CPU profile per benchmark row, captured on the same
hardware class as the TMA baseline (`perf record`, then `scripts/pyroscope.py fold`). They need no server:

```bash
scripts/pyroscope.py top-file  baselines/profiles/<row>.folded                      # where the time goes
scripts/pyroscope.py diff-file baselines/profiles/<row>.folded your-capture.folded  # against your own capture
```

Captured 2026-11-30 and 2026-12-01 at the library commit named above. A profile from other hardware or another
compiler is a map of where to look, not a number to match: capture your own baseline on your machine before
you compare a candidate against anything.
