import ctypes as C
import math
import random
import struct
from pathlib import Path

class Digest(C.Structure):
    _fields_ = [
        ("compression", C.c_double), ("min", C.c_double), ("max", C.c_double),
        ("cap", C.c_int), ("merged_nodes", C.c_int), ("unmerged_nodes", C.c_int),
        ("total_compressions", C.c_longlong), ("merged_weight", C.c_longlong),
        ("unmerged_weight", C.c_longlong), ("nodes_mean", C.POINTER(C.c_double)),
        ("nodes_weight", C.POINTER(C.c_longlong)),
    ]

functions = []
for label in ("base", "cand"):
    lib = C.CDLL(str(Path(f"build/perf-{label}/src/libtdigest.so").resolve()))
    func = lib.td_quantile
    func.argtypes = [C.POINTER(Digest), C.c_double]
    func.restype = C.c_double
    functions.append(func)

rng = random.Random(1)
weights = [[1], [1, 1, 1, 1], [2, 1, 5, 1, 2], [1, 1 << 53, 1, 1],
           [1 << 53, 1, 1 << 53], [1, (1 << 52) - 4, 1, 10],
           [1, (1 << 52) + 4, 1, 10], [1, 1, (1 << 63) - 3]]
weights.extend([[rng.randint(1, 20) for _ in range(rng.randint(2, 100))]
                for _ in range(100)])
count = 0
for w in weights:
    n = len(w)
    total = sum(w)
    v = (C.c_double * n)(*range(n))
    ws = (C.c_longlong * n)(*w)
    h = Digest(100, -1, n, n, n, 0, 1, total, 0, v, ws)
    qs = {float("nan"), -1, 0, 1, 2, 0.5, 1/total, ((1 << 52) - 1)/total,
          (1 << 52)/total, ((1 << 52) + 1)/total}
    prefix = 0
    for item in w:
        for doubled in (2*prefix, 2*prefix + item, 2*prefix + item - 1, 2*prefix + item + 1):
            q = doubled/(2*total)
            qs.update((q, math.nextafter(q, 0), math.nextafter(q, math.inf)))
        prefix += item
    for q in qs:
        a, b = (f(C.byref(h), q) for f in functions)
        assert (math.isnan(a) and math.isnan(b)) or struct.pack("d", a) == struct.pack("d", b), (w, q, a, b)
        count += 1
print(f"{count} baseline/candidate scalar comparisons passed across {len(weights)} synthetic digests")
