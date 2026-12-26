extends SceneTree
const NAMES:=["borya","semyonych","zina"]
var crew:Array=[]
func _initialize():
	run.call_deferred()
func run():
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("f6e8d2")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("fff7ed")
	env.environment.ambient_light_energy=.79
	root.add_child(env)
	var sun:=DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees=Vector3(-42,146,0)
	sun.light_energy=.68
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=2.24
	cam.position=Vector3(0,.94,-6)
	cam.look_at(Vector3(0,.94,0))
	for i in 3:
		var c=load("res://characters/chapter00/"+NAMES[i]+".tscn").instantiate()
		c.position.x=(1-i)*1.24
		c.rotation.y=PI
		root.add_child(c)
		crew.append(c)
		print(NAMES[i]," ",c.player.get_animation_list()," bones ",c.find_children("*","Skeleton3D",true,false)[0].get_bone_count())
	var path=OS.get_cmdline_user_args()[0]
	for n in 108:
		if n==24:
			for c in crew:c.talking=true
		if n==65:
			for c in crew:
				c.set_control("LidL",1)
				c.set_control("LidR",1)
		if n in [5,54,91]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(path+"/villagers"+str(n)+".png")
		await process_frame
	print("NPC REVIEW OK")
	quit()
