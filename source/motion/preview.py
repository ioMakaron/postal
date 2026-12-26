sc.render.engine='CYCLES';sc.cycles.samples=2;sc.cycles.use_denoising=False
sc.render.resolution_x=sc.render.resolution_y=220;sc.render.resolution_percentage=100
sc.world=b.data.worlds.new('Neutral');sc.world.color=(.72,.67,.60)
b.ops.object.light_add(type='AREA',location=(-3,-4,4))
lamp=b.context.object;lamp.data.energy=470;lamp.data.size=4
lamp.rotation_euler=(V((0,0,1))-lamp.location).to_track_quat('-Z','Y').to_euler()
b.ops.object.camera_add()
cam=b.context.object;sc.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=2.35
for j,angle in enumerate([(-4,0,0),(-1,4,.45)]):
    cam.location=V((0,0,1))+V(angle)
    cam.rotation_euler=(-V(angle)).to_track_quat('-Z','Y').to_euler()
    for i in range(8):
        sc.frame_set(i*4+1)
        sc.render.filepath=str(Path(os.getenv('TEMP'))/'courier_block'/('%03d.png'%(8*j+i)))
        b.ops.render.render(write_still=True)