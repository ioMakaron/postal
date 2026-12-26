"""Add rigged postal harness and garment details to the existing unified model.

Blender: -b --factory-startup --python-exit-code 1 -P refine_visuals.py -- fox
Original unified files remain untouched. Exports courier_fox.glb / courier_cat.glb.
"""
import bpy
import sys
import json
import math
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc

HERE=Path(__file__).resolve().parent
ROOT=HERE.parent.parent
WHO=sys.argv[-1]
assert WHO in ('fox','cat')
bpy.ops.wm.open_mainfile(filepath=str(HERE/f'{WHO}_unified.blend'))
bpy.context.preferences.filepaths.save_version=0
body=bpy.data.objects['Courier']
rig=bpy.data.objects['CourierRig']
rig.data.pose_position='REST'
bpy.context.view_layer.update()
mesh=body.data
old_count=len(mesh.vertices)
old_faces=len(mesh.polygons)
assert mesh.uv_layers.get('Expression') and mesh.color_attributes.get('Palette')
mesh.calc_loop_triangles()
triangles=list(mesh.loop_triangles)
vertices=[v.co.copy() for v in mesh.vertices]
tri_ids=[tuple(t.vertices) for t in triangles]
search=BVHTree.FromPolygons(vertices,tri_ids,all_triangles=True)
original_weights=[{body.vertex_groups[g.group].name:g.weight for g in v.groups if g.weight>0} for v in mesh.vertices]

def srgb(hex_color):
    rgb=[int(hex_color[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in rgb)+(1.0,)

def blend_weights(p):
    _,_,index,_=search.find_nearest(Vector(p))
    ids=tri_ids[index]
    bary=poly_3d_calc([vertices[i] for i in ids],Vector(p))
    sums={}
    for i,w in zip(ids,bary):
        for name,value in original_weights[i].items():sums[name]=sums.get(name,0.0)+max(0,w)*value
    values=sorted(sums.items(),key=lambda kv:kv[1],reverse=True)[:4]
    total=sum(v for _,v in values)
    return {name:v/total for name,v in values if v>1e-6} if total>0 else {'Chest':1.0}

def front(x,z,offset=.009):
    hit,normal,_,_=search.ray_cast(Vector((x,-1.2,z)),Vector((0,1,0)))
    if hit is None:return Vector((x,-.15,z))
    return hit+normal*offset

class DetailMesh:
    def __init__(self):
        self.vertices=[];self.faces=[];self.colors=[];self.classes=[];self.weights=[];self.smooth=[]
    def vertex(self,p,weight):
        self.vertices.append(tuple(p)); self.weights.append(blend_weights(p) if weight is None else ({weight:1.0} if isinstance(weight,str) else weight))
        return len(self.vertices)-1
    def face(self,ids,color,kind,smooth=False):
        self.faces.append(ids);self.colors.append(srgb(color));self.classes.append(kind);self.smooth.append(smooth)
    def tube(self,points,radius,color,kind,weight,segments=8,smooth=True):
        points=[Vector(p) for p in points]
        if len(points)<2:return
        rings=[];previous=Vector((1,0,0))
        for i,p in enumerate(points):
            tangent=(points[min(i+1,len(points)-1)]-points[max(i-1,0)]).normalized()
            u=previous-tangent*previous.dot(tangent)
            if u.length<.05:u=Vector((0,1,0))-tangent*tangent.y
            u.normalize(); v=tangent.cross(u).normalized();previous=u
            r=radius[i] if isinstance(radius,(tuple,list)) else radius
            rings.append([self.vertex(p+(u*math.cos(j*math.tau/segments)+v*math.sin(j*math.tau/segments))*r,weight) for j in range(segments)])
        for a,b in zip(rings,rings[1:]):
            for i in range(segments):j=(i+1)%segments;self.face([a[i],a[j],b[j],b[i]],color,kind,smooth)
        self.face(list(reversed(rings[0])),color,kind);self.face(rings[-1],color,kind)
    def ribbon(self,points,width,depth,color,kind,weight,width_axis=Vector((1,0,0))):
        points=[Vector(p) for p in points]; rings=[]
        for i,p in enumerate(points):
            tangent=(points[min(i+1,len(points)-1)]-points[max(i-1,0)]).normalized()
            u=width_axis-tangent*width_axis.dot(tangent)
            if u.length<.05:u=Vector((0,0,1))-tangent*tangent.z
            u.normalize();v=tangent.cross(u).normalized()
            rings.append([self.vertex(p+u*width*x*.5+v*depth*y*.5,weight) for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]])
        for a,b in zip(rings,rings[1:]):
            for i in range(4):j=(i+1)%4;self.face([a[i],a[j],b[j],b[i]],color,kind)
        self.face(list(reversed(rings[0])),color,kind);self.face(rings[-1],color,kind)
    def plate(self,center,size,color,kind,weight):
        # A low-profile bevelled metal tab or leather pad, not a cube placeholder.
        p=Vector(center); sx,sy,sz=size
        a=sx*.5; h=sz*.5; bevel=min(a,h)*.24
        outline=[(-a+bevel,-h),(a-bevel,-h),(a,-h+bevel),(a,h-bevel),(a-bevel,h),(-a+bevel,h),(-a,h-bevel),(-a,-h+bevel)]
        rings=[]
        for y in [-sy*.5,sy*.5]:rings.append([self.vertex(p+Vector((x,y,z)),weight) for x,z in outline])
        for i in range(8):j=(i+1)%8;self.face([rings[0][i],rings[0][j],rings[1][j],rings[1][i]],color,kind)
        self.face(list(reversed(rings[0])),color,kind);self.face(rings[1],color,kind)

builder=DetailMesh()
steel='847762'; dark_steel='4a4b45'; brass='bd995a'; leather='755131'; edge='463925'; stitch='9a896d'; dark_thread='344050'
# Reference 06_cargo: rounded load frame, under-pack suspension and transverse bars.
frame=[(-.18,.226,1.073),(-.216,.247,1.057),(-.231,.278,1.025),(-.235,.298,.766),(-.216,.306,.727),(-.178,.307,.712),(.178,.307,.712),(.216,.306,.727),(.235,.298,.766),(.231,.278,1.025),(.216,.247,1.057),(.18,.226,1.073)]
builder.tube(frame,.019,steel,3,'Chest',8)
builder.tube([(-.18,.226,1.073),(.18,.226,1.073)],.018,steel,3,'Chest',8)
for z,y in [(.802,.300),(.952,.286)]:
    builder.tube([(-.23,y,z),(.23,y,z)],.016,steel,3,'Chest',8)
    for side in (-1,1):
        builder.plate((side*.218,y+.014,z),(.072,.028,.062),dark_steel,3,'Chest')
        builder.tube([(side*.224,y+.02,z),(side*.224,y+.038,z)],.011,brass,3,'Chest',8)
for side in (-1,1):
    # Padded shoulder straps sit on the actual jacket surface. The exposed frame
    # stays behind the body so the original cargo sockets remain usable.
    builder.plate((side*.151,.205,.893),(.072,.052,.245),leather,2,'Chest')
    points=[Vector((side*.154,.262,1.028)),Vector((side*.166,.177,1.071)),Vector((side*.167,.057,1.082))]
    points += [front(side*x,z,.016) for x,z in [(.168,1.04),(.164,.988),(.160,.925),(.155,.855),(.148,.792),(.143,.733)]]
    builder.ribbon(points,.050,.014,leather,2,'Chest')
    # Thin dark bound edge on each strap; stitches follow the visible path.
    for offset in (-.019,.019):
        thread=[p+Vector((offset,0,0)) for p in points[3:]]
        builder.tube(thread,.0024,edge,2,'Chest',5,False)
    buckle=front(side*.153,.796,.022)
    builder.plate(buckle,(.071,.023,.067),brass,3,'Chest')
    builder.plate(buckle+Vector((0,-.013,0)),(.043,.008,.040),leather,2,'Chest')
    builder.tube([buckle+Vector((-.029,-.017,0)),buckle+Vector((.029,-.017,0))],.005,brass,3,'Chest',6)
# Chest stabiliser and buckle, with room for the original envelope insignia above.
chest_points=[front(x,.871,.021) for x in [-.148,-.08,0,.08,.148]]
builder.ribbon(chest_points,.026,.014,leather,2,'Chest',Vector((0,0,1)))
builder.plate(front(0,.871,.030),(.055,.016,.045),brass,3,'Chest')
builder.plate(front(0,.871,.041),(.032,.009,.023),edge,2,'Chest')
# Fine jacket zipper and welt seams sample the actual surface and weights.
for x in [-.010,.010]:
    points=[front(x,z,.005) for z in [.643,.702,.770,.841,.914,.986,1.036]]
    builder.tube(points,.0035,dark_thread,1,None,5,False)
builder.plate(front(0,.971,.013),(.018,.014,.032),brass,3,None)
for side in (-1,1):
    for x,z0,z1 in [(side*.10,.665,.763),(side*.15,.665,.763)]:
        for j in range(5):
            z=z0+(z1-z0)*j/5.0
            builder.tube([front(x,z,.005),front(x,z+.010,.005)],.0019,stitch,1,None,4,False)
    # Leather boot toe seam, and low-profile eyelets around the existing laces.
    toe=[front(side*x,.115,.008) for x in [.070,.105,.148,.190,.226]]
    builder.tube(toe,.0042,stitch,2,f'Boot{side}',5,False)
    for x in [side*.108,side*.190]:
        for z in [.185,.214]:
            p=front(x,z,.007)
            builder.tube([p,p+Vector((0,-.006,0))],.009,brass,3,f'Boot{side}',6)
    # A subtle boot outsole welt alongside the original tread geometry.
    for x in [side*.067,side*.236]:
        points=[front(x,z,.005) for z in [.056,.074,.092]]
        builder.tube(points,.0032,edge,2,f'Boot{side}',5,False)
# A small set of short sculpted fur ridges at the side of the cheeks, set into
# the existing surface and weighted from it. The original facial UVs survive.
for side in (-1,1):
    for x,z in [(.34,1.30),(.37,1.33),(.32,1.21)]:
        hit,normal,_,_=search.ray_cast(Vector((side*x,-1.2,z)),Vector((0,1,0)))
        if hit is None:continue
        base=hit+normal*.002
        tip=base+Vector((side*.018,-.003,-.012))
        builder.tube([base,tip],[.007,.0014],('a95827' if WHO=='fox' else '6b6574'),0,None,5,False)

# Details are separate garment shells joined into the same, single skinned
# surface. They use the existing 19 groups, not a second animated model.
detail_mesh=bpy.data.meshes.new('PostalDetail')
detail_mesh.from_pydata(builder.vertices,[],builder.faces)
detail_mesh.update()
detail=bpy.data.objects.new('PostalDetail',detail_mesh)
bpy.context.scene.collection.objects.link(detail)
detail.matrix_world=body.matrix_world.copy()
material=body.data.materials[0]
detail_mesh.materials.append(material)
colors=detail_mesh.color_attributes.new(name='Palette',type='BYTE_COLOR',domain='CORNER')
expr=detail_mesh.uv_layers.new(name='Expression')
classes=detail_mesh.attributes.new('DetailClass','INT','FACE')
for f,color,kind,smooth in zip(detail_mesh.polygons,builder.colors,builder.classes,builder.smooth):
    f.use_smooth=smooth;classes.data[f.index].value=kind
    for li in f.loop_indices:colors.data[li].color=color;expr.data[li].uv=(0,0)
for bone in rig.data.bones:detail.vertex_groups.new(name=bone.name)
for index,weights in enumerate(builder.weights):
    for name,value in weights.items():detail.vertex_groups[name].add([index],value,'REPLACE')
# Make class IDs explicit on original polygons before the join, using their
# original palette and rest-space positions, so no expression UV is modified.
base_classes=mesh.attributes.new('DetailClass','INT','FACE')
palette=mesh.color_attributes['Palette']
for f in mesh.polygons:
    c=palette.data[f.loop_indices[0]].color
    x,y,z=f.center
    if c[2]>c[0]*1.36 and max(c[:3])<.08 and (z<1.10 or z>1.55):kind=1
    elif c[0]>.25 and c[1]>.19 and c[2]<.045 and z<1.10:kind=1 if z>.55 else 2
    elif z<.29 and y<.19:kind=2
    elif z<1.0 and y<.18 and c[0]<.16 and c[0]>c[2]*1.45:kind=2
    else:kind=0
    base_classes.data[f.index].value=kind
bpy.ops.object.select_all(action='DESELECT')
body.select_set(True);detail.select_set(True);bpy.context.view_layer.objects.active=body
bpy.ops.object.join()
mesh=body.data
mesh.update()
# Rest-space secondary UV: X includes an integer material band. The first UV
# remains the expression projection; the second is only for surface detail.
uv=mesh.uv_layers.new(name='SurfaceDetail')
classes=mesh.attributes['DetailClass']
for f in mesh.polygons:
    n=f.normal; axis=max(range(3),key=lambda i:abs(n[i]));kind=classes.data[f.index].value
    axes=[i for i in range(3) if i!=axis]
    for li in f.loop_indices:
        v=mesh.vertices[mesh.loops[li].vertex_index].co
        uv.data[li].uv=(16*kind+8+v[axes[0]]*3.2,v[axes[1]]*3.2)
mesh.uv_layers.active_index=0
mesh.color_attributes.active_color=mesh.color_attributes['Palette']
# Preserve original flat facets and ensure the new tube normals face outward.
# Garment details use one neutral palette material; Godot's face shader supplies PBR.
material.use_nodes=True
nodes=material.node_tree.nodes;nodes.clear()
principled=nodes.new('ShaderNodeBsdfPrincipled');principled.inputs['Base Color'].default_value=(.8,.8,.8,1)
output=nodes.new('ShaderNodeOutputMaterial');material.node_tree.links.new(principled.outputs[0],output.inputs['Surface'])
rig.data.pose_position='POSE';rig.animation_data.action=bpy.data.actions['Idle'];bpy.context.scene.frame_set(1)
assert len(mesh.materials)==1 and len(rig.data.bones)==19 and len(bpy.data.actions)==23
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/f'{WHO}_refined.blend'))
out=ROOT/f'courier_{WHO}.glb'
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=True,export_anim_slide_to_zero=True,export_skins=True,export_optimize_animation_size=False,export_vertex_color='ACTIVE',export_morph=False)
raw=out.read_bytes();doc=json.loads(raw[20:20+int.from_bytes(raw[12:16],'little')]);primitive=doc['meshes'][0]['primitives'][0]
assert len(doc['meshes'])==len(doc['materials'])==len(doc['meshes'][0]['primitives'])==1
assert len(doc['skins'][0]['joints'])==19 and len(doc['animations'])==23
assert {'WEIGHTS_0','JOINTS_0','COLOR_0','TEXCOORD_0','TEXCOORD_1'}<=set(primitive['attributes'])
triangles=doc['accessors'][primitive['indices']]['count']//3
stats={'model':WHO,'original_vertices':old_count,'original_triangles':old_faces,'new_triangles':triangles,'rig_bones':19,'actions':[a['name'] for a in doc['animations']],'surfaces':1,'uv_layers':['Expression','SurfaceDetail']}
(HERE/f'{WHO}_refined.stats.json').write_text(json.dumps(stats,indent=2)+'\n')
print('REFINED',stats)
