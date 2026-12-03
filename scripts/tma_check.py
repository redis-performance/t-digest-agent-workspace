#!/usr/bin/env python3
"""Check that a TMA run is usable before it is trusted, compared or pushed.

  uvx --from topdown-profiler==0.3.3 topdown export --run-id <id> --db experiments/<EXP>/tma.db -o run.json
  scripts/tma_check.py run.json

Every interval of the run must carry all four level-1 shares (Frontend_Bound, Bad_Speculation,
Backend_Bound, Retiring) and they must sum to about 100. When something else on the machine is
using the counters (another `perf stat --topdown -a`, for example), perf drops columns and the
collector can file a value under the wrong category; `topdown query` shows only the averages of
the run and hides this. Exit status 0 means every interval passed. Standard library only.
"""
import json
import sys

L1 = ("Frontend_Bound", "Bad_Speculation", "Backend_Bound", "Retiring")
TOLERANCE = 3.0


def main():
    if len(sys.argv) == 2 and sys.argv[1] in ("-h", "--help"):
        print(__doc__)
        return
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    with (sys.stdin if sys.argv[1] == "-" else open(sys.argv[1])) as fh:
        samples = json.load(fh).get("samples", [])
    intervals = {}
    for sample in samples:
        if sample.get("metric_name") in L1:
            intervals.setdefault(sample["timestamp"], {})[sample["metric_name"]] = float(sample["value"])
    if not intervals:
        sys.exit("FAIL: no level-1 shares in this document")
    bad = 0
    for stamp in sorted(intervals):
        shares = intervals[stamp]
        missing = [name for name in L1 if name not in shares]
        total = sum(shares.values())
        if missing:
            bad += 1
            print(f"FAIL {stamp}: missing {', '.join(missing)}")
        elif abs(total - 100.0) > TOLERANCE:
            bad += 1
            print(f"FAIL {stamp}: the four shares sum to {total:.1f}")
    for name in L1:
        values = [shares[name] for shares in intervals.values() if name in shares]
        if values:
            print(f"{name:<16} mean {sum(values) / len(values):5.1f}  min {min(values):5.1f}  max {max(values):5.1f}")
    print(f"{len(intervals)} intervals, {bad} bad")
    if bad:
        sys.exit("FAIL: do not use or push this run; collect again when nothing else is using the counters")
    print("OK")


if __name__ == "__main__":
    main()
