---
name: optimize
description: Coordinate one round of the optimization loop on t-digest-c - brief, population of three independent proposals, vote, correctness gate, A/A noise floor, interleaved benchmark, second verification, verdict and records. Use when asked to optimize, speed up or run a performance experiment or population round in this workspace.
---

# optimize — one round of the optimization loop, as coordinator

The loop and the accept rule are defined in `AGENTS.md`, section "The optimization loop". This
skill is the coordinator's procedure for one round with this repository's commands. If anything
here disagrees with `AGENTS.md`, `AGENTS.md` wins.

You are the **coordinator**. You write the brief, start the population, tally the vote, run the
gates and write the records. You never write a proposal and you never vote.

Run everything from the repository root. The change may touch `t-digest-c/src/*.c` and
`t-digest-c/src/*.h` only: nothing else in `t-digest-c/` may change or be added (tests, benchmark,
bundled benchmark library, every build file). The gate refuses otherwise. Never use
the library's own `make` targets.

## 0. Before the round

1. Read `AGENTS.md` (the loop, the pin and what is off-limits), `experiments/EXPERIMENTS.md` (what
   was already tried) and `.workspace-memory/MEMORY.md`.
2. `git -C t-digest-c status --short` must be empty: the library is at the pin. The benchmark needs
   the nested google-benchmark submodule: `git submodule update --init --recursive`, before you
   start if your agent runs in a sandbox that cannot write under `.git`.
3. `cpu-perf` MCP: call `library_status`, then `ask` with the concrete question of this round.
   Keep the tool names, inputs and what came back for the record. If the server is unavailable,
   record the exact failure; do not invent a consultation.
4. Choose the identifier: maintainers `EXP-NNN`, participants `EXP-<initials>-NN`.

```bash
EXP=EXP-<id> ; mkdir -p experiments/$EXP/population ; P=experiments/$EXP/population
cat /proc/sys/kernel/perf_event_paranoid      # above 1: no profile, no TMA, strongest verdict PARK
```

## 1. Idea and baseline

One target path and the evidence that it matters: a row of `docs/BASELINES.md`, or
`scripts/pyroscope.py top-file baselines/profiles/<row>.folded`. Not an off-limits item.

```bash
FUZZ=1 scripts/perf-gate.sh base          # the gate on the unchanged library; remembers the failing fuzz set
scripts/perf-build.sh base                # -> build/perf-base
build/perf-base/tests/histogram_benchmark --benchmark_list_tests
# A/A noise floor, today, on this machine. One family, bounded rounds:
scripts/perf_bench.py run --cpu <cpu> --rounds 3 --filter '<row regex>' --out experiments/$EXP/runs-aa base base
scripts/perf_bench.py compare experiments/$EXP/runs-aa
```

`<row regex>` selects the targeted family (for example `^BM_td_quantile_lognormal_dist/`). With
more time, add one family the change should not touch and use `--rounds 5`.

## 2. Brief

Write `$P/brief.md`: the target and why (with the numbers), the baseline medians and the per-row
noise floor from the A/A table, the machine (`experiments/$EXP/runs-aa/machine.json`: CPU model,
core type, governor, load; never a host name), the constraints (only `t-digest-c/src/*.c` and
`*.h`, no build file, the public
API and results unchanged, the off-limits list from `AGENTS.md`, one change), what the experiment
log already tried, the accept rule by reference to `AGENTS.md`, and the proposal format below.

## 3. Population: three independent proposals

Three proposers (N odd, default 3), all on the same model. Each receives **only** `brief.md` and
read access to the source, does not see the other proposals, and returns exactly one proposal
with these headings: `Hypothesis` (one falsifiable sentence), `Change` (functions and lines, as a
diff or precise description), `Expected effect and where` (rows, size), `Risk`,
`How to prove it wrong`.

Use your tool's subagents when it has them, one fresh subagent per proposer with no inherited
conversation, started together. This is how the first recorded round (EXP-001) ran, with Codex
subagents; save the exact calls as `$P/agent-calls.md`. Otherwise use separate non-interactive
runs of the same agent. With Codex that would be the following (not yet exercised in this
workspace):

```bash
for n in 1 2 3; do
  codex exec --ephemeral -s read-only -o $P/proposal-$n.md \
    "You are proposer $n in a population round. Read $P/brief.md and AGENTS.md. Do not read any other file under experiments/$EXP/. Return exactly one proposal in the format the brief gives. Do not edit files." &
done; wait
```

Save each answer unedited as `$P/proposal-<n>.md`. A proposal that touches an off-limits item or
the referee is returned to its author once; it is not fixed by the coordinator.

## 4. Vote

Each member receives the brief and the **other two** proposals (not its own), ranks them best
first with one sentence of reason each, and may raise one blocking objection, about correctness or
measurement validity only, against any proposal. Collect the ballots the same way as the
proposals (a member votes with its own proposal known to it, so resume or re-tell it which one is
its own).

Write `$P/votes.md`: every ballot verbatim, then the aggregate table:

| proposal | ranks received | rank sum | blocking objections |
|---|---|---|---|

Aggregate by rank sum; the lowest wins. With three members each proposal gets two ballots.

## 5. Agree?

- **Yes:** one proposal has the lowest rank sum outright and no blocking objection. It is the round's change.
- **No:** send all proposals, ranks and objections back to the same members for revision, save the
  revised files as `proposal-<n>-r<k>.md`, vote again, and append the revision round to
  `votes.md`. At most two revision rounds. Still no: the round ends as **no agreement**; write the
  log entry and stop.

## 6. Benchmark

Apply the agreed change to `t-digest-c/src/` exactly as proposed (you implement the proposal; you
do not improve it), keep it as a patch, then gate, build and time:

```bash
git -C t-digest-c diff > experiments/$EXP/change.patch
FUZZ=1 scripts/perf-gate.sh cand          # must end "GATE PASSED (cand)"; if not: REJECT, revert, log
scripts/perf-build.sh cand                # -> build/perf-cand
scripts/perf_bench.py run --cpu <cpu> --rounds 3 --filter '<row regex>' --out experiments/$EXP/runs-ab base cand
scripts/perf_bench.py compare experiments/$EXP/runs-ab --noise experiments/$EXP/runs-aa
```

Same CPU, same filter and same rounds as the A/A, same session. Do not build or run anything else
while a timed run is in progress.

## 7. Improvement?

Read the `compare --noise` table (`delta %` negative is faster; the bracket is the row's noise
floor). Per `AGENTS.md`: **yes** when the targeted row is at least 2% faster and marked "faster,
beyond noise", and no other row is slower by more than its noise floor plus 1%.

**No:** `git -C t-digest-c checkout -- src`, verdict **REJECT** ("within noise, floor N%" or the
regression), write the records (step 10). A new round is a new idea or a new brief.

## 8. Second empirical verification

Only after a yes in step 7 is it decisive, but always attempt it and record what happened.

```bash
git -C t-digest-c stash ; PROFILE=1 scripts/perf-build.sh base ; git -C t-digest-c stash pop
PROFILE=1 scripts/perf-build.sh cand
for v in base cand; do
  perf record -e cycles:u -F 999 --call-graph fp -o build/$v.data -- \
    taskset -c <cpu> build/perf-$v-prof/tests/histogram_benchmark --benchmark_filter='<one row>'
  perf script -i build/$v.data > build/$v.script
  scripts/pyroscope.py fold build/$v.script > experiments/$EXP/$v.folded
done
scripts/pyroscope.py top-file experiments/$EXP/base.folded
scripts/pyroscope.py diff-file experiments/$EXP/base.folded experiments/$EXP/cand.folded
```

Confirmed when the symbol the hypothesis named lost share in the candidate. Top-down instead or as
well: `docs/PARTICIPANTS.md`, section TMA, and `scripts/tma_check.py` on every exported run.

If `perf record` is refused (`perf_event_paranoid` above 1, no root): do not change system
settings; record the exact command and the first lines of the error, write the TMA tree with all
four categories `unavailable` and the reason, and add what can be had without counters, labelled
as such (for example `objdump -d --no-show-raw-insn build/perf-<label>/src/libtdigest.so` of the
changed function in both builds). The strongest verdict is then **PARK**.

## 9. Verdict

- **ACCEPT:** step 7 yes and step 8 confirmed. Commit in the submodule on a branch
  (`git -C t-digest-c commit`), do not move the pin in this repository, log it.
- **Unconfirmed** (the gain is unexplained or the mechanism differs): send the evidence back to the
  population once (a revision round as in step 5, then steps 6 to 8). Still unconfirmed, or no
  counters on this machine: **PARK**, with what would unblock it. Revert the working tree
  (`git -C t-digest-c checkout -- src`); the patch file stays in the experiment folder.
- **REJECT:** step 7 no, or the gate failed.

## 10. Records

A round without these files did not happen:

- `experiments/$EXP/population/brief.md`, `proposal-1.md`, `proposal-2.md`, `proposal-3.md`
  (and any `-r<k>` revisions), `votes.md`;
- `experiments/$EXP/README.md` from `experiments/TEMPLATE.md`: agent and model, machine, the
  cpu-perf consultation, hypothesis, change, gate result, noise floor, the `compare --noise`
  table, profile and TMA evidence or why there is none, verdict;
- `experiments/$EXP/runs-aa/`, `runs-ab/`, `change.patch`, any folded stacks;
- one entry in `experiments/EXPERIMENTS.md` with the verdict.

Finish with `git -C t-digest-c status --short` empty unless the verdict is ACCEPT.
