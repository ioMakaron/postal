extends SceneTree
const S=preload("res://shape.gd")
var root3:=Node3D.new()
var cam:=Camera3D.new()
var c:=Courier.new()
var frame:=0
var args:=OS.get_cmdline_user_args()
var test:String=args[1]
var output:=OS.get_environment("TEMP").path_join("courier_"+args[0]+"_"+test)
var trace:FileAccess
var length:=90
var ratio:=1
var weight:=0.0
var cargo:MeshInstance3D
func _initialize()->void:
	DirAccess.make_dir_recursive_absolute(output)
	trace=FileAccess.open(output+"/trace.csv",FileAccess.WRITE)
	print("IK ",ClassDB.class_exists("TwoBoneIK3D")," ",ClassDB.class_exists("FABRIK3D"))
	root.add_child(root3)
	root3.add_child(cam)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("eadfc9")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("fff7ee")
	env.environment.ambient_light_energy=.57
	root3.add_child(env)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-43,145,0)
	light.shadow_enabled=true
	light.light_energy=.49
	root3.add_child(light)
	var floor_node:=StaticBody3D.new()
	root3.add_child(floor_node)
	floor_node.position.y=-.05
	S.hit(floor_node,Vector3(55,.1,100))
	S.piece(floor_node,Vector3.ZERO,Vector3(55,.1,100),"b5b3a3")
	for i in range(-45,10):
		S.piece(root3,Vector3(0,.001,i*.5),Vector3(11,.001,.014),"817f75")
	root3.add_child(c)
	c.build(test.contains("cat"))
	if test.contains("load"):
		weight=29
		cargo=S.piece(root3,Vector3.ZERO,Vector3(.56,.45,.48),"8f6440")
		S.piece(cargo,Vector3.ZERO,Vector3(.068,.46,.49),"e8c283")
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=2.53
	if args.size()>2:length=int(args[2])
	if args.size()>3:ratio=int(args[3])
func _process(_delta:float)->bool:
	if frame>=length:
		trace.close()
		print("REVIEW ",output)
		return true
	if test.contains("face"):
		weight=39 if frame>=90 and frame<138 else 0
		c.stamina=14 if weight else 100
		c.lean=.86 if frame>=139 else 0
	c.load_kg=weight
	c.moment=Vector3(0,.91,.53)*weight
	var speed:float=2.0/(1+weight/95)
	if test.contains("run"):speed=4.3
	if test.contains("back"):speed=-2
	if test.contains("fast"):speed=7.4
	if test.contains("idle"):speed=0
	if test.contains("combo"):
		speed=0 if frame<24 or frame>=210 else (2 if frame<60 else (4.3 if frame<108 or frame>160 else 7.4))
	c.velocity=Vector3(0,-.6,-speed)
	c.move_and_slide()
	c.animate(1.0/60)
	if cargo:cargo.global_transform=c.motion.pack_pose(Depot.OFF[0])
	var target:=c.position+Vector3.UP
	var angle:=Vector3(-4,.35,0)
	if test.contains("rear"):angle=Vector3(0,.85,4)
	if test.contains("front"):angle=Vector3(-2,.65,-4)
	if test.contains("face"):
		cam.size=1.39
		angle=Vector3(-.16,.05,-4) if not test.contains("three") else Vector3(-2.4,.26,-4)
		target=c.position+Vector3.UP*1.47
	cam.position=target+angle
	cam.look_at(target)
	var row:=[frame,c.position.z]
	for side in ["1","-1"]:
		var boot:=c.rig.global_transform*c.rig.get_bone_global_pose(c.rig.find_bone("Boot"+side))
		var rest:=c.rig.get_bone_global_rest(c.rig.find_bone("Boot"+side))
		var sole:=boot*(rest.basis.inverse()*Vector3(0,-rest.origin.y,0))
		row.append_array([sole.x,sole.y,sole.z])
	row.append_array([c.motion.current,c.motion.phase,c.motion.tree.get("parameters/Pose/current_state")])
	trace.store_csv_line(PackedStringArray(row))
	if ratio>0 and frame%ratio==0:RenderingServer.frame_post_draw.connect(capture.bind(frame),CONNECT_ONE_SHOT)
	frame+=1
	return false
func capture(f:int)->void:
	root.get_texture().get_image().save_png(output+"/%03d.png"%f)