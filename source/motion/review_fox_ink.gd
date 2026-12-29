extends SceneTree
const OUT="res://docs/art/character_pixels/cast_v004/"
func _initialize():
	run.call_deferred()

func shot(id:String):
	for i in 4:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+id+".png")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var env=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("f6e8d2")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("fff7ed")
	env.environment.ambient_light_energy=.73
	root.add_child(env)
	var sun=DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees=Vector3(-42,146,0)
	sun.light_energy=.58
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=2.14
	cam.position=Vector3(0,.94,-6)
	cam.look_at(Vector3(0,.94,0))
	var actors=[]
	for i in 2:
		var actor=Courier.new()
		root.add_child(actor)
		actor.position.x=.62 if i==0 else -.62
		actor.build(i==0)
		actor.animate(.016)
		actors.append(actor)
	cam.size=1.38
	cam.position=Vector3(0,1.32,-5)
	await shot("compare")
	cam.position.x=-.62
	cam.position.y=1.45
	cam.size=1.26
	actors[0].hide()
	await shot("portrait")
	cam.position.y=.57
	cam.size=1.22
	await shot("uniform")
	cam.position.y=1.02
	cam.size=2.14
	await shot("front")
	actors[0].show()
	cam.position.y=1.32
	cam.position.x=0.
	cam.size=1.38
	for a in actors:
		var face=a.motion.expression
		face.set_control("LidR",1.)
		face.set_control("MouthOpen",.64)
		face.set_control("MouthSmile",.8)
		for j in 35:face.update(1./60,"Idle",0.,0.,100.,0.)
	await shot("wink")
	for a in actors:
		var face=a.motion.expression
		for k in ["LidR","MouthOpen","MouthSmile"]:face.set_control(k,0.)
		for j in 35:face.update(1./60,"Idle",0.,0.,100.,0.)
	cam.size=2.2
	cam.position.y=.99
	actors[0].rotation.y=.38
	actors[1].rotation.y=.38
	await shot("body")
	cam.size=6.4
	await shot("distance")
	cam.size=2.2
	for a in actors:a.rotation.y=PI+.61
	await shot("back")
	quit()
