rig.animation_data_create()
sc.frame_start=1
names=[]
for clip,(n,*params) in spec.items():
    action=b.data.actions.new(clip)
    action.use_fake_user=True
    names.append(clip)
    rig.animation_data.action=action
    previous={}
    for frame in range(0,n+1,4 if mode=='block' else 1):
        root,rot=pose(clip,frame/n)
        for p in rig.pose.bones:
            key=p.name
            parent=rot[p.parent.name] if p.parent else Q()
            q=orient[key].inverted()@parent.inverted()@rot[key]@orient[key]
            if key in previous and previous[key].dot(q)<0:q.negate()
            previous[key]=q
            p.rotation_mode='QUATERNION';p.rotation_quaternion=q
            p.keyframe_insert('rotation_quaternion',frame=frame+1,group=key)
            if key=='Body':
                p.location=orient[key].inverted()@root
                p.keyframe_insert('location',frame=frame+1,group=key)
    for layer in action.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                for fc in bag.fcurves:
                    for k in fc.keyframe_points:k.interpolation='CONSTANT' if mode=='block' else 'LINEAR'
rig.animation_data.action=b.data.actions[names[0]]
sc.frame_end=spec[names[0]][0]
sc.frame_set(1)
out=D/(who+'_'+mode)
b.ops.wm.save_as_mainfile(filepath=str(out)+'.blend')
if mode=='block':exec((D/'preview.py').read_text())
else:
    b.ops.export_scene.gltf(filepath=str(out)+'.glb',export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=True,export_anim_slide_to_zero=True,export_skins=True,export_optimize_animation_size=False)
    raw=out.with_suffix('.glb').read_bytes()
    doc=json.loads(raw[20:20+int.from_bytes(raw[12:16],'little')])
    print('ACTIONS',[(a['name'],len(a['channels'])) for a in doc['animations']])