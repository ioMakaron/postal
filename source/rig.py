import json
from mathutils import Quaternion
objects=list(col.objects)
arm=b.data.armatures.new('CourierRig')
rig=b.data.objects.new('CourierRig',arm)
col.objects.link(rig)
b.context.view_layer.objects.active=rig
rig.select_set(True)
rig.show_in_front=True
arm.display_type='STICK'
b.ops.object.mode_set(mode='EDIT')
def bone(key,a,end,parent=None):
    v=arm.edit_bones.new(key)
    v.head=xyz(a);v.tail=xyz(end)
    v.align_roll(Vector((0,1,0)))
    if parent:v.parent=arm.edit_bones[parent]
bone('Body',piv['Body'],(0,790,465))
bone('Head',piv['Head'],(0,790,240),'Body')
bone('Tail',piv['Tail'],(-10,620,691),'Body')
for i in [-1,1]:
    s=str(i)
    elbow=(i*105,787,555);wrist=(i*144,787,598)
    knee=(i*44,795,733);ankle=(i*51,789,791)
    bone('Arm'+s,piv['Arm'+s],elbow,'Body')
    bone('Forearm'+s,elbow,wrist,'Arm'+s)
    bone('Hand'+s,wrist,(i*183,785,661),'Forearm'+s)
    bone('Leg'+s,piv['Leg'+s],knee,'Body')
    bone('Shin'+s,knee,ankle,'Leg'+s)
    bone('Boot'+s,ankle,(i*62,862,862),'Shin'+s)
b.ops.object.mode_set(mode='OBJECT')
for o in objects:
    o.parent=rig
    mod=o.modifiers.new('Skin','ARMATURE')
    mod.object=rig
    key=o.name
    o.name='Mesh_'+key
    chain=[key]
    if key.startswith('Arm'):chain+=['Forearm'+key[3:],'Hand'+key[3:]]
    if key.startswith('Leg'):chain+=['Shin'+key[3:],'Boot'+key[3:]]
    groups=[o.vertex_groups.new(name=k) for k in chain]
    for v in o.data.vertices:
        p=(o.location+v.co)*383
        z=893-p.z
        if len(chain)==1:groups[0].add([v.index],1,'REPLACE');continue
        dist=(abs(p.x)+z-660)*.707 if key.startswith('Arm') else z-733
        u=max(0,min(1,(dist+16)/32))
        t=max(0,min(1,(dist-49)/10)) if key.startswith('Arm') else float(z>=781)
        for g,w in zip(groups,[1-u,u-t,t]):
            if w>0:g.add([v.index],w,'REPLACE')
# exercise joint orientations and verify actual deformed bounds
b.context.view_layer.update()
for pb in rig.pose.bones:
    pb.rotation_mode='QUATERNION'
    pb.rotation_quaternion=Quaternion((1,0,0),.19)
b.context.view_layer.update()
graph=b.context.evaluated_depsgraph_get()
for o in objects:
    ev=o.evaluated_get(graph)
    assert max((a.co-z.co).length for a,z in zip(ev.data.vertices,o.data.vertices))>.002
for pb in rig.pose.bones:pb.rotation_quaternion=Quaternion()
b.context.view_layer.update()
glb=root/'courier.glb'
b.ops.export_scene.gltf(filepath=str(glb),export_format='GLB',export_animations=False,export_skins=True,export_yup=True)
raw=glb.read_bytes()
doc=json.loads(raw[20:20+int.from_bytes(raw[12:16],'little')])
prims=[p for mesh in doc['meshes'] for p in mesh['primitives']]
assert all('WEIGHTS_0' in p['attributes'] and 'JOINTS_0' in p['attributes'] for p in prims)
report=dict(joints=len(doc['skins'][0]['joints']),triangles=sum(doc['accessors'][p['indices']]['count']//3 for p in prims),meshes=len(doc['meshes']),materials=len(doc['materials']),pose_test=True)
assert 5000<=report['triangles']<=12000
(root/'skin.json').write_text(json.dumps(report,indent=2))