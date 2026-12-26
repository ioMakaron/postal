"""Blender 5.3.1, test asset only. Run with -- <path to original fox_refined.blend>."""
import bpy as b,bmesh,sys,json,math
from pathlib import Path
from mathutils import Vector
base=Path(__file__).resolve().parent
b.ops.wm.open_mainfile(filepath=str(Path(sys.argv[-1]).resolve()))
b.context.preferences.filepaths.save_version=0
b.context.preferences.filepaths.file_preview_type='NONE'
ob=next(o for o in b.context.scene.objects if o.type=='MESH')
m=ob.data
bm=bmesh.new();bm.from_mesh(m)
uv=bm.loops.layers.uv['Expression']
def overlap(face):
    points=[l[uv].uv for l in face.loops]
    if any(p.length<.001 for p in points):return False
    x=[v.x*288-144 for v in points];z=[460-v.y*180 for v in points]
    return max(z)>300 and min(z)<370 and max(x)>-126 and min(x)<126 and (min(x)<-20 or max(x)>20)
edges={e for f in bm.faces if overlap(f) for e in f.edges if e.calc_length()>.064}
bmesh.ops.subdivide_edges(bm,edges=list(edges),cuts=2,use_grid_fill=True,smooth=0)
bmesh.ops.triangulate(bm,faces=list(bm.faces))
bm.to_mesh(m);bm.free();m.update()
# An elliptical bowl inset along local +Y, tapered to zero at the original rim.
xs=[20,24,29,36,43,51,60,70,81,91,100,108,115,122,126]
tops=[382,363,344,327,316,308,304,303,306,312,321,332,343,351,353]
bottoms=[383,384,385,386,386,386,385,383,381,378,375,371,365,358,354]
def value(a,x):
    for i in range(1,len(xs)):
        if xs[i]>=x:return a[i-1]+(a[i]-a[i-1])*(x-xs[i-1])/(xs[i]-xs[i-1])
def depth(p):
    x,y,z=p*383
    x=abs(x);z=893-z
    if not 20<x<126 or y>-2 or not 301<z<380:return 0
    hi=value(tops,x)+4;lo=min(value(bottoms,x)-1,379)
    if not hi<z<lo:return 0
    u=(x-20)/106
    v=(z-hi)/(lo-hi)
    return min(1,max(0,(372-z)/16))*min(1,max(0,(x-27)/15))*min(1,(math.sin(math.pi*u)**.83)*4*v*(1-v)*(1.53-u))
# Preserve the original surface as the fully closed lid shape.
active=set()
for f in m.polygons:
    if all(m.uv_layers['Expression'].data[li].uv.length>.001 for li in f.loop_indices):
        active.update(f.vertices)
rest=[v.co.copy() for v in m.vertices]
deltas={}
for v in m.vertices:
    if v.index not in active:continue
    d=depth(v.co)
    if d>.0001:
        deltas[v.index]=d
        v.co.y+=d*.061
m.update()
# Preserve exact interpolated bowl depth for optional pupil UV compensation.
palette=m.color_attributes.active_color
assert palette.domain=='CORNER'
for li,l in enumerate(m.loops):
    palette.data[li].color[3]=1.0-deltas.get(l.vertex_index,0.0)
ob.shape_key_add(name='Basis')
for key,side in [('FlattenL',-1),('FlattenR',1)]:
    shape=ob.shape_key_add(name=key,from_mix=False)
    for i in deltas:
        if rest[i].x*side>0:shape.data[i].co=rest[i]
    shape.value=0
bm=bmesh.new();bm.from_mesh(m)
nonmanifold=sum(not e.is_manifold for e in bm.edges)
from mathutils.bvhtree import BVHTree
bm.faces.ensure_lookup_table()
tree=BVHTree.FromBMesh(bm)
clashes=[(a,d) for a,d in tree.overlap(tree) if a<d and any(v.index in deltas for v in list(bm.faces[a].verts)+list(bm.faces[d].verts)) and not set(bm.faces[a].verts).intersection(bm.faces[d].verts)]
print("SOCKET COLLISIONS",len(clashes),[(bm.faces[i].calc_center_median()*383,bm.faces[j].calc_center_median()*383) for i,j in clashes[:4]])
bm.free()
stats={"socket_collisions":len(clashes),**{'triangles':len(m.polygons),'affected':len(deltas),'max_depth_mm':round(max(deltas.values())*61,2),'nonmanifold_edges':nonmanifold}}
print('EYES',stats)
assert len(deltas)>40
b.ops.wm.save_as_mainfile(filepath=str(base/'fox_socket.blend'),compress=True)
path=base/'fox_socket.glb'
b.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=True,export_anim_slide_to_zero=True,export_skins=True,export_optimize_animation_size=False,export_vertex_color='ACTIVE',export_morph=True,export_morph_normal=True)
blob=path.read_bytes()
doc=json.loads(blob[20:20+int.from_bytes(blob[12:16],'little')])
stats['joints']=len(doc['skins'][0]['joints'])
stats['clips']=[a['name'] for a in doc['animations']]
stats['controls']=doc['meshes'][0]['extras']['targetNames']
print(stats)
assert len(stats['clips'])==23 and stats['joints']==19
(base/'report.json').write_text(json.dumps(stats,indent=2))
