#!/usr/bin/env python3
"""Timed runs of the benchmark referee, interleaved between two builds, and their comparison.

  scripts/perf_bench.py run --cpu 4 --rounds 5 --filter 'BM_td_add' --out DIR base base   # A/A
  scripts/perf_bench.py run --cpu 4 --rounds 5 --filter 'BM_td_add' --out DIR base cand   # A/B
  scripts/perf_bench.py compare DIR [--noise AA_DIR]

The labels name builds made by scripts/perf-build.sh (build/perf-<label>). `run` never edits or
rebuilds anything: it starts the unmodified google-benchmark binary once per build per round,
pinned to one CPU, alternating the order each round (a b, b a, a b, ...) so drift hits both
sides, and prints one line per process so a long run is never silent. The host name is removed
from the results and paths are kept relative, so a run directory can be committed as it is.
Standard library only.

`compare` reads CPU time, not wall time: on a machine that is doing anything else, wall time
measures the neighbours. See docs/PARTICIPANTS.md for how the numbers are meant to be used.
"""
import argparse
import json
import os
import pathlib
import platform
import statistics
import subprocess
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parent.parent
SLOTS = "ab"


def read(path):
    try:
        return pathlib.Path(path).read_text().strip()
    except OSError:
        return "unavailable"


def cpu_list(text):
    cpus = set()
    for part in text.split(","):
        if "-" in part:
            lo, hi = part.split("-")
            cpus.update(range(int(lo), int(hi) + 1))
        elif part.strip().isdigit():
            cpus.add(int(part))
    return cpus


def machine(cpu):
    """What a report has to state about the machine, without a host name."""
    model = "unknown"
    for line in read("/proc/cpuinfo").splitlines():
        if line.lower().startswith(("model name", "cpu part", "hardware")):
            model = line.split(":", 1)[1].strip()
            break
    sysfs = f"/sys/devices/system/cpu/cpu{cpu}"
    kind = "not a hybrid CPU (or the kernel does not say)"
    for name, label in (("cpu_core", "performance core (P)"), ("cpu_atom", "efficiency core (E)")):
        cpus = read(f"/sys/devices/{name}/cpus")
        if cpus != "unavailable" and cpu in cpu_list(cpus):
            kind = f"{label}; {name} CPUs are {cpus}"
    return {
        "arch": platform.machine(),
        "cpu_model": model,
        "kernel": platform.release(),
        "pinned_cpu": cpu,
        "core_type": kind,
        "smt_siblings_of_pinned_cpu": read(f"{sysfs}/topology/thread_siblings_list"),
        "governor": read(f"{sysfs}/cpufreq/scaling_governor"),
        "turbo_disabled": read("/sys/devices/system/cpu/intel_pstate/no_turbo"),
        "online_cpus": os.cpu_count(),
        "perf_event_paranoid": read("/proc/sys/kernel/perf_event_paranoid"),
    }


def scrub(path):
    """google-benchmark records the host name; results are committed to a public repository."""
    doc = json.loads(path.read_text())
    doc.get("context", {}).pop("host_name", None)
    path.write_text(json.dumps(doc, indent=2) + "\n")


def cmd_run(args):
    if len(args.labels) != 2:
        sys.exit("give two labels: 'base base' for an A/A run, 'base cand' for a comparison")
    bins = []
    for label in args.labels:
        # Relative to the repository root, so no home directory ends up in a committed result.
        binary = pathlib.Path("build") / f"perf-{label}" / "tests" / "histogram_benchmark"
        if not (ROOT / binary).is_file():
            sys.exit(f"{binary} not found: run scripts/perf-build.sh {label}")
        bins.append(binary)
    if args.cpu not in os.sched_getaffinity(0):
        sys.exit(f"CPU {args.cpu} is not available to this process")
    out = pathlib.Path(args.out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    if any(out.glob("r*.json")) and not args.append:
        sys.exit(f"{out} already holds runs; use another --out, or --append to add rounds")
    first = 1 + max([int(p.name[1:].split(".")[0]) for p in out.glob("r*.json")], default=0)

    info = machine(args.cpu)
    info.update(
        {
            "started_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
            "loadavg_start": read("/proc/loadavg"),
            "slots": {SLOTS[i]: args.labels[i] for i in range(2)},
            "build_info": {SLOTS[i]: read(ROOT / bins[i].parent.parent / "BUILD-INFO.txt") for i in range(2)},
            "rounds": args.rounds,
            "filter": args.filter,
            "min_time": args.min_time,
        }
    )
    print(f"machine: {info['cpu_model']}, CPU {args.cpu}: {info['core_type']}, governor {info['governor']}")
    load = float(info["loadavg_start"].split()[0]) if info["loadavg_start"] != "unavailable" else 0.0
    if load > 1.0:
        print(f"note: load average is {load:.1f}: other work is running. Expect a wide noise floor and say so.")

    total = args.rounds * 2
    done = 0
    began = time.time()
    for rnd in range(first, first + args.rounds):
        order = (0, 1) if rnd % 2 else (1, 0)
        for slot in order:
            dest = out / f"r{rnd:02d}.{SLOTS[slot]}.{args.labels[slot]}.json"
            cmd = ["taskset", "-c", str(args.cpu), str(bins[slot]), f"--benchmark_out={dest}",
                   "--benchmark_out_format=json"]
            if args.filter:
                cmd.append(f"--benchmark_filter={args.filter}")
            if args.min_time:
                cmd.append(f"--benchmark_min_time={args.min_time}")
            t0 = time.time()
            done += 1
            print(f"[{done}/{total}] round {rnd} slot {SLOTS[slot]} ({args.labels[slot]}) ...", end="", flush=True)
            log = dest.with_suffix(".log")
            with open(log, "w") as fh:
                rc = subprocess.run(cmd, stdout=fh, stderr=subprocess.STDOUT, cwd=ROOT).returncode
            if rc != 0:
                sys.exit(f"\nbenchmark exited {rc}; see {log}")
            scrub(dest)
            took = time.time() - t0
            left = (time.time() - began) / done * (total - done)
            print(f" {took:.0f}s (about {left / 60:.1f} min left)", flush=True)
    info["loadavg_end"] = read("/proc/loadavg")
    info["finished_utc"] = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    (out / "machine.json").write_text(json.dumps(info, indent=2) + "\n")
    print(f"done: {args.out}\nnext: scripts/perf_bench.py compare {args.out}")


def load_runs(directory):
    """{slot: {row: [value per round]}} and the label of each slot."""
    directory = pathlib.Path(directory)
    data = {s: {} for s in SLOTS}
    labels = {}
    files = sorted(directory.glob("r*.json"))
    if not files:
        sys.exit(f"no runs in {directory}")
    for path in files:
        _, slot, label = path.name[: -len(".json")].split(".", 2)
        labels[slot] = label
        for row in json.loads(path.read_text())["benchmarks"]:
            if row.get("run_type", "iteration") != "iteration":
                continue
            data[slot].setdefault(row["name"], []).append((row["cpu_time"], row["time_unit"]))
    return data, labels, len(files) // 2


def summarize(directory):
    """Per row: medians, spread and the b-vs-a delta, all on CPU time."""
    data, labels, rounds = load_runs(directory)
    rows = {}
    for name in data["a"]:
        if name not in data["b"]:
            continue
        a = [v for v, _ in data["a"][name]]
        b = [v for v, _ in data["b"][name]]
        med_a, med_b = statistics.median(a), statistics.median(b)
        rows[name] = {
            "unit": data["a"][name][0][1],
            "a": med_a,
            "b": med_b,
            "n": min(len(a), len(b)),
            "spread_a": (max(a) - min(a)) / med_a * 100,
            "spread_b": (max(b) - min(b)) / med_b * 100,
            "delta": (med_b / med_a - 1) * 100,
        }
        # Half the range of repeated runs, or the A/A difference, whichever is larger.
        rows[name]["noise"] = max(abs(rows[name]["delta"]), rows[name]["spread_a"] / 2, rows[name]["spread_b"] / 2)
    return rows, labels, rounds


def cmd_compare(args):
    rows, labels, rounds = summarize(args.dir)
    aa = labels["a"] == labels["b"]
    noise = {}
    if args.noise:
        noise_rows, noise_labels, noise_rounds = summarize(args.noise)
        if noise_labels["a"] != noise_labels["b"]:
            sys.exit(f"{args.noise} is not an A/A run (its slots are {noise_labels['a']} and {noise_labels['b']})")
        noise = {name: r["noise"] for name, r in noise_rows.items()}
    width = max(len(n) for n in rows)
    kind = "A/A (same build twice)" if aa else "A/B"
    print(f"{kind}: a={labels['a']}  b={labels['b']}  rounds={rounds}  metric=cpu_time, median over rounds")
    print("delta = b vs a on time: negative is faster. spread = (max-min)/median over the rounds.\n")
    last = "noise floor %" if aa else ("verdict" if noise else "")
    print(f"{'row':<{width}}  {'a median':>14}  {'b median':>14}  {'spread a%':>9}  {'spread b%':>9}  {'delta %':>8}  {last}")
    worst = 0.0
    for name, r in rows.items():
        tail = ""
        if aa:
            tail = f"{r['noise']:.2f}"
            worst = max(worst, r["noise"])
        elif noise:
            floor = max(noise.get(name, float('inf')), r["spread_a"] / 2, r["spread_b"] / 2)
            if name not in noise:
                tail = "no A/A row"
            elif abs(r["delta"]) <= floor:
                tail = f"within noise ({floor:.2f}%)"
            else:
                tail = f"{'faster' if r['delta'] < 0 else 'slower'}, beyond noise ({floor:.2f}%)"
        print(f"{name:<{width}}  {r['a']:>11.4g} {r['unit']:<2}  {r['b']:>11.4g} {r['unit']:<2}  "
              f"{r['spread_a']:>9.2f}  {r['spread_b']:>9.2f}  {r['delta']:>+8.2f}  {tail}")
    print()
    if aa:
        print(f"noise floor per row = max(|A/A delta|, half the spread of either side). Worst row: {worst:.2f}%.")
        print("A later base-vs-candidate delta smaller than its row's noise floor is not a result.")
        if rounds < 3:
            print("fewer than 3 rounds: the spread is not meaningful yet.")
    elif not noise:
        print("no --noise AA_DIR given: these deltas cannot be judged without the A/A noise floor.")
    else:
        if min(rounds, noise_rounds) < 3:
            print("fewer than 3 rounds on one side: the noise floor is underestimated and these verdicts are not reliable.")
        print("These verdicts compare each delta with its noise floor only. Whether the change is an improvement")
        print('is decided by step 7 of "The optimization loop" in AGENTS.md, applied to this table.')


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="command", required=True)
    run = sub.add_parser("run", help="interleaved timed runs of two builds")
    run.add_argument("labels", nargs="+", help="two build labels; the same label twice is an A/A run")
    run.add_argument("--cpu", type=int, required=True, help="the CPU to pin every run to")
    run.add_argument("--rounds", type=int, default=5, help="processes per side (default 5)")
    run.add_argument("--filter", default="", help="google-benchmark row filter (regex); default all 35 rows")
    run.add_argument("--min-time", default="", help="passed to --benchmark_min_time; default: the benchmark's own")
    run.add_argument("--out", required=True, help="directory for the JSON results, logs and machine.json")
    run.add_argument("--append", action="store_true", help="add rounds to a directory that already has some")
    run.set_defaults(func=cmd_run)
    compare = sub.add_parser("compare", help="medians, spread and delta of a run directory")
    compare.add_argument("dir")
    compare.add_argument("--noise", help="an A/A run directory, to judge the deltas against")
    compare.set_defaults(func=cmd_compare)
    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
