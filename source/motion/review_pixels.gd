extends SceneTree
const OUT="res://docs/art/character_pixels/v001/"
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
	var crew=[]
	for i in 3:
		var actor=load("res://characters/chapter00/"+["borya","semyonych","zina"][i]+".tscn").instantiate()
		actor.position.x=(1-i)*1.24
		actor.rotation.y=PI
		root.add_child(actor)
		crew.append(actor)
	await shot("cast")
	var zina=crew[2]
	cam.size=.88
	cam.position=Vector3(-1.24,1.22,-5)
	await shot("rest")
	zina.talking=true
	zina.set_control("MouthOpen",.86)
	for i in 38:zina._process(1./60)
	await shot("speech")
	zina.clear_controls()
	zina.talking=false
	for i in 55:zina._process(1./60)
	assert(zina.controls.MouthOpen<.001)
	await shot("return")
	for c in crew:c.queue_free()
	cam.size=1.38
	cam.position=Vector3(0,1.32,-5)
	for i in 2:
		var c=Courier.new()
		root.add_child(c)
		c.position.x=.62 if i==0 else -.62
		c.build(i==1)
		c.animate(.016)
	await shot("couriers")
	print("Review OK. Mouth returned to rest.")
	quit()
