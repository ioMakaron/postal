"""Blender birch leaf. See v001/05_village and 06_forest, upper left branches."""
from pathlib import Path
exec((Path(__file__).parent/'vegetation_base.py').read_text(encoding="utf-8"))
mesh=bmesh.new()
layer=mesh.loops.layers.float_color.new("Tint")
# Raised central vein, curled tip and short petiole, 15 cm including stem.
outline=[(0,-.045,.0),(.033,-.038,-.007),(.046,-.019,-.009),
         (.038,.009,-.005),(.017,.036,.001),(0,.065,.016),
         (-.022,.032,.008),(-.041,.008,.001),(-.045,-.022,-.007),
         (-.027,-.04,-.006)]
rim=[mesh.verts.new(p) for p in outline]
mid=mesh.verts.new((0,-.009,.008))
for k in range(len(rim)):
    face([mid,rim[k-1],rim[k]],"ffca43" if k<=5 else "e5b533")
face([mesh.verts.new(p) for p in [(-.002,-.044,.0),(.003,-.085,.004),(.002,-.044,0)]],"b98c22")
data=bpy.data.meshes.new("BirchLeaf")
mesh.to_mesh(data)
mesh.free()
data.materials.append(mat)
data.color_attributes.active_color_index=0
data.update()
assert not data.validate()
obj=bpy.data.objects.new("BirchLeaf",data)
scene.collection.objects.link(obj)
obj.select_set(True)
bpy.context.view_layer.objects.active=obj
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"leaves.blend"))
file=str(OUT/"leaf.glb")
bpy.ops.export_scene.gltf(filepath=file,export_format="GLB",use_selection=True,
                          export_yup=True,export_vertex_color="MATERIAL",export_all_vertex_colors=False)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=file)
items=[o for o in bpy.context.scene.objects if o.type=="MESH"]
assert len(items)==1
leaf=items[0]
assert len(leaf.data.color_attributes)==len(leaf.data.materials)==1
assert len(leaf.data.polygons)==11
assert abs(leaf.dimensions.y-.15)<.001
assert min(p.area for p in leaf.data.polygons)>1.e-7
print("CHECK",leaf.name,tuple(leaf.dimensions),len(leaf.data.polygons))
