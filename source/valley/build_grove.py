"""Distant mixed tree line. Reference v003/map.png and v001/06_forest.png."""
from pathlib import Path
exec((Path(__file__).parent/'vegetation_base.py').read_text(encoding="utf-8"))

def grove():
    for k in range(9):
        center=radial(2.4*k)*(.93*k)
        n=5
        r=rng.uniform(1.9,3.55)
        base=2.8 if k in (3,7) else .3
        ring=[mesh.verts.new(center+radial(tau*j/n)*r+Vector((0,0,base))) for j in range(n)]
        tip=mesh.verts.new(center+Vector((0,0,rng.uniform(7.5,12))))
        foot=mesh.verts.new(center-Vector((0,0,3)))
        tint="c68a2b" if k in (3,7) else rng.choice(["36462e","3c4935","27372e"])
        for j in range(n):
            face([tip,ring[j-1],ring[j]],tint)
            face([foot,ring[j],ring[j-1]],tint,.65)
objects=[]
for build in (grove,):
    mesh=bmesh.new()
    layer=mesh.loops.layers.float_color.new("Tint")
    build()
    data=bpy.data.meshes.new(build.__name__)
    mesh.to_mesh(data)
    mesh.free()
    data.materials.append(mat)
    data.color_attributes.active_color_index=0
    data.update()
    assert not data.validate()
    obj=bpy.data.objects.new(build.__name__,data)
    scene.collection.objects.link(obj)
    bpy.context.view_layer.update()
    assert 10<=obj.dimensions.z<=16
    print(obj.name,tuple(obj.dimensions),sum(len(f.vertices)-2 for f in data.polygons))
    objects.append(obj)
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(OUT/(obj.name+".glb")),export_format="GLB",
                              use_selection=True,export_yup=True,export_vertex_color="MATERIAL",export_all_vertex_colors=False)
    obj.select_set(False)
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"grove.blend"))
