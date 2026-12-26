sc.render.engine='CYCLES';sc.cycles.samples=3;sc.cycles.use_denoising=False
sc.render.resolution_x=sc.render.resolution_y=420;sc.render.resolution_percentage=100
sc.world=b.data.worlds.new('Neutral');sc.world.color=(.74,.69,.65)
b.ops.object.light_add(type='AREA',location=(-3,-4,4))
lamp=b.context.object;lamp.data.energy=400;lamp.data.size=4
lamp.rotation_euler=(Vector((0,0,1))-lamp.location).to_track_quat('-Z','Y').to_euler()
b.ops.object.camera_add()
cam=b.context.object;sc.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=2.27
rig.data.pose_position='REST'
for j,angle in enumerate([(0,-5,0),(5,0,0),(0,5,0),(2,-4,.35),(0,-3,0),(0,-3,0)]):
    center=Vector((0,0,1))
    if j>=4:
        rig.data.pose_position='POSE'
        rig.animation_data.action=b.data.actions['Carry' if j==5 else 'Idle']
        sc.frame_set(8)
        if j==5:mapping.inputs['Location'].default_value=(.25,1/3,0)
    if j==3:cam.data.type='PERSP';cam.data.lens=62
    if j>=4:cam.data.type='ORTHO';cam.data.ortho_scale=1.3;center.z=1.46
    cam.location=center+Vector(angle)
    cam.rotation_euler=(-Vector(angle)).to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=str(D/(who+'_view%d.png'%j))
    b.ops.render.render(write_still=True)
