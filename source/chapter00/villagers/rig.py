"""Stage 9. Open the reviewed static mesh, bind and validate the exported skin."""
b.ops.wm.open_mainfile(filepath=str(out/'stage8.blend'))
scene=b.context.scene
body=b.data.objects[name.capitalize()]
m=body.data
report=mesh_stats(body)
assert len(report['shells'])==1 and report['nonmanifold']==report['degenerate']==0
assert report['triangles']<=12000
j=json.loads(body['joints'])
keys=body['parts']
arm=b.data.armatures.new('VillagerRig')
rig=b.data.objects.new('VillagerRig',arm)
scene.collection.objects.link(rig)
b.context.view_layer.objects.active=rig
rig.select_set(True)
arm.display_type='STICK'
rig.show_in_front=True
b.ops.object.mode_set(mode='EDIT')
def bone(key,start,end,parent=None):
    item=arm.edit_bones.new(key)
    item.head=xyz(start);item.tail=xyz(end)
    item.align_roll(Vector((0,1,0)))
    if parent:item.parent=arm.edit_bones[parent]
hips,neck=j['hips'],j['neck']
chest=tuple(.4*a+.6*d for a,d in zip(hips,neck))
bone('Body',hips,chest)
bone('Chest',chest,neck,'Body')
bone('Head',neck,(0,neck[1],neck[2]-165),'Chest')
for sign in [-1,1]:
    def side(tag):
        x,y,z=j[tag]
        return (sign*x,y,z)
    s=str(sign)
    bone('Arm'+s,side('shoulder'),side('elbow'),'Chest')
    bone('Forearm'+s,side('elbow'),side('wrist'),'Arm'+s)
    x,y,z=side('wrist')
    bone('Hand'+s,(x,y,z),(x+sign*24,y,z+58),'Forearm'+s)
    bone('Leg'+s,side('hip'),side('knee'),'Body')
    bone('Shin'+s,side('knee'),side('ankle'),'Leg'+s)
    x,y,z=side('ankle')
    bone('Boot'+s,(x,y,z),(x,y+70,ground-20),'Shin'+s)
b.ops.object.mode_set(mode='OBJECT')
body.parent=rig
body.modifiers.new('Skin','ARMATURE').object=rig
groups={k.name:body.vertex_groups.new(name=k.name) for k in arm.bones}
def ramp(a,b,v):
    t=max(0,min(1,(v-a)/(b-a)))
    return t*t*(3-2*t)
def weights(key,co):
    x,y,z=pixel(co)
    if key in ['Head','Mask']:return {'Head':1.0}
    if key=='Body':
        if name=='zina' and z>670:
            # Link the pleats continuously across the centre seam.
            side=ramp(-54,54,x)
            fall=.81*ramp(670,757,z)
            return {'Body':1-fall,'Leg1':fall*side,'Leg-1':fall*(1-side)}
        u=ramp(chest[2]+65,chest[2]-52,z)
        return {'Body':1-u,'Chest':u}
    limb=key[:3]
    s=key[3:]
    if limb=='Arm':
        # Distance in the A-pose along the upper arm and forearm.
        def proj(pt):
            q=j[pt]
            return (abs(x)-q[0])*.56+(z-q[2])*.83
        t=ramp(-14,43,proj('shoulder'))
        u=ramp(-30,29,proj('elbow'))
        v=ramp(-16,11,proj('wrist'))
        return {'Chest':1-t,key:t*(1-u),'Forearm'+s:u*(1-v),'Hand'+s:v}
    t=ramp(-24,38,z-j['hip'][2])
    u=ramp(-26,28,z-j['knee'][2])
    v=ramp(-16,12,z-j['ankle'][2])
    return {'Body':1-t,key:t*(1-u),'Shin'+s:u*(1-v),'Boot'+s:v}
def normalized(data):
    top=[(k,v) for k,v in data.most_common(4) if v>1e-5]
    total=sum(v for k,v in top)
    assert total>0
    return Counter({k:v/total for k,v in top})
near=[set() for v in m.vertices]
W=[Counter() for v in m.vertices]
for f in m.polygons:
    key=keys[m.attributes['Part'].data[f.index].value]
    for i in f.vertices:
        near[i].update(f.vertices)
        W[i].update(weights(key,m.vertices[i].co))
W=list(map(normalized,W))
for _ in range(2):
    new=[]
    for i,row in enumerate(W):
        v=row.copy()
        if len(row)>1 or any(set(row)!=set(W[k]) for k in near[i]):
            for k in near[i]:
                for tag,amount in W[k].items():v[tag]+=.85*amount/len(near[i])
        new.append(normalized(v))
    W=new
for i,row in enumerate(W):
    for key,amount in row.items():groups[key].add([i],amount,'REPLACE')
assert all(0<len(v.groups)<=4 and abs(sum(g.weight for g in v.groups)-1)<1e-5 for v in m.vertices)
assert all(any(row[key]>.5 for row in W) for key in groups)
scene.render.fps=30
scene.frame_start=1;scene.frame_end=91
# Subtle, in-place loops. Local rotations defined in the armature rest basis.
from mathutils import Quaternion
def rotate(key,axis,degrees):
    p=rig.pose.bones[key]
    p.rotation_mode='QUATERNION'
    unit_axis=p.bone.matrix_local.to_3x3().inverted()@Vector(axis)
    p.rotation_quaternion=Quaternion(unit_axis,math.radians(degrees))
    p.keyframe_insert('rotation_quaternion',frame=frame,group=key)
rig.animation_data_create()
for clip,period in [('Idle',90),('Talk',60)]:
    action=b.data.actions.new(clip)
    action.use_fake_user=True
    rig.animation_data.action=action
    for frame in range(1,period+2,3):
        phase=(frame-1)*2*pi/period
        talk=clip=='Talk'
        rotate('Chest',(1,0,0),1.25*sin(phase))
        rotate('Head',(0,0,1),(4 if talk else 1.2)*sin(phase))
        # Combine pitch and yaw, preserving the actual rest axis.
        p=rig.pose.bones['Head']
        p.rotation_quaternion=p.rotation_quaternion@Quaternion(p.bone.matrix_local.to_3x3().inverted()@Vector((1,0,0)),math.radians(3.6*sin(phase*2)+1.4*sin(phase*3) if talk else .9*sin(phase-.5)))
        p.keyframe_insert('rotation_quaternion',frame=frame,group='Head')
        for side in (-1,1):
            k=str(side)
            gesture=(1-cos(phase))*.5 if talk and side==(-1 if name=='borya' else 1) else 0
            rotate('Arm'+k,(0,1,0),side*(10-4*gesture+sin(phase)))
            rotate('Forearm'+k,(1,0,0),-8-36*gesture+2*sin(phase+.5))
            rotate('Hand'+k,(0,0,1),side*9*gesture)
    deps=b.context.evaluated_depsgraph_get()
    def positions(f):
        scene.frame_set(f)
        ev=body.evaluated_get(deps)
        arr=np.empty(len(m.vertices)*3,dtype=np.float32)
        ev.data.vertices.foreach_get('co',arr)
        assert np.isfinite(arr).all()
        return arr.reshape((-1,3))
    start=positions(1)
    mid=positions(period//2+1)
    end=positions(period+1)
    diff=np.linalg.norm(mid-start,axis=1)
    assert np.max(np.abs(start-end))<.0001 and diff.max()>.004
    report[clip]={'cycle_frames':period,'max_motion_m':round(float(diff.max()),5),'loop_error_m':float(np.max(np.abs(start-end)))}
rig.animation_data.action=b.data.actions['Idle']
scene.frame_set(1)
b.ops.object.select_all(action='DESELECT')
body.select_set(True);rig.select_set(True)
b.context.view_layer.objects.active=rig
save('stage9')
glb=game/(name+'.glb')
b.ops.export_scene.gltf(filepath=str(glb),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=True,export_skins=True,export_yup=True,export_texcoords=True,export_materials='EXPORT')
raw=glb.read_bytes()
doc=json.loads(raw[20:20+int.from_bytes(raw[12:16],'little')])
prim=doc['meshes'][0]['primitives']
assert len(prim)==len(doc['meshes'])==len(doc['materials'])==len(doc['images'])==1
assert {'POSITION','NORMAL','TEXCOORD_0','TEXCOORD_1','WEIGHTS_0','JOINTS_0'}<=set(prim[0]['attributes'])
assert doc['accessors'][prim[0]['indices']]['count']==report['triangles']*3
assert len(doc['skins'][0]['joints'])==15
report.update(bones=15,material_count=1,clips=[a['name'] for a in doc['animations']])
assert set(report['clips'])=={'Idle','Talk'},report
b.ops.wm.read_factory_settings(use_empty=True)
b.ops.import_scene.gltf(filepath=str(glb))
imported=[o for o in b.context.scene.objects if o.type=='MESH' and o.find_armature()]
assert len(imported)==1 and len(imported[0].vertex_groups)==15
report['reimport_ok']=True
(out/'rig.json').write_text(json.dumps(report,indent=2))
print('RIG OK',report)
