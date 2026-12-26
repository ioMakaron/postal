"""Split existing handlebar and mirrors without changing the motorcycle physics."""
import bpy as b,bmesh
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parent
b.ops.wm.open_mainfile(filepath=str(root.parent/'bike'/'final.blend'))
frame=b.data.objects['Frame']
m=bmesh.new()
m.from_mesh(frame.data)
chosen=set()
for v in m.verts:
    if v.co.z>1.25:chosen.add(v)
todo=list(chosen)
while todo:
    v=todo.pop()
    for e in v.link_edges:
        w=e.other_vert(v)
        if w not in chosen:chosen.add(w);todo.append(w)
pivot=Vector((.39,-.68,1.22))
assert 60<len(chosen)<180
mesh=frame.data.copy();mesh.name='Handlebars'
bar=b.data.objects.new('Handlebars',mesh)
frame.users_collection[0].objects.link(bar)
bar.location=pivot
indices={v.index for v in chosen}
bmesh.ops.delete(m,geom=list(chosen),context='VERTS')
m.to_mesh(frame.data)
m.clear();m.from_mesh(mesh)
bmesh.ops.delete(m,geom=[v for v in m.verts if v.index not in indices],context='VERTS')
for v in m.verts:v.co-=pivot
m.to_mesh(mesh);m.free()
b.ops.export_scene.gltf(filepath=str(root.parent.parent/'steering.glb'),export_format='GLB',export_animations=False)