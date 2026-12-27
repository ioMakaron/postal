"""Read original Blender files in a background session. Regenerate the source baseline only."""
import json
import runpy
import sys
from pathlib import Path

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SOURCES = {
    "fox": "source/motion/fox_refined.blend",
    "cat": "source/motion/cat_refined.blend",
    "sidecar": "source/bike/final.blend",
    **{key: f"source/chapter00/villagers/{key}/stage9.blend"
       for key in ("borya", "semyonych", "zina")},
}


def bounds(points):
    axes = list(zip(*points))
    return [round(max(axes[i])-min(axes[i]), 5) for i in (0, 2, 1)]


def vertices(scene):
    dg = bpy.context.evaluated_depsgraph_get()
    for obj in scene.objects:
        if obj.type == "MESH" and not obj.hide_render:
            ev = obj.evaluated_get(dg)
            for v in ev.data.vertices:
                yield ev.matrix_world @ v.co


def check_walk(rig):
    # In-memory sole markers: ankle heads are above the ground in rest pose.
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    bones = rig.data.edit_bones
    for suffix in ("1", "-1"):
        boot = bones["Boot"+suffix]
        marker = bones.new("Sole"+suffix)
        marker.use_deform = False
        marker.parent = boot
        pos = rig.matrix_world @ boot.head
        pos.z = 0
        marker.head = rig.matrix_world.inverted() @ pos
        marker.tail = marker.head + Vector((0, 0, .02))
    bpy.ops.object.mode_set(mode="OBJECT")
    rig.animation_data.action = bpy.data.actions["Walk"]
    rig.animation_data.action_slot = rig.animation_data.action.slots[0]
    old = sys.argv
    try:
        sys.argv = ["blender", "--", "--rig", rig.name, "--frames", "1", "33",
                    "--loop", "--velocity", "0", "-2", "0",
                    "--contact", "Sole1", "4", "13", "--contact", "Sole-1", "20", "29"]
        return runpy.run_path(str(ROOT/".agents/skills/postal-animation/scripts/check_motion.py"))["out"]
    finally:
        sys.argv = old


def measure(key, path):
    bpy.ops.wm.open_mainfile(filepath=str(ROOT/path), load_ui=False, use_scripts=False)
    scene = bpy.context.scene
    scale = scene.unit_settings.scale_length
    if abs(scale - 1) > .0001:
        raise ValueError(f"{key} scale_length={scale}")
    rigs = [o for o in scene.objects if o.type == "ARMATURE"]
    for rig in rigs:
        rig.data.pose_position = "REST"
    bpy.context.view_layer.update()
    result = dict(source=path, size_m=bounds(vertices(scene)), unit_scale=scale,
                  fps=scene.render.fps / scene.render.fps_base,
                  bones=sum(len(r.data.bones) for r in rigs),
                  clips=sorted(a.name for a in bpy.data.actions))
    if key in ("fox", "cat"):
        rig, = rigs
        def point(name):
            return rig.matrix_world @ rig.data.bones[name].head_local
        body = bpy.data.objects["Courier"]
        boot = body.vertex_groups["Boot1"].index
        feet = [body.matrix_world @ v.co for v in body.data.vertices
                if any(g.group == boot and g.weight > .5 for g in v.groups)]
        result.update(
            boot_m=bounds(feet),
            shoulder_span_m=round((point("Arm1") - point("Arm-1")).length, 4),
            arm_to_wrist_m=round(sum((point(a)-point(b)).length for a,b in
                                    [("Arm1","Forearm1"),("Forearm1","Hand1")]), 4),
            knee_m=round(point("Shin1").z, 4), pelvis_m=round(point("Body").z, 4),
            eye_m=round((893-350)/383, 4))
        rig.data.pose_position = "POSE"
        for clip in ("Idle", "Ride", "Sidecar"):
            rig.animation_data.action = bpy.data.actions[clip]
            rig.animation_data.action_slot = bpy.data.actions[clip].slots[0]
            scene.frame_set(1)
            result[clip+"_m"] = bounds(vertices(scene))
        result["walk"] = check_walk(rig)
    return result


data = {key: measure(key, path) for key,path in SOURCES.items()}
(HERE/"source_metrics.json").write_text(json.dumps(data, indent=2)+"\n", encoding="utf8")
