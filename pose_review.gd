extends SceneTree
# Scripted presentation tests. Use the same bodies and grip physics as TestGround.
var scene:=Node3D.new()
var map:=RangeMap.new()
var team:Array[Courier]=[]
var depot:=Depot.new()
var bike:=Sidecar.new()
var cam:=Camera3D.new()
var f:=-1
var args:=OS.get_cmdline_user_args()
var output:=OS.get_environment("TEMP").path_join("courier_"+args[0]+"_"+args[1])
var log_file:FileAccess
var shared:=false
var dt:=1./60
var seen:Dictionary={}
var fail:=false
func _initialize()->void:
	setup.call_deferred()
func setup()->void:
	DirAccess.make_dir_recursive_absolute(output)
	log_file=FileAccess.open(output+"/states.csv",FileAccess.WRITE)
	root.add_child(scene)
	scene.add_child(map)
	map.sun.light_energy=.49
	map.sun.rotation_degrees=Vector3(-45,-132,0)
	map.get_child(0).environment.ambient_light_energy=.52
	for j in 2:
		var c:=Courier.new()
		scene.add_child(c)
		c.build(j==1)
		c.position=Vector3(0,0,32-j*3.02)
		c.yaw=PI*j
		c.rotation.y=c.yaw
		team.append(c)
	scene.add_child(depot)
	depot.setup(team,map)
	scene.add_child(bike)
	bike.setup(depot)
	bike.position=Vector3(5,1,35)
	for j in 2:
		team[j].motion.depot=depot
		team[j].motion.bike=bike
		team[j].motion.role=j
	scene.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=2.63
func _physics_process(_d:float)->bool:
	if team.is_empty():return false
	f+=1
	if f==0:return false
	var a:=team[0]
	var b:=team[1]
	var box:=depot.boxes[1]
	var fridge:=depot.boxes[9]
	var focus:=a.position+Vector3.UP*.98
	var view:=Vector3(-4,.32,0)
	if args[1]=="acting":
		b.position.x=4
		if f==25:a.jump=true
		if f==95:a.lean=.85
		if f==122:a.lean=0
		if f==150:a.fall()
		if f==260:a.lean=-.88
		if f>=82:view=Vector3(-1,.48,-4)
		if f<82:
			focus.y=1.39
			cam.size=3.31
		else:cam.size=2.67
	elif args[1]=="items":
		if f==1:
			b.position.x=4
			box.position=a.position+Vector3(0,.23,-1)
		if f==20 or f==126:depot.grab(0)
		if f==51:a.move=Vector2(0,-1)
		if f==71:a.move=Vector2.ZERO
		if f==82:depot.release(0)
		if f==175:
			a.motion.signal_pose("Toss")
			depot.release(0,true)
		if f>=90:view=Vector3(-3,.76,-3)
		focus.z-=.3
	elif args[1]=="pair":
		if f==1:fridge.position=Vector3(0,.96,30.49)
		if f==20:
			depot.grab(0)
			depot.grab(1)
		if f==66:
			a.move=Vector2(0,-1)
			b.move=Vector2(0,1)
			a.flags=2
			b.flags=2
		if f==133:
			a.move=Vector2.ZERO
			b.move=Vector2.ZERO
		if f==153:depot.release(1)
		if f==179:depot.release(0)
		focus=(a.position+b.position)/2+Vector3.UP
		cam.size=4.3
		if f>=104:view=Vector3(-4,1.3,-1.25)
	elif args[1]=="vehicle":
		if f==1:
			a.position=bike.position+Vector3(-1.49,-.97,0)
			b.position=bike.position+Vector3(1.82,-.97,0)
		if f==18:
			bike.interact(0,KEY_V)
			bike.interact(1,KEY_V)
		if f==71:a.move=Vector2(1,-.1)
		if f==87:a.move=Vector2(-1,-.1)
		if f==102:a.move=Vector2.ZERO
		if f==120:bike.interact(1,KEY_V)
		if f==155:
			b.position=bike.position+Vector3.RIGHT*1.7
			b.flags=2
			bike.interact(1,KEY_V)
		if f==221:bike.interact(0,KEY_V)
		focus=bike.position+Vector3.UP*.8
		cam.size=3.55 if f>40 and f<220 else 4.7
		view=bike.basis*(Vector3(-4,.4,.0) if f<110 else Vector3(2,1,-4))
	for c in team:c.step(dt,map)
	depot.update(dt)
	bike.step(dt)
	for c in team:
		c.animate(dt)
		var m=c.motion
		var key:String=m.tree.get("parameters/Pose/current_state")
		if key!=m.current:fail=true
		seen[key]=1
		var row:=[f,m.role,m.current,key,c.held,c.seat,c.down,c.lean,m.phase]
		for side in ["1","-1"]:
			var h:=c.rig.global_transform*c.rig.get_bone_global_pose(c.rig.find_bone("Hand"+side))
			var p:=h*Vector3(0,.134,0)
			var diff:float=-1
			if c.held>=0:
				var obj:=depot.boxes[c.held]
				var pt:=obj.to_local(p)
				var half:=obj.spec.size*.5
				var local:=obj.to_local(c.position)
				diff=pt.distance_to(Vector3(-int(side)*signf(local.z)*minf(.205,half.x*.85),-minf(half.y*.60,.22),signf(local.z)*half.z))
			if c.seat==0:diff=p.distance_to(bike.handle(int(side)))
			row.append(diff)
		log_file.store_csv_line(PackedStringArray(row))
	cam.position=focus+view
	cam.look_at(focus)
	if int(args[2])>0 and f%int(args[2])==0:RenderingServer.frame_post_draw.connect(capture.bind(f),CONNECT_ONE_SHOT)
	if f>int(args[3]):
		print("POSES ",seen," mismatched ",fail)
		log_file.close()
		quit(int(fail))
	return false
func capture(n:int)->void:
	root.get_texture().get_image().save_png(output+"/%03d.png"%n)