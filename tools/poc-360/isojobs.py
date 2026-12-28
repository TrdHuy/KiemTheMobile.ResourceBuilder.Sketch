import json
from variants import *

fr = [(a, p) for a, n in (("FreeNormalStand", 10), ("DartThrow", 8)) for p in range(n)]
L = set()
for k in ("B-mesh-1", "A-rigid-1", "B-mesh-2"):
    for r in PART:
        for d in range(8):
            for i in pick(V[k], r, d)[0]:
                L.add((r, fr[i][0], d, fr[i][1]))
json.dump(
    dict(x={a: str(p) for a, p in SRC.items()}, threads=4, list=[list(x) for x in sorted(L)]),
    open(str(ROOT) + "/out/iso.json", "w"),
)
print(len(L))
