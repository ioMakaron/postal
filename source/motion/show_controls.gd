extends SceneTree
# Render independent left/right controls without driving gameplay or writing saves.
var stage:=Node3D.new()
var actors:Array[Courier]=[]
var path:="res://source/motion/"
func _initialize()->void:
	run.call_deferred()

func run()->void:
	root.add_child(stage)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("f4ebd6")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("fff9f1")
	env.environment.ambient_light_energy=.66
	stage.add_child(env)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-38,146,0)
	sun.light_energy=.30
	stage.add_child(sun)
	var cam:=Camera3D.new()
	stage.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=1.31
	cam.position=Vector3(0,1.45,-4)
	cam.look_at(Vector3(0,1.45,0))
	for i in 2:
		var c:=Courier.new()
		stage.add_child(c)
		c.position.x=.62 if i==0 else -.62
		c.build(i==1)
		c.animate(.016)
		actors.append(c)
	for name in ["neutral","wink","blink","surprise","smile"]:
		for i in 2:
			var face=actors[i].motion.expression
			face.set_control("LidL",1 if name=="blink" or (name=="wink" and i==0) else 0)
			face.set_control("LidR",1 if name=="blink" or (name=="wink" and i==1) else 0)
			for side in ["L","R"]:
				face.set_control("Eye"+side,1.25 if name=="surprise" else 1)
				face.set_control("Pupil"+side+"X",(1 if i==0 else -1) if name=="wink" else 0)
				face.set_control("Pupil"+side+"Y",.14 if name=="surprise" else 0)
			face.set_control("MouthOpen",1 if name in ["surprise","smile"] else 0)
			face.set_control("MouthSmile",1 if name=="smile" else 0)
			for n in 45:face.update(1.0/60,"Idle",0,0,100,0)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+"rig_"+name+".png")
	quit()
