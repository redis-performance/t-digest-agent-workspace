# EXP-NNN (or SEC-NNN) — <one-line title> (YYYY-MM-DD) · **ACCEPT | REJECT | PARK | NO AGREEMENT**

<!-- Participants: EXP-<initials>-NN, in experiments/<identifier>/README.md, plus one line in
     EXPERIMENTS.md. See docs/PARTICIPANTS.md. -->

<!-- Security entries (SEC-NNN) use this file too, with these sections only: Agent, Machine,
     Hypothesis (the surface and why), Change, Correctness (the "Verify" list of the security
     workflow in AGENTS.md, with the finding numbers), Verdict, Notes. They have no Population,
     Noise floor, Benchmark, Second verification or TMA section. -->

<!-- The loop and the accept rule are defined once, in AGENTS.md ("The optimization loop"). This
     template only names the evidence each stage leaves. -->

**Agent.** Coordinator agent, model and version; the same for the population. Token usage, or
"not recorded".

**Population.** `population/brief.md`, `population/proposal-1.md` … `proposal-3.md`,
`population/votes.md`. Which proposal won, its rank sum, objections, revision rounds — or
"no agreement".

**Machine.** CPU model (no host name), the CPU pinned to and its core type, governor, load
average, what else was running. `perf_bench.py run` writes these to `machine.json`.

**Consultation.** The `cpu-perf` calls made before choosing the hypothesis: UTC time, tool,
question, what came back, whether it changed the plan — or the exact failure
([docs/PERFORMANCE-MCP.md](../docs/PERFORMANCE-MCP.md)).

**Hypothesis.** The winning proposal's one falsifiable sentence.

**Change.** What was modified, minimal diff summary. Files touched.

**Correctness.** `scripts/perf-gate.sh`, before any timed run.
- referee files unchanged — yes/no
- unit suite, ASan build and release build — pass/fail
- fuzz corpus + regressions replay (`FUZZ=1`) — same failing set as base: yes/no

**Noise floor.** A/A of the baseline build, same session, same CPU: the exact command, rounds,
and the per-row floor from `scripts/perf_bench.py compare`.

**Benchmark and "Improvement?".** Same-session base vs candidate, interleaved. Exact commands and
the `compare --noise` table, then yes or no by the rule in AGENTS.md (loop step 7), naming the
targeted row and its noise floor.

**Second empirical verification.** The profile of the same binaries that were timed (did the
target symbol's share drop?) or the top-down breakdown (did the predicted bucket move?), per
AGENTS.md (loop step 8) — or the exact command and error that refused it.

**TMA.** Baseline and candidate trees as in [docs/TMA-REPORTING.md](../docs/TMA-REPORTING.md),
with run ids and whether they were pushed — or all four categories `unavailable` and the reason.

**Verdict.** ACCEPT (committed as `<sha>` in the submodule) / REJECT (reverted) /
PARK (why, and what unblocks it) / no agreement — as AGENTS.md defines them.

**Notes.** Anything the next agent would otherwise have to rediscover. Negative results,
false starts, environment quirks.
