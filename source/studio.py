import bpy as b,sys
from pathlib import Path
from mathutils import Vector
name=sys.argv[-1]
for ob in b.context.scene.objects:
    if ob.type=='ARMATURE':
        ob.show_in_front=False
        ob.hide_set(True)
    ob.select_set(False)
for screen in b.data.screens:
    for a in screen.areas:
        if a.type=='VIEW_3D':
            view=a.spaces.active
            view.overlay.show_overlays=False
            view.shading.type='SOLID'
            view.shading.color_type='MATERIAL'
            view.shading.light='STUDIO'
            view.shading.show_cavity=True
            view.shading.cavity_type='WORLD'
            view.region_3d.view_perspective='ORTHO'
            view.region_3d.view_location=(0,0,.99 if name!='Sidecar' else .72)
            view.region_3d.view_distance=3.65 if name!='Sidecar' else 4.6
            view.region_3d.view_rotation=Vector((.42,1,-.12)).to_track_quat('-Z','Y')
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=str(Path(__file__).resolve().parent/(name+'.blend')))