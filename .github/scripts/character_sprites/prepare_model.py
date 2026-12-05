"""Gắn rig chuẩn #111 theo mốc model và tạo scene đầu vào cho renderer."""
import argparse
import hashlib
import json
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def coordinates(mesh):
    array = np.empty(len(mesh.data.vertices) * 3, np.float32)
    mesh.data.vertices.foreach_get("co", array)
    return array.reshape(-1, 3)


def smooth(values):
    t = np.clip(values, 0, 1)
    return t*t*(3-2*t)


def weights_for(rule, x, z):
    ones = np.ones_like(x)
    if rule == "head":
        return {"Head": ones}
    if rule == "belt":
        return {"Body": ones}
    if rule.startswith("foot."):
        return {"Foot." + rule.split(".")[1]: ones}
    if rule == "trousers":
        leg, knee, ankle = smooth((.04-z)/.16), smooth((-.38-z)/.15), smooth((-.79-z)/.10)
        left = smooth((x+.06)/.12)
        weights = {"Body": 1-leg}
        for side, fraction in [("L", left), ("R", 1-left)]:
            weights["UpperLeg."+side] = leg*fraction*(1-knee)
            weights["LowerLeg."+side] = leg*fraction*knee*(1-ankle)
            weights["Foot."+side] = leg*fraction*knee*ankle
        return weights
    if rule not in {"arm.L","arm.R","palm.L","palm.R","chest"}:
        raise ValueError("Quy tắc skin chưa hỗ trợ: " + rule)
    trunk = smooth((z-.13)/.20)
    weights = {"Torso":trunk.copy(), "Body":1-trunk}
    for side in ("L","R"):
        sx = x if side=="L" else -x
        shoulder = smooth((sx-.115)/.105)
        if rule=="chest":
            shoulder *= smooth((z-.13)/.13)
        elif not rule.endswith("."+side):
            shoulder = np.zeros_like(x)
        elif rule.startswith("palm."):
            shoulder = ones
        elbow, wrist = smooth((.29-z)/.10), smooth((.11-z)/.07)
        weights["Torso"] *= 1-shoulder
        weights["Body"] *= 1-shoulder
        weights["UpperArm."+side] = shoulder*(1-elbow)
        weights["LowerArm."+side] = shoulder*elbow*(1-wrist)
        weights["Palm."+side] = shoulder*elbow*wrist
    if rule=="chest":
        neck = smooth((z-.45)/.08)
        weights = {k:v*(1-neck) for k,v in weights.items()}
        weights["Head"] = neck
    return weights


def bind(mesh, rig, weights):
    names = list(weights)
    values = np.column_stack(list(weights.values()))
    values[values < .001] = 0
    np.put_along_axis(values,np.argsort(values,axis=1)[:,:-4],0,axis=1)
    values /= values.sum(axis=1,keepdims=True)
    if not np.isfinite(values).all():
        raise ValueError("Vertex thiếu weights: "+mesh.name)
    units = np.rint(values*100000).astype(np.int32)
    units[np.arange(len(units)),values.argmax(axis=1)] += 100000-units.sum(axis=1)
    for j,name in enumerate(names):
        indices = np.flatnonzero(units[:,j])
        if not len(indices):
            continue
        group = mesh.vertex_groups.new(name=name)
        sorted_ids = indices[np.argsort(units[indices,j],kind="stable")]
        for batch in np.split(sorted_ids,np.flatnonzero(np.diff(units[sorted_ids,j]))+1):
            group.add(batch.tolist(),float(units[batch[0],j])/100000,"REPLACE")
    modifier = mesh.modifiers.new("Skin 24","ARMATURE")
    modifier.object = rig
    modifier.use_deform_preserve_volume = True
    mesh.parent = rig


def main():
    p = argparse.ArgumentParser()
    for key in ("glb","config","reference","out"):
        p.add_argument("--"+key,type=Path,required=True)
    args = p.parse_args(sys.argv[sys.argv.index("--")+1:])
    config = json.loads(args.config.read_text())
    profile = config["bind"]
    if profile["profile"]!="humanoid-armor-v1" or digest(args.glb)!=config["source_sha256"]:
        raise ValueError("GLB hoặc profile không khớp mapping")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(args.glb.resolve()))
    meshes = [o for o in bpy.context.scene.objects if o.type=="MESH"]
    expected = set(config["objects"])
    if {o.name for o in meshes} != expected or set(profile["skin_rules"])!=expected:
        raise ValueError("Các part của GLB khác cấu hình render")
    for mesh in meshes:
        transform = mesh.matrix_world.copy()
        mesh.parent = None
        mesh.data.transform(transform)
        mesh.matrix_world = Matrix.Identity(4)
    cloud = np.concatenate([coordinates(o) for o in meshes])
    floor = cloud[:,2].min()
    scale = profile["height"]/np.ptp(cloud[:,2])
    for mesh in meshes:
        mesh.data.transform(Matrix.Scale(scale,4)@Matrix.Translation((0,0,-floor)))
    with bpy.data.libraries.load(str(args.reference.resolve())) as (_,lib):
        lib.objects = [profile["reference"]]
    rig = lib.objects[0]
    bpy.context.scene.collection.objects.link(rig)
    rig.name = config["rig"]
    rig.animation_data_clear()
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bones = rig.data.edit_bones
    rest = {b.name:(b.head.copy(),b.tail.copy(),b.roll) for b in bones}
    for bone in bones:
        bone.use_connect = False
    for name,(head,tail,roll) in rest.items():
        stem,_,side = name.partition(".")
        x,y,z = profile["pivots"][stem]
        point = Vector(((-x if side=="R" else x)*scale,y*scale,(z-floor)*scale))
        bone = bones[name]
        bone.head, bone.tail, bone.roll = point, point+(tail-head), roll
    bpy.ops.object.mode_set(mode="OBJECT")
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)
    for mesh in meshes:
        coords = coordinates(mesh)/scale
        coords[:,2] += floor
        bind(mesh,rig,weights_for(profile["skin_rules"][mesh.name],coords[:,0],coords[:,2]))
    bpy.context.view_layer.update()
    bpy.ops.file.pack_all()
    blend = args.out/"rig.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend.resolve()),compress=True)
    config["source_sha256"] = digest(blend)
    (args.out/"prepared.model.json").write_text(json.dumps(config,indent=2))

if __name__=="__main__":
    main()
