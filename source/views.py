scene.render.engine='CYCLES'
scene.cycles.samples=9 if stage>=8 else 3
scene.cycles.use_denoising=False
scene.render.resolution_x=scene.render.resolution_y=640 if stage>=8 else 400
scene.render.resolution_percentage=100
scene.render.threads_mode='FIXED'
scene.render.threads=5
scene.view_settings.view_transform='Standard'
world=b.data.worlds.new('Paper')
scene.world=world
world.use_nodes=True
world.node_tree.nodes['Background'].inputs[0].default_value=(.72,.68,.63,1)
world.node_tree.nodes['Background'].inputs[1].default_value=.85
for pos,power in [((-3,-4,5),350),((4,1,4),240)]:
    b.ops.object.light_add(type='AREA',location=pos)
    l=b.context.object;l.data.energy=power;l.data.shape='DISK';l.data.size=4
    l.rotation_euler=(Vector((0,0,1))-l.location).to_track_quat('-Z','Y').to_euler()
b.ops.object.camera_add()
cam=b.context.object
scene.camera=cam
center=xyz((0,780,350 if stage<3 else 294 if stage==3 else 389 if stage==4 else 510))
span=1.18 if stage<=3 else 1.56 if stage==4 else 2.17
for j,vec in enumerate([(0,-1,0),(-1,0,0),(0,1,0),(-.77,-1,.28)]):
    cam.data.type='ORTHO' if j<3 else 'PERSP'
    cam.data.ortho_scale=span
    cam.data.lens=67
    cam.location=center+Vector(vec).normalized()*span*1.93
    cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=str(root/('view%d_%d.png'%(stage,j)))
    b.ops.render.render(write_still=True)