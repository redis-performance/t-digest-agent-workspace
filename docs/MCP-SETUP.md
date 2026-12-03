# MCP server setup

Four MCP servers are wired into this workspace for both Claude and Codex:

| Server | What it is for | Rule |
|---|---|---|
| `cpu-perf` | Source retrieval and evidence checks | [PERFORMANCE-MCP.md](PERFORMANCE-MCP.md) |
| `topdown` | Collect, store, query and compare TMA runs with topdown-profiler | [TMA-REPORTING.md](TMA-REPORTING.md) |
| `pyroscope` | Read-only queries over pushed sampling profiles | [PYROSCOPE.md](PYROSCOPE.md) |
| `topdown-shared` | Push TMA runs collected here to the shared topdown server, and query everyone's | [TOPDOWN-SHARED.md](TOPDOWN-SHARED.md) |

Both agents start them through one launcher, `scripts/mcp-serve.sh`, at pinned versions:

- Claude reads `.mcp.json` and asks once to approve the project servers.
- Codex reads `.codex/config.toml` after the project is trusted.

Start the agent from the repository root: both files name the launcher by a relative path.

To see what each agent has loaded, without opening a session:

```bash
claude mcp list     # the four servers; "Pending approval" until you start `claude` here once and approve them
codex mcp list      # lists the four only once this directory is a trusted project in Codex
```

A server with the same name in your own user-level configuration (a `cpu-perf` you added
earlier, for example) shadows or conflicts with the project one; `claude mcp list` reports it
under "Conflicting scopes". The session's tool list is the final word on what is connected.

The only prerequisite is [uv](https://docs.astral.sh/uv/). The first start downloads the
packages; later starts use uv's cache.

```bash
scripts/mcp-serve.sh check    # resolved versions and storage, without secrets
```

## Unattended Codex runs: what is pre-approved

In an interactive session both agents ask before a tool runs. A non-interactive Codex run
(`codex exec`, which is how a population round starts its members) cannot ask: it runs a tool only
if the server marks it read-only or the project pre-approves it, and refuses the rest with
`MCP tool call requires approval, but approval policy is never`. `cpu-perf` marks its tools
read-only. The other three servers do not, so `.codex/config.toml` pre-approves their read-only
tools one by one (`mcp_servers.<server>.tools.<tool>.approval_mode = "approve"`):

| Server | Pre-approved (read only) | Not pre-approved |
|---|---|---|
| `topdown` | `list_profiling_runs`, `query_bottlenecks`, `query_by_bottleneck`, `get_funnel`, `compare_funnel`, `compare_runs`, `compare_by_labels`, `explain_metric`, `export_topdown_run` | `collect_topdown` (runs `perf` on this machine), `import_topdown_run` (writes to the store), every `stax_*` and `apple_*` tool |
| `topdown-shared` | `topdown_shared_status` and the same eight list, query, compare and explain tools | `import_topdown_run` (pushes a run to the shared server) |
| `pyroscope` | `pyroscope_status`, `pyroscope_labels`, `pyroscope_top`, `pyroscope_diff` (the server has no other tool) | — |

In an unattended run, a tool that is not pre-approved goes through its command-line client
instead, where the command itself is what gets reviewed: `topdown collect` to collect
([PARTICIPANTS.md](PARTICIPANTS.md#tma)), `scripts/topdown_shared.py push` to push
([TOPDOWN-SHARED.md](TOPDOWN-SHARED.md)), `scripts/pyroscope.py push` for profiles
([PYROSCOPE.md](PYROSCOPE.md)). Do not add a collecting, importing or pushing tool to the
pre-approved list. Checked with Codex 0.172.0 on 2026-12-03: one call per server succeeds in
`codex exec` with no command-line override, and `collect_topdown` is refused.

## Where topdown stores runs

By default, runs go to a local SQLite file (`~/.topdown/data.db`). Nothing leaves the machine.

To write to a shared PostgreSQL database instead, set:

```bash
TOPDOWN_BACKEND=postgresql
TOPDOWN_DSN=postgresql://USER:PASSWORD@HOST:5432/DBNAME
```

Put them in the environment, or in a private file outside the repository
(`~/.config/perf-agent-workspace/mcp.env`, `KEY=VALUE` lines, mode 0600). The environment wins
over the file. `PERF_WORKSPACE_ENV` points at a different file. Each server is given only its
own keys from the file (`TOPDOWN_*`, `TOPDOWN_SHARED_*` or `PYROSCOPE_*`), and `cpu-perf` none.

- The first connection creates the `runs` and `samples` tables, so the database user needs the
  right to create tables until they exist.
- A shared database is a convenience for comparing runs. The files committed under
  `experiments/` stay the record.

## Rules

- Endpoints, credentials, private addresses and host names never go into this public
  repository, an experiment report or a log.
- `collect_topdown` profiles a process on the machine where the server runs. Run it on the
  benchmark host, after the timed runs, never during them.
- TMA needs hardware counters. Most cloud VMs and containers do not expose them; see the
  [topdown-profiler prerequisites](https://github.com/redis-performance/topdown-profiler#prerequisites).
- If a server does not start, record the exact failure in the experiment record, as
  PERFORMANCE-MCP.md requires. Do not skip it silently.

## Versions

`scripts/mcp-serve.sh` pins `topdown-profiler` 0.3.3 and `cpu-perf` 0.1.1 (checked on
2 December 2026). `TOPDOWN_VERSION` and `CPU_PERF_VERSION` override them for a single run.
Use topdown-profiler 0.3.3 or later: it is the first release that can export a run for the
shared server, and the first whose collection works on ARM hosts where only per-process counting
returns values.
