"""Stream stones, brush and meadow grass from v001/03_ford, 06_forest and 07_materials."""
from pathlib import Path
exec((Path(__file__).parent/'vegetation_base.py').read_text(encoding="utf-8"))
bpy.context.preferences.filepaths.save_version=0

def stones():
    for x,y,r,tint in [(0,0,.79,"827e71"),(.65,.37,.45,"55504b"),(-.83,.18,.27,"a69376"),(.15,-.7,.18,"a79d88")]:
        rings=[]
        for z,scale in [(-.42,.84),(.23,1),(.72,.63)]:
            rings.append([mesh.verts.new(Vector((x,y,r*(z+rng.uniform(-.09,.09))))+
                          radial(tau*k/7)*r*scale*rng.uniform(.85,1.14)) for k in range(7)])
        for k in range(7):
            for a,b in zip(rings,rings[1:]):
                face([a[k-1],a[k],b[k],b[k-1]],tint,.74 if a is rings[0] else 1)
        face(rings[-1],tint,1.2)
        face(rings[0][::-1],tint,.55)

def brush():
    for k in range(12):
        cluster=radial(k*2.39)*(.09*k)
        cluster.z=.6-k*.035
        tuft(cluster,.54,.56,rng.choice(["a9812c","907134","797330","b19435","ad5420"]))

def rushes():
    for k in range(36):
        delta=radial(k*2.39)
        center=delta*rng.uniform(.05,1.04)+Vector((0,0,-.08))
        norm=radial(k*2.39+1.57)*.058
        tip=center+delta*rng.uniform(.03,.31)+Vector((0,0,rng.uniform(.28,.69)))
        verts=[mesh.verts.new(p) for p in (center+norm,center-norm,tip)]
        face(verts,rng.choice(["9d923e","ae7f34","d7b85b","8a832e"]))
        face([mesh.verts.new(v.co) for v in verts[::-1]],"928435")

objects=[]
for build in (stones,brush,rushes):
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
    assert 0.4<=obj.dimensions.z<=1.7
    print(obj.name,tuple(obj.dimensions),sum(len(f.vertices)-2 for f in data.polygons))
    objects.append(obj)
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(OUT/(obj.name+".glb")),export_format="GLB",
                              use_selection=True,export_yup=True,export_vertex_color="MATERIAL",export_all_vertex_colors=False)
    obj.select_set(False)
objects[0].location.x=-3
objects[2].location.x=3
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"banks.blend"))
