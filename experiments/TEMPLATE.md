# EXP-NNN / SEC-NNN — <one-line title> (YYYY-MM-DD) · **ACCEPT | REJECT | PARK**

<!-- Participants: EXP-<initials>-NN, in experiments/<identifier>/README.md, plus one line in
     EXPERIMENTS.md. See docs/PARTICIPANTS.md. -->

**Agent.** Agent and model version. Token usage, or "not recorded".

**Machine.** CPU model (no host name), the CPU pinned to and its core type, governor, load
average, what else was running. `perf_bench.py run` writes these to `machine.json`.

**Consultation.** The `cpu-perf` calls made before choosing the hypothesis: UTC time, tool,
question, what came back, whether it changed the plan — or the exact failure
([docs/PERFORMANCE-MCP.md](../docs/PERFORMANCE-MCP.md)).

**Hypothesis.** One falsifiable sentence, written *before* touching code.

**Change.** What was modified, minimal diff summary. Files touched.

**Correctness.** `scripts/perf-gate.sh`, before any timed run.
- referee files unchanged — yes/no
- unit suite, ASan build and release build — pass/fail
- fuzz corpus + regressions replay (`FUZZ=1`) — same failing set as base: yes/no

**Noise floor.** A/A of the baseline build, same session, same CPU: the exact command, rounds,
and the per-row floor from `scripts/perf_bench.py compare`.

**Step 1 — Benchmark.** Same-session base vs patch, interleaved, both compilers if available.
Exact commands and the `compare --noise` table. Accept signal: ≥ +2% on the targeted path, no
regression > 1% elsewhere, beyond the noise floor, stable over at least 3 rounds.

**Step 2 — Profile.** Did the predicted bottleneck actually shift? Accept signal: target
symbol's CPU % dropped, or IPC up, or branch-miss rate down — and no surprising new
bottleneck.

**TMA.** Baseline and candidate trees as in [docs/TMA-REPORTING.md](../docs/TMA-REPORTING.md),
with run ids and whether they were pushed — or all four categories `unavailable` and the reason.

**Verdict.** ACCEPT (committed as `<sha>` in the submodule) / REJECT (reverted) /
PARK (why, and what unblocks it).

**Notes.** Anything the next agent would otherwise have to rediscover. Negative results,
false starts, environment quirks.
