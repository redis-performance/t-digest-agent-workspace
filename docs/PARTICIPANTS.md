# Working here: the loop in commands

For anyone running an experiment in this workspace for the first time: an exercise participant, a
new team member, an outside contributor. It says what you need, the commands behind each stage of
the loop, and what to do when a shared service or hardware counters are not available to you.

The rules are in [AGENTS.md](../AGENTS.md). **The loop itself — idea, coordinator, population of
three proposals, vote, benchmark, second verification, verdict, records — and the accept rule are
defined there, in ["The optimization loop"](../AGENTS.md#the-optimization-loop), and nowhere
else.** The `optimize` skill (`.claude/skills/optimize/SKILL.md`, the same file under
`.agents/skills/` for Codex) is the coordinator's procedure for one round. This guide explains the
commands that the skill runs.

## Get the code

```bash
git clone --recurse-submodules https://github.com/redis-performance/t-digest-agent-workspace.git
```

No GitHub account or SSH key is needed. Work in your own fork or a private copy; the submodule
remotes are not yours to push to. Nothing is opened upstream unless a maintainer asks for it.

## What you need

- `git`, `gcc` and `g++`, `cmake` 3.10 or later, `make`, `python3` 3.10 or later, `taskset`
  (util-linux). `clang` is only needed for the libFuzzer build; without it the gate
  (`FUZZ=1 scripts/perf-gate.sh`) falls back to `gcc` by itself.
- [uv](https://docs.astral.sh/uv/) for the MCP servers ([MCP-SETUP.md](MCP-SETUP.md)).
- Linux `perf` with counter access for profiles and TMA. Check what you have:
  `cat /proc/sys/kernel/perf_event_paranoid`. It has to be 1 or lower (Ubuntu ships 4);
  `sudo sysctl kernel.perf_event_paranoid=1` sets it until the next boot. This is a system
  setting and the only step in this guide that needs root. No script in this repository calls
  `sudo`. Without root you cannot capture, and [Profile](#profile) and [TMA](#tma) say what to
  record instead.
- Hardware counters. Most cloud VMs, containers and laptops under a hypervisor do not expose
  them. Apple silicon has its own path in topdown-profiler and is not comparable with Linux TMA.

## What is the same for everyone

There is no separate rule set for maintainers. A few points that newcomers ask about:

- **The machine.** Run on the machine you have. State the CPU model, the core you pinned to and
  what else was running. A result supports a decision only with its own noise floor, measured the
  same day on the same machine (an A/A run of the same binary).
- **The model.** AGENTS.md names the expected models. If you have a different agent, use it, and
  name it and its version in the record.
- **Token usage.** Record it if your agent reports it; otherwise write "not recorded".
- **Upstream.** Nothing is opened against the upstream repository by a participant.
- **Off-limits.** Upstream has already changed parts of the library since the commit pinned here
  (the sorter `td_qsort` among them). [AGENTS.md](../AGENTS.md#the-pin-and-what-is-off-limits)
  lists them; do not spend a round there.

Everything about method holds: a correctness gate before any measurement, the benchmark harness
left unedited, repeated and interleaved runs, variance reported, negative results recorded.

## The loop, in commands

These are the commands of loop stages 6 to 9 (benchmark, improvement, second verification,
verdict) plus the baseline and A/A that the coordinator needs for the brief. The population and
the vote come between step 2 and step 3 below; the `optimize` skill has them.

Everything runs from the repository root. Builds go to `build/`, which git ignores. Do not use
the library's own `make`, `make test`, `make bench` or `make profile`: on current toolchains the
first two fail to build the unit test, `make bench` deletes its build directory and runs for many
minutes, and `make profile` builds a different binary from the one you timed (see
[Profile](#profile)).

```bash
EXP=EXP-<your initials>-01 ; mkdir -p experiments/$EXP

# 1. Correctness gate on the unchanged library, then the baseline build. Do this BEFORE editing.
FUZZ=1 scripts/perf-gate.sh base      # referee untouched, unit suite (ASan + release), fuzz replay
scripts/perf-build.sh base            # -> build/perf-base (about a minute the first time)

# 2. A/A: the same build against itself gives the noise floor of this machine, today.
scripts/perf_bench.py run --cpu <cpu> --rounds 5 --filter 'BM_td_add_' --out experiments/$EXP/runs-aa base base
scripts/perf_bench.py compare experiments/$EXP/runs-aa

# 3. The change the population agreed on, in t-digest-c/src/*.c and *.h only; gate and build it.
FUZZ=1 scripts/perf-gate.sh cand
scripts/perf-build.sh cand            # -> build/perf-cand

# 4. Timed runs, baseline and candidate interleaved in one session, judged against the A/A.
scripts/perf_bench.py run --cpu <cpu> --rounds 5 --filter 'BM_td_add_' --out experiments/$EXP/runs-ab base cand
scripts/perf_bench.py compare experiments/$EXP/runs-ab --noise experiments/$EXP/runs-aa

# 5. Profile and TMA (below), then the verdict in the experiment record. To drop the change:
git -C t-digest-c checkout -- src
```

What each piece is:

- **What you may edit** is `t-digest-c/src/*.c` and `t-digest-c/src/*.h` only. The harness is
  `t-digest-c/tests/benchmark/histogram_benchmark.cpp` with the unit and fuzz suites, and the
  build files and the bundled benchmark library count with it. `scripts/perf-gate.sh` refuses to
  continue if anything in `t-digest-c/` other than `src/*.c` and `src/*.h` differs from the commit
  this workspace pins, or if a file was added anywhere else (`t-digest-c/build/` excepted) or
  hidden from git with an index flag; `scripts/perf-build.sh` checks again.
- **The correctness gate** is `scripts/perf-gate.sh`: the unit suite must pass under
  AddressSanitizer and in the optimized build. The fuzz corpus replay (`FUZZ=1`) is red at the
  pinned commit on purpose (with the clang build seven of its eight tests reproduce the security
  findings of that commit), so its rule
  is "the same tests fail before and after", which the script checks against the run named
  `base`. Keep the compiler the same for both runs: the clang and gcc builds of the fuzz
  targets do not fail the same tests.
- **The benchmark suite** has 35 rows: seven benchmarks at five compression values. `--filter`
  takes a google-benchmark regular expression; pick the rows your hypothesis is about and at
  least one family it should not touch. `build/perf-base/tests/histogram_benchmark
  --benchmark_list_tests` lists them.
- **The noise floor** of a row is the larger of the A/A difference between the two medians and
  half the spread (max minus min, over the median) of the repeated runs on either side.
  `compare` prints it per row. A baseline-versus-candidate difference smaller than the row's
  noise floor is not a result, whatever its sign. The rule for "Improvement?" is step 7 of
  [the loop in AGENTS.md](../AGENTS.md#the-optimization-loop); `compare --noise` prints the delta
  and the floor per row for it. If your noise floor is above 2%, a 2% effect cannot be shown, and
  you say so.
- `compare` uses CPU time, the median over rounds. Each round is a fresh process, and five of
  the seven families seed their input from `std::random_device`, so every process times
  different data and the A/A spread includes that input variation. Only the two `_given_array`
  families use a fixed seed. This is the referee's behaviour and is not yours to change; more
  rounds are the answer.

### Building and running the benchmark by hand

`scripts/perf-build.sh <label>` is the configuration behind the library's `make bench` target,
build only, in its own directory:

```bash
cmake -S t-digest-c -B build/perf-base -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED=ON -DBUILD_STATIC=OFF \
  -DENABLE_CODECOVERAGE=OFF -DBUILD_TESTS=OFF -DBUILD_BENCHMARK=ON -DBUILD_EXAMPLES=OFF -DENABLE_PROFILE=OFF
cmake --build build/perf-base -j "$(nproc)"
```

The library is compiled `-O3 -DNDEBUG -std=c99 -fPIC` and the benchmark links the shared
`libtdigest.so`. To run one family, or one row of it, pinned:

```bash
build/perf-base/tests/histogram_benchmark --benchmark_list_tests
taskset -c <cpu> build/perf-base/tests/histogram_benchmark --benchmark_filter='^BM_td_merge_lognormal_dist/'       # one family, 5 rows
taskset -c <cpu> build/perf-base/tests/histogram_benchmark --benchmark_filter='^BM_td_merge_lognormal_dist/100/'   # one row
```

For a profile or a TMA window the default run is too short and mostly setup. Every family
builds its input before the timed loop (and the quantile, merge and trimmed-mean families a
digest of ten million values), and google-benchmark repeats that setup for each calibration
pass. Use one row with a long minimum time, and start collecting about 30 s after the benchmark
so the window lands inside the timed loop:

```bash
taskset -c <cpu> build/perf-base/tests/histogram_benchmark \
  --benchmark_filter='^BM_td_merge_lognormal_dist/100/' --benchmark_min_time=60 > /dev/null &
BENCH=$!
sleep 30
# ... a 10 s collection here: `topdown collect` (TMA, below) or `perf record -p $BENCH -- sleep 10`
kill $BENCH
```

`--benchmark_min_time=60` worked on the reference machine ([BASELINES.md](BASELINES.md)); on a
slower one check where the window fell: the intervals of a good run agree with each other. A
window that overlaps setup measures the random-number generator and `td_add`, not the family.

How long it takes, and when it is quiet (measured on a busy 14-CPU laptop; a quiet machine is
faster):

| Step | Time | Output while it runs |
|---|---|---|
| `scripts/perf-gate.sh` (`FUZZ=1` included) | 10 s to 2 min the first time, then about 10 s | one line per stage |
| `scripts/perf-build.sh <label>`, first build of a label | 30 s to 1.5 min | two lines, then the build summary |
| One benchmark process, `--filter 'BM_td_add_'` (10 rows) | 15 to 30 s | `perf_bench.py` prints one line per process with the time left |
| One benchmark process, `--filter 'BM_td_quantiles_'` (5 rows) | about 70 s | as above |
| One benchmark process, all 35 rows | 4 to 8 min | as above. Run by hand, the binary is quiet before each row: every row first generates ten million random samples, and the read-path rows also build a digest from them |
| `run --rounds 5` on the `BM_td_add_` rows | 3 to 5 min | one line per process |

A full-suite A/A plus A/B at five rounds is over an hour: filter.

### A laptop, a shared machine, a hybrid CPU

You will probably not have a tuned benchmark host. The method still works if you report what you
had:

- **Pick the CPU and keep it.** On Intel hybrid parts the core types differ by a large factor.
  `cat /sys/devices/cpu_core/cpus /sys/devices/cpu_atom/cpus` lists the performance and the
  efficiency CPUs (the files are absent on a non-hybrid machine). Pin every run of an experiment,
  timed, profiled and TMA, to the same CPU. `perf_bench.py run` records the CPU model, the core
  type, the SMT siblings, the governor and the load average in `machine.json` next to the
  results; none of it names the host.
- **Look at the load.** If the load average is above 1, something else is running; the script
  says so. Close what you can, plug in the charger, and do not benchmark and build at once.
- **Do not change system settings you cannot change back or do not own** (governor, turbo, SMT).
  Report them instead.
- **Trust the A/A, not your expectation.** On the laptop this guide was checked on, with other
  work running, the A/A noise floor of the `td_add` rows was 12% to 26% (that run directory was
  not retained). A 2% effect cannot be seen there; the honest verdict is REJECT, "within noise,
  floor N%". More rounds
  (`--rounds 10`, or `--append` to add to a directory) narrow the median but do not remove a
  noisy neighbour.

## Profile

After the timed runs, never during them, pinned to the same CPU.

The timed build has no frame pointers and no debug info in the library, so profile a build with
the same release flags plus `-g -fno-omit-frame-pointer`, and unwind by frame pointer:

```bash
PROFILE=1 scripts/perf-build.sh base     # -> build/perf-base-prof; build it before you edit src/
PROFILE=1 scripts/perf-build.sh cand     # -> build/perf-cand-prof
```

which is this configuration, if you prefer to type it:

```bash
cmake -S t-digest-c -B build/perf-base-prof -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_FLAGS="-g -fno-omit-frame-pointer" \
  -DBUILD_BENCHMARK=ON -DBUILD_TESTS=OFF -DBUILD_EXAMPLES=OFF -DBUILD_STATIC=OFF
cmake --build build/perf-base-prof -j "$(nproc)"
```

Do not use the library's `ENABLE_PROFILE` option or `make profile` for this: it removes
`-DNDEBUG` from the C and C++ release flags, so everything guarded by `NDEBUG` is compiled back
in, and it adds compiler report flags. The profile would then describe a build with different
flags from the one you timed. The frame-pointer build is not the timed binary either (one
register fewer); say in the report that the profile comes from the `-prof` build, and if a
result hinges on it, time the `-prof` pair as well.

```bash
perf record -e cycles:u -F 999 --call-graph fp -o run.data -- \
  taskset -c <cpu> build/perf-base-prof/tests/histogram_benchmark --benchmark_filter='<row>'
perf script -i run.data > run.script
scripts/pyroscope.py --json push run.script --perf-script --sample-rate 999 --dry-run   # threads and sample counts
scripts/pyroscope.py fold run.script > run.folded
scripts/pyroscope.py top-file run.folded          # self and total share per function, and unrooted_pct
scripts/pyroscope.py diff-file baseline.folded candidate.folded
```

None of this needs a server. If `unrooted_pct` is high, the stacks were cut short: check that
you ran the `-prof` build, or capture with `--call-graph dwarf,16384` instead, and say which in
the report.

If `perf record` refuses ("Access to performance monitoring and observability operations is
limited", `perf_event_paranoid setting is 4`) and you have no root, there is no profile. Do not
change system settings on a machine that is not yours, and do not substitute a guess. Record in
the experiment report, under the profile step:

- the exact command and the first lines of the error, and the value of
  `/proc/sys/kernel/perf_event_paranoid`;
- "profile unavailable", and what would be needed: the two `perf record` captures above;
- any evidence you can get without counters, labelled as such, for example the disassembly of
  the changed function in both builds
  (`objdump -d --no-show-raw-insn build/perf-base/src/libtdigest.so | awk '/<td_add>:/,/^$/'`).
  It shows whether the compiler emitted different code; it does not show where time goes.

Without a profile or a top-down collection the second empirical verification of the loop cannot
be made, so, as AGENTS.md says, the strongest verdict on such a machine is PARK: a timing result
that passes "Improvement?" is PARK ("needs a profile"), one that does not is REJECT.

The shared Pyroscope server ([PYROSCOPE.md](PYROSCOPE.md)) is optional. Without access, skip the
push and write "not pushed: no server access" in the report. Ask whoever gave you the task if you
are meant to have access.

## TMA

Every report needs the classification in [TMA-REPORTING.md](TMA-REPORTING.md). Start one
benchmark row pinned to a core with `--benchmark_min_time=60`, wait about 30 s
([above](#building-and-running-the-benchmark-by-hand)), then, while it runs:

```bash
uvx --from topdown-profiler==0.3.3 topdown collect --process histogram_benchmark --level 1 --duration 10s \
  --db experiments/<EXP>/tma.db --label experiment=<EXP> --label variant=baseline --label row=<row> \
  --label git=<t-digest-c short sha> --label node=<generic name> --label platform=<generic arch>
uvx --from topdown-profiler==0.3.3 topdown query --run-id <run id> --db experiments/<EXP>/tma.db
```

- **Always pass `node` and `platform`.** By default topdown writes the machine's hostname into
  the `node` label, and into `platform` when it finds no cloud instance type. Labels travel with
  a pushed run, and every tenant of the shared server can read every run. Use a neutral alias
  such as `node=laptop-1 platform=x86_64-hybrid-ecore`; [BASELINES.md](BASELINES.md) does the
  same.
- `row` is the family name without `BM_` (`td_add_uniform_dist`), as in BASELINES.md, so your run
  can be found next to the baseline of the same row.
- **Check the run before you trust or push it.** Each one-second interval must have all four
  shares, summing to about 100:

  ```bash
  uvx --from topdown-profiler==0.3.3 topdown export --run-id <run id> --db experiments/<EXP>/tma.db -o experiments/<EXP>/run.json
  scripts/tma_check.py experiments/<EXP>/run.json
  ```

  On a shared machine, another user of the counters (someone's `perf stat --topdown -a`) makes
  perf drop columns, and topdown then files a value under the wrong category. `topdown query`
  shows only the run's averages and hides it. A run that fails the check is collected again,
  not repaired.
- The `topdown` MCP server offers the same as `collect_topdown`, `list_profiling_runs` and
  `query_bottlenecks`. ARM Linux reports level 1 only.
- Without counter access the command prints `Error: perf_event_paranoid=4 (too restrictive)`
  and stores nothing: quote that line in the "unavailable" tree below.

On a hybrid CPU the two core types have different counters. Collect on the CPU you timed on and
state the core type; a P-core tree and an E-core tree are not comparable.

If the collection says "No samples collected" on an ARM host, take the level-1 shares from perf
directly and keep the raw output:

```bash
perf stat --topdown -I1000 -x, -p <pid> 2> experiments/<EXP>/tma-raw.csv   # stop it with Ctrl-C
```

If you cannot collect at all, the report still carries the tree, with every category
`unavailable` and the reason:

```text
Pipeline Slots (100%) — <architecture / workload / baseline>
├── Frontend_Bound      unavailable
├── Bad_Speculation     unavailable
├── Backend_Bound       unavailable
└── Retiring            unavailable
Reason: perf_event_paranoid=4 and no root on this machine. Needed: a level-1 collection of
<binary> pinned to one core, baseline and candidate.
```

## The shared topdown server (optional)

Runs collected on your machine stay in the `--db` file you named. A shared topdown server holds
runs pushed from many machines, including the maintainers' reference baselines listed in
[BASELINES.md](BASELINES.md), so you can put your candidate next to them. Nothing in the minimum
loop needs it.

- Access is by credentials that the organiser hands out; they go in a private file outside the
  repository ([TOPDOWN-SHARED.md](TOPDOWN-SHARED.md)), never in a report or a commit. Without
  them, write "not pushed: no server access" in the report.
- `scripts/topdown_shared.py status` says whether it is configured and reachable, and as which
  user.
- `scripts/topdown_shared.py push RUN_ID --db PATH` pushes one local run, for example
  `--db experiments/<EXP>/tma.db`. Record the run id in the report.
- The list and query tools show only runs that **started in the last 24 hours** unless told
  otherwise. To see older runs, such as the baselines, pass `last_hours`:

  ```bash
  scripts/topdown_shared.py call list_profiling_runs '{"last_hours":168}'
  ```

  An empty list usually means the window is too short, not that the server is empty.
- The list returns **at most the 20 most recent matches, from every tenant together**. Filter by
  labels, and narrow to one row when a set is larger than 20 (the baseline is 21 runs):

  ```bash
  scripts/topdown_shared.py call list_profiling_runs \
    '{"last_hours":168, "labels":{"tenant":"<tenant>", "experiment":"<EXP>", "row":"td_add_uniform_dist"}}'
  ```

  BASELINES.md gives the exact labels and run ids of the baselines. Compare by run id.

## What to hand in

One experiment folder, `experiments/<EXP>/`, holding:

- `population/`: `brief.md`, `proposal-1.md` to `proposal-3.md` and `votes.md`. A round without
  them did not happen;
- `README.md`, written from [the experiment template](../experiments/TEMPLATE.md): the
  hypothesis, the change, the gate result, the exact commands, the machine, the A/A noise floor,
  the baseline-versus-candidate table, the profile and TMA evidence or why there is none, the
  cpu-perf consultation ([PERFORMANCE-MCP.md](PERFORMANCE-MCP.md)), the verdict and the paths
  you rejected;
- the raw results: the `runs-aa/` and `runs-ab/` directories, and any `tma.db`, folded stacks or
  disassembly you refer to. `perf.data` files are large and ignored by git; keep the folded
  stacks instead.

Then add one entry to `experiments/EXPERIMENTS.md` under "Participant experiments": the
identifier, the title, the date, the verdict and a link to the folder. A rejected experiment is
logged exactly like an accepted one.

Use an identifier that cannot collide with the maintainers' numbering (`EXP-NNN`, `SEC-NNN`) or
with another participant: `EXP-<your initials>-01`, `-02`, and so on. If someone in your group
shares your initials, add a letter (`EXP-JSM-01`). Use the same identifier as the `experiment`
label on anything you push to a shared server, where every participant's runs sit side by side.
Do not edit the summary counts in the README.

The change itself stays on a branch of your fork of the submodule, or as a patch file in the
experiment folder (`git -C t-digest-c diff > experiments/<EXP>/change.patch`); it is committed in
the submodule only on ACCEPT. Revert the working tree otherwise
(`git -C t-digest-c checkout -- src`).
