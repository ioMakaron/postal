extends SceneTree
# Run two headless processes on localhost. The host issues no input for the
# client. Every change of grip below travels through the normal reliable RPC.
var scene
var host:=true
var phase:=0
var since:=0

func _initialize()->void:
	host=not OS.get_cmdline_args().has("--partner")
	run.call_deferred()

func advance()->void:
	phase+=1
	since=scene.tick
	print("stage ",phase," host ",host," kg ",scene.players[1].load_kg)

func run()->void:
	scene=load("res://TestGround.tscn").instantiate()
	root.add_child(scene)
	scene.smoke="host" if host else "client"
	scene.ip.text="127.0.0.1"
	scene.play(scene.smoke)
	scene.smoke=""
	var a:Courier=scene.players[0]
	var b:Courier=scene.players[1]
	var box:Parcel=scene.depot.boxes[9]
	if host:print("STAGE2 READY")
	else:scene.yaw=PI
	for n in 1150:
		await physics_frame
		var age:int=scene.tick-since
		if age>450:break
		match phase:
			0:
				if host and scene.guest and scene.tick>20:
					a.position=Vector3(0,.02,-3.45)
					b.position=Vector3(0,.02,-6.55)
					b.yaw=PI
					b.rotation.y=PI
					scene.use_key(0,KEY_E,true)
					advance()
				elif not host and a.held==9 and scene.depot.nearest(1)==9 and b.position.z< -5.6:
					scene.use_key(1,KEY_E,true)
					advance()
			1:
				if box.grips.size()==2 and absf(b.load_kg-34)<.7 and box.position.y>1.12:
					if not host:scene.use_key(1,KEY_F,true)
					advance()
			2:
				if b.low_grip and b.grip_fraction>.98 and box.position.y<1.11 and age>34:
					if not host:scene.use_key(1,KEY_E,true)
					advance()
			3:
				if b.held==-1 and a.held==9 and box.grips.size()==1 and a.load_kg>=67.9:
					advance()
			4:
				if host and age==35:scene.use_key(0,KEY_E,true)
				if a.held<0 and box.grips.is_empty() and box.position.y<1.02:
					print("TEST shared_load ", "host" if host else "guest"," true")
					if host:
						for frame in 25:await physics_frame
					quit(0)
					return
	print("TEST shared_load false ",host," phase ",phase," helper ",b.position," place ",box.position," grips ",box.grips)
	quit(1)
