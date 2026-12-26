"""Run in Steam Blender: blender -b --factory-startup --python-exit-code 1 -P unify.py -- fox"""
import bpy as b, bmesh, sys, json, math
from pathlib import Path
from mathutils import Vector
from collections import Counter

D=Path(__file__).resolve().parent
who=sys.argv[-1]
assert who in ['fox','cat']
b.ops.wm.open_mainfile(filepath=str(D/(who+'_full.blend')))
b.context.preferences.filepaths.save_version=0
sc=b.context.scene
rig=b.data.objects['CourierRig']
rig.data.pose_position='REST'
b.context.view_layer.update()
source=[o for o in sc.objects if o.type=='MESH']
palette=list(dict.fromkeys(m for o in source for m in o.data.materials))
def islands(mesh):
    near=[[] for _ in mesh.vertices]
    for edge in mesh.edges:
        i,j=edge.vertices
        near[i].append(j);near[j].append(i)
    left=set(range(len(near)))
    while left:
        todo=[left.pop()]
        ids=[]
        while todo:
            i=todo.pop()
            ids.append(i)
            for j in near[i]:
                if j in left:
                    left.remove(j);todo.append(j)
        yield ids
def stats(objs):
    return dict(objects=len(objs), materials=len(set(m for o in objs for m in o.data.materials)),shells=sum(len(list(islands(o.data))) for o in objs), triangles=sum(len(p.vertices)-2 for o in objs for p in o.data.polygons))
result={'before':stats(source)}
print('BEFORE',result)
def clean(mesh):
    bm=bmesh.new();bm.from_mesh(mesh)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(mesh);bm.free()
def part(o,ids,index):
    head=o.name=='Mesh_Head'
    vs=[o.matrix_world @ o.data.vertices[j].co for j in ids]
    xyz=sum(vs,Vector())/len(vs)
    row=893-383*xyz.z
    if head and (len(ids) in (150,52) or (len(ids) in (12,36) and 403<row<430)):
        print('DROP',len(ids),row)
        return
    lookup={k:i for i,k in enumerate(ids)}
    fs=[p for p in o.data.polygons if p.vertices[0] in lookup]
    name=o.name+'_'+str(index)
    m=b.data.meshes.new(name)
    m.from_pydata(vs,[],[[lookup[i] for i in p.vertices] for p in fs])
    for mat in palette:m.materials.append(mat)
    for a,z in zip(m.polygons,fs):a.material_index=palette.index(o.data.materials[z.material_index])
    obj=b.data.objects.new(name,m)
    sc.collection.objects.link(obj)
    groups={k.name:obj.vertex_groups.new(name=k.name) for k in rig.data.bones}
    for j,i in lookup.items():
        for g in o.data.vertices[j].groups:
            if g.weight>1e-6:groups[o.vertex_groups[g.group].name].add([i],g.weight,'REPLACE')
    clean(m)
    return obj
def union(a,z):
    mod=a.modifiers.new("Weld",'BOOLEAN')
    mod.operation='UNION';mod.solver='MANIFOLD'
    mod.object=z
    mod.material_mode='INDEX'
    b.context.view_layer.objects.active=a
    b.ops.object.modifier_apply(modifier=mod.name)
    b.data.objects.remove(z,do_unlink=True)
    return a
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc
# Keep the weights of the original triangles. The Boolean solver does not
# propagate deform groups to its intersection curves.
samples=[]
for o in source:
    o.data.calc_loop_triangles()
    for tri in o.data.loop_triangles:
        pts=[o.matrix_world@o.data.vertices[i].co for i in tri.vertices]
        if (pts[1]-pts[0]).cross(pts[2]-pts[0]).length<1e-9:continue
        weights=[{o.vertex_groups[g.group].name:g.weight for g in o.data.vertices[i].groups if g.weight>0} for i in tri.vertices]
        samples.append((pts,weights))
tree=BVHTree.FromPolygons([pt for pts,w in samples for pt in pts],[(3*i,3*i+1,3*i+2) for i in range(len(samples))],all_triangles=True)
parts={}
for o in source:
    sections=[part(o,ids,i) for i,ids in enumerate(islands(o.data))]
    components=[k for k in sections if k]
    a=components[0]
    for z in components[1:]:union(a,z)
    parts[o.name[5:]]=a
    print('PART',o.name,len(a.data.vertices),[len(i) for i in islands(a.data)])
    b.data.objects.remove(o,do_unlink=True)
body=parts.pop('Body')
for other in parts.values():union(body,other)
def inspect(body):
    print('RESULT',stats([body]))
    for ids in islands(body.data):
        verts=[body.data.vertices[j].co for j in ids]
        print('island',len(ids),[round(k,3) for k in sum(verts,Vector())/len(ids)])
    print('weight sums',Counter(round(sum(g.weight for g in v.groups),3) for v in body.data.vertices).most_common(8))
    bm=bmesh.new();bm.from_mesh(body.data)
    print('edges',sum(not e.is_manifold for e in bm.edges),'badfaces',sum(f.calc_area()<1e-10 for f in bm.faces))
    bm.free()
inspect(body)
print(Counter(body.data.materials[f.material_index].name for f in body.data.polygons))
m=body.data
body.name="Courier";m.name="CourierSkin"
bm=bmesh.new();bm.from_mesh(m)
bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=0.000012)
bmesh.ops.triangulate(bm,faces=list(bm.faces))
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
bm.to_mesh(m);bm.free()
m.update()
body.vertex_groups.clear()
for k in rig.data.bones:body.vertex_groups.new(name=k.name)
weights=[Counter() for _ in m.vertices]
near=[set() for _ in m.vertices]
for f in m.polygons:
    _,_,idx,_=tree.find_nearest(f.center)
    pts,values=samples[idx]
    for i in f.vertices:
        near[i].update(f.vertices)
        coeffs=poly_3d_calc(pts,m.vertices[i].co)
        for row,a in zip(values,coeffs):
            for k,v in row.items():weights[i][k]+=a*v
def normalized(w):
    total=sum(v for _,v in w.most_common(4) if v>1e-5)
    assert total>0,w
    return Counter({k:v/total for k,v in w.most_common(4) if v>1e-5})
weights=list(map(normalized,weights))
for step in range(3):
    out=[]
    for i,adj in enumerate(near):
        w=weights[i].copy()
        # Soften new seams only. Keep the baked elbow and knee falloffs.
        if len(set(k for j in adj for k in weights[j]))>1 and not set(w).issubset({'Boot1','Boot-1'}):
            for j in adj:
                for k,v in weights[j].items():w[k]+=v/len(adj)
        out.append(normalized(w))
    weights=out
for i,w in enumerate(weights):
    for k,v in w.items():body.vertex_groups[k].add([i],v,'REPLACE')
body.parent=rig
body.modifiers.new('Skin','ARMATURE').object=rig
# Facial UV projection is anchored in rest space. Only the front head
# triangles are projected. All other regions use an empty atlas margin.
uv=m.uv_layers.new(name='Expression')
colors=m.color_attributes.new(name='Palette',type='BYTE_COLOR',domain='CORNER')
for f in m.polygons:
    mat=m.materials[f.material_index]
    x,y,z=f.center*383
    row=893-z
    front=(240<row<473 and y<14 and abs(x)<155 and mat.name not in ['251919','283043','1e2534','ed9512'])
    for li in f.loop_indices:
        v=m.vertices[m.loops[li].vertex_index].co*383
        uv.data[li].uv=((v.x+144)/288,1-(893-v.z-280)/180) if front else (0,0)
        colors.data[li].color=mat.diffuse_color
    f.material_index=0
m.materials.clear()
mat=b.data.materials.new("Post")
mat.use_nodes=True
mat.diffuse_color=(1,1,1,1)
m.materials.append(mat)
m.update()
inspect(body)
result['after']=stats([body])
assert result['after']['shells']==1
rig.data.pose_position='POSE'
rig.animation_data.action=b.data.actions['Idle']
sc.frame_set(1)
out=D/(who+'_unified')
b.ops.export_scene.gltf(filepath=str(out)+'.glb',export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=True,export_anim_slide_to_zero=True,export_skins=True,export_optimize_animation_size=False,export_vertex_color='ACTIVE',export_morph=False)
raw=out.with_suffix('.glb').read_bytes()
doc=json.loads(raw[20:20+int.from_bytes(raw[12:16],'little')])
prims=doc['meshes'][0]['primitives']
assert len(prims)==len(doc['meshes'])==len(doc['materials'])==1
assert set(['WEIGHTS_0','JOINTS_0','COLOR_0','TEXCOORD_0'])<=set(prims[0]['attributes'])
assert len(doc['skins'][0]['joints'])==19 and len(doc['animations'])==23
result['actions']=[a['name'] for a in doc['animations']]
out.with_suffix('.stats.json').write_text(json.dumps(result,indent=2))
exec((D/'expression_atlas.py').read_text())
exec((D/'unified_preview.py').read_text())
