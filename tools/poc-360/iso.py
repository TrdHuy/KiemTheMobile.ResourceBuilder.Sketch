"""Blender prepared.blend -- <jobs.json> <neck.json> <scripts> <out>: render từng part một mình, không nhận bóng từ part khác."""

import bpy, sys, json, math, numpy as np
from pathlib import Path
from mathutils import Matrix

jobs, neck, scr, out = sys.argv[sys.argv.index("--") + 1 :]
sys.path.insert(0, scr)
jobs = json.load(open(jobs))
out = Path(out)
s = bpy.context.scene
meta = json.loads(s["character_manifest"])
rig = s.objects[meta["rig"]]
root = s.objects[meta["root"]]
root.rotation_mode = "XYZ"
parts = [o for o in s.objects if o.type == "MESH" and o.get("kt_layer")]
import legacy_neck as N

cfg = json.load(open(neck))
head = next(o for o in parts if o["kt_layer"] == "HEAD")
strip = head.copy()
strip.data = head.data.copy()
s.collection.objects.link(strip)
N.extend(strip, cfg["plane"], cfg["neck"])
N.form(strip, next(o for o in parts if o["kt_layer"] == "BODY"), cfg["plane"], cfg["neck"])
strip["kt_layer"] = "BODY"
parts.append(strip)
for o in s.objects:
    if o.get("kt_reference"):
        o.hide_render = True
rig.animation_data_clear()
for b in rig.pose.bones:
    for c in list(b.constraints):
        b.constraints.remove(c)
Ms = {a: np.load(p, allow_pickle=True) for a, p in jobs["x"].items()}
order = []
st = [b for b in rig.pose.bones if not b.parent]
while st:
    b = st.pop()
    order.append(b)
    st += list(b.children)
s.render.use_persistent_data = jobs.get("persistent", True)
s.render.threads_mode = "FIXED"
s.render.threads = int(jobs.get("threads", 4))
jobs["list"].sort(key=lambda j: (j[1], j[3], j[0], j[2]))
for role, a, d, p in jobs["list"]:
    f = out / f"{a}_{role}_{d}_{p}.png"
    if f.exists():
        continue
    z = Ms[a]
    M = dict(zip(list(z["names"]), z["M"][p]))
    for b in order:
        L = M[b.name] if not b.parent else np.linalg.inv(M[b.parent.name]) @ M[b.name]
        R = (
            np.array(b.bone.matrix_local)
            if not b.parent
            else np.linalg.inv(np.array(b.parent.bone.matrix_local)) @ np.array(b.bone.matrix_local)
        )
        b.matrix_basis = Matrix((np.linalg.inv(R) @ L).tolist())
    keep = {"HEAD": ("HEAD", "HAIR")}.get(role, (role,))
    for o in parts:
        o.hide_render = o["kt_layer"] not in keep
        o.visible_camera = True
    root.rotation_euler.z = -math.pi * d / 4
    bpy.context.view_layer.update()
    s.render.filepath = str(f)
    bpy.ops.render.render(write_still=True)
