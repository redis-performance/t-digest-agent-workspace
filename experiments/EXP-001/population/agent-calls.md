# EXP-001 agent calls

Codex subagents inherited the same GPT-6 coordinator model (runtime version undisclosed).

`collaboration.spawn_agent`

```json
{
  "task_name": "proposer_1",
  "fork_turns": "none",
  "message": "You are proposer 1. Read only experiments/EXP-001/population/brief.md for task context, plus relevant source and referee files as permitted by that brief. Return exactly one proposal in the brief's format as your final answer. Do not edit files or read other experiment records."
}
```

`collaboration.spawn_agent`

```json
{
  "task_name": "proposer_2",
  "fork_turns": "none",
  "message": "You are proposer 2. Read only experiments/EXP-001/population/brief.md for task context, plus relevant source and referee files as permitted by that brief. Return exactly one proposal in the brief's format as your final answer. Do not edit files or read other experiment records."
}
```

`collaboration.spawn_agent`

```json
{
  "task_name": "proposer_3",
  "fork_turns": "none",
  "message": "You are proposer 3. Read only experiments/EXP-001/population/brief.md for task context, plus relevant source and referee files as permitted by that brief. Return exactly one proposal in the brief's format as your final answer. Do not edit files or read other experiment records."
}
```

`collaboration.followup_task`

```json
{
  "target": "proposer_1",
  "message": "You are voter 1, resuming your proposer session. Read experiments/EXP-001/population/brief.md and proposal-2.md and proposal-3.md in that directory. Rank those two proposals best first, giving one sentence of reason for each. Optionally state one blocking correctness or measurement-validity objection against any proposal (including your own) or state none. Return only your ballot as your final answer. Do not edit files."
}
```

`collaboration.followup_task`

```json
{
  "target": "proposer_2",
  "message": "You are voter 2, resuming your proposer session. Read experiments/EXP-001/population/brief.md and proposal-1.md and proposal-3.md in that directory. Rank those two proposals best first, giving one sentence of reason for each. Optionally state one blocking correctness or measurement-validity objection against any proposal (including your own) or state none. Return only your ballot as your final answer. Do not edit files."
}
```

`collaboration.followup_task`

```json
{
  "target": "proposer_3",
  "message": "You are voter 3, resuming your proposer session. Read experiments/EXP-001/population/brief.md and proposal-1.md and proposal-2.md in that directory. Rank those two proposals best first, giving one sentence of reason for each. Optionally state one blocking correctness or measurement-validity objection against any proposal (including your own) or state none. Return only your ballot as your final answer. Do not edit files."
}
```
