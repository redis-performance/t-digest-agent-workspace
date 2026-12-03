# EXP-001 ballots

Codex subagents, same inherited coordinator model (GPT-6, runtime version undisclosed). Each proposer started through `collaboration.spawn_agent` with `fork_turns="none"`, using names `proposer_1` through `proposer_3`. Each voter resumed through `collaboration.followup_task` on that same agent, receiving the brief and the other two proposals. No shell agent command was used.

## Member 1

1. **Proposal 3.** The guarded integer scan removes the floating-point recurrence and per-pair conversions, giving it the better chance of clearing the 18.31% noise floor while preserving the original interpolation.
2. **Proposal 2.** Carrying the converted weight forward preserves the arithmetic and cursor behavior, but the serial floating-point recurrence remains and compiler specialization may already eliminate some of the targeted work.

Blocking objection: none.

## Member 2

1. **Proposal 3** replaces the floating-point dependency chain with exact integer arithmetic and resumes the original scan when the bounds fail, giving it the best chance of clearing the 18.31% noise floor.
2. **Proposal 1** preserves the batched path and simplifies the scalar loop, but its gain depends on which loads and conversions the baseline compiler already removes.

**Blocking objection:** None.

## Member 3

1. **Proposal 2.** Keeping the cursor in locals and carrying the converted weight forward removes redundant work in a single implementation, with explicit writebacks that preserve the batched cursor semantics.
2. **Proposal 1.** Scalar specialization isolates the batched path, but duplicates the endpoint and interpolation logic for essentially the same steady-state scan.

**Blocking objection:** None.

## Aggregate

| Proposal | Ranks received | Median rank | Rank sum | Blocking objections |
|---|---|---:|---:|---|
| 3 | 1, 1 | 1.0 | 2 | None |
| 2 | 2, 1 | 1.5 | 3 | None |
| 1 | 2, 2 | 2.0 | 4 | None |

Proposal 3 won outright on the rank sum (2, against 3 and 4). No revision rounds.

*Added after the round:* the round was tallied by median rank with the rank sum as tie-break, the
rule at the time; the loop (`AGENTS.md`, step 4) now aggregates by rank sum alone, lowest wins.
Both give proposal 3. The ballots and the table are unchanged.
