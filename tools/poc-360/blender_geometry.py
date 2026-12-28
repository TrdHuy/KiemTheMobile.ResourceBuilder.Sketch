"""Blender: -- <ra.npz> <neck.json hoặc ->: xuất lưới (đã bo cổ, giảm mặt), xương từng pose, camera tám hướng."""

import bpy, sys, json, math, numpy as np
from bpy_extras.object_utils import world_to_camera_view as w2c
from mathutils import Vector

out, neck, scr = sys.argv[-3:]
sys.path.insert(0, scr)
s = bpy.context.scene
meta = json.loads(s["character_manifest"])
rig = s.objects[meta["rig"]]
root = s.objects[meta["root"]]
ROLES = ["BODY", "LEFTHAND", "RIGHTHAND", "HEAD", "HAIR", "WEPLEFT", "WEPRIGHT"]
names = [b.name for b in rig.pose.bones]
ix = {n: i for i, n in enumerate(names)}
parts = [o for o in s.objects if o.type == "MESH" and o.get("kt_layer")]
head = next(o for o in parts if o["kt_layer"] == "HEAD")
strip = None
if neck != "-":
    import legacy_neck as N

    cfg = json.load(open(neck))
    strip = head.copy()
    strip.data = head.data.copy()
    s.collection.objects.link(strip)
    N.extend(strip, cfg["plane"], cfg["neck"])
    body = next(o for o in parts if o["kt_layer"] == "BODY")
    if "fit" in cfg["neck"]:
        N.form(strip, body, cfg["plane"], cfg["neck"])
    parts.append(strip)
V, Wg, J, R, T, K = [], [], [], [], [], []
nv = 0
inv = rig.matrix_world.inverted()
for o in parts:
    role = ROLES.index("BODY" if o is strip else o["kt_layer"])
    if o is not strip:
        for m in o.modifiers:
            m.show_viewport = False
        d = o.modifiers.new("giam", "DECIMATE")
        d.ratio = {0: 0.10, 3: 0.06, 4: 0.05}.get(role, 0.2)
        d.use_collapse_triangulate = True
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    else:
        me = o.data
    n = len(me.vertices)
    co = np.empty(n * 3, np.float32)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    g2 = [ix.get(g.name, -1) for g in o.vertex_groups]
    w = np.zeros((n, 4), np.float32)
    j = np.zeros((n, 4), np.int32)
    for v in me.vertices:
        for k, (a, b) in enumerate(
            sorted(((g.weight, g2[g.group]) for g in v.groups if g2[g.group] >= 0), reverse=True)[:4]
        ):
            w[v.index, k] = a
            j[v.index, k] = b
    w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
    m = np.array(inv @ o.matrix_world)
    co = co @ m[:3, :3].T + m[:3, 3]
    me.calc_loop_triangles()
    t = np.empty(len(me.loop_triangles) * 3, np.int32)
    me.loop_triangles.foreach_get("vertices", t)
    t = t.reshape(-1, 3)
    sk = np.zeros(len(t), np.uint8)
    if role == 0:
        if o is strip:
            sk[:] = 1
        else:
            l = np.empty(len(t) * 3, np.int32)
            me.loop_triangles.foreach_get("loops", l)
            uv = np.empty(len(me.loops) * 2, np.float32)
            me.uv_layers.active.data.foreach_get("uv", uv)
            uv = uv.reshape(-1, 2)[l].reshape(-1, 3, 2).mean(1)
            im = next(
                (
                    x.image
                    for x in o.material_slots[0].material.node_tree.nodes
                    if x.type == "TEX_IMAGE"
                    and x.image
                    and x.outputs[0].links
                    and any(q.to_socket.name == "Base Color" for q in x.outputs[0].links)
                ),
                None,
            ) or next(
                x.image
                for x in o.material_slots[0].material.node_tree.nodes
                if x.type == "TEX_IMAGE" and x.image
            )
            a = np.empty(im.size[0] * im.size[1] * 4, np.float32)
            im.pixels.foreach_get(a)
            a = a.reshape(im.size[1], im.size[0], 4)
            c = (
                a[
                    (uv[:, 1] % 1 * (im.size[1] - 1)).astype(int),
                    (uv[:, 0] % 1 * (im.size[0] - 1)).astype(int),
                    :3,
                ]
                * 255
            )
            r, g, b = c.T
            sk = (
                (r > 110)
                & (r - b > 40)
                & (r > g + 12)
                & (g > b)
                & (co[t].mean(1)[:, 2] + rig.location.z > 1.2)
            ).astype(np.uint8)
            print("texture", im.name, "mặt da", sk.sum())
    V.append(co)
    Wg.append(w)
    J.append(j)
    T.append(t + nv)
    R.append(np.full(len(t), role, np.uint8))
    K.append(sk)
    nv += n
H = s.render.resolution_y * s.render.resolution_percentage // 100
WD = s.render.resolution_x * s.render.resolution_percentage // 100
f = [1]
for ms in meta["duration_ms"]:
    f.append(f[-1] + ms // 10)
root.rotation_mode = "XYZ"
root.rotation_euler.z = 0
M = []
for p in range(len(meta["duration_ms"])):
    s.frame_set(f[p])
    M.append([np.array(b.matrix) for b in rig.pose.bones])
A = []
for d in range(8):
    root.rotation_euler.z = -math.pi * d / 4
    bpy.context.view_layer.update()
    G = np.array(rig.matrix_world)
    q = [
        w2c(s, s.camera, Vector((G @ np.array([*v, 1]))[:3]))
        for v in [(0, 0, 0), (1, 0, 0), (0, 1, 0), (0, 0, 1)]
    ]
    r = np.array([[c.x * 320, (1 - c.y) * H, c.z] for c in q])
    r[1:] -= r[0]
    A.append(r)
np.savez(
    out,
    V=np.concatenate(V),
    W=np.concatenate(Wg),
    J=np.concatenate(J),
    T=np.concatenate(T),
    R=np.concatenate(R),
    K=np.concatenate(K),
    rest=np.array([np.array(b.bone.matrix_local) for b in rig.pose.bones]),
    M=np.array(M),
    A=np.array(A),
    names=names,
    parent=[ix[b.parent.name] if b.parent else -1 for b in rig.pose.bones],
    loc=np.array(rig.location),
    H=H,
    loop=meta["loop"],
    ms=meta["duration_ms"],
)
print(
    "XUẤT đỉnh",
    nv,
    "mặt",
    sum(map(len, T)),
    "rộng",
    WD,
    "cao",
    H,
    "pose",
    len(M),
    "loc",
    np.array(rig.location).round(4),
)
