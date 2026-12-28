"""Liệt kê ảnh tách riêng bị đen toàn bộ, ghi danh sách render lại, đổi tên ảnh hỏng."""

import json
from geo import *

bad = []
I = ROOT / "iso"
for f in sorted(I.glob("*.png")):
    a = np.asarray(Image.open(f).convert("RGBA"))
    m = a[..., 3] > 127
    if m.any() and np.percentile(a[..., :3].max(-1)[m], 98) < 14:
        n = f.stem.rsplit("_", 3)
        bad.append([n[1], n[0], int(n[2]), int(n[3])])
        f.rename(f.with_suffix(".den"))
j = json.load(open(str(ROOT) + "/out/iso.json"))
json.dump(dict(j, persistent=False, list=bad), open(str(ROOT) + "/out/isobad.json", "w"))
print("ảnh đen", len(bad), "/", len(list(I.glob("*.png"))) + len(bad), bad[:6])
