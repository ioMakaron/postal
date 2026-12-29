extends SceneTree

var scene
var failures := 0

func _initialize():
	call_deferred("exercise")

func check(ok:bool, message:String):
	if not ok:
		failures+=1
		push_error(message)

func drive(pressed:bool,key:=KEY_W):
	var event:=InputEventKey.new()
	event.physical_keycode=key
	event.keycode=key
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func exercise():
	scene=load("res://TestGround.tscn").instantiate()
	root.add_child(scene)
	await physics_frame
	scene.start_story()
	var story=scene.campaign
	for i in 10:
		if story.dialog.is_open():story.dialog._answer(0)
	var c:Courier=scene.players[0]
	check(c.position.distance_to(Vector3(-3.58,.04,64))<1,"bus exit")
	drive(true,KEY_D)
	for i in 36:await physics_frame
	drive(false,KEY_D)
	drive(true)
	for frame in 1500:
		await physics_frame
		if scene.field.can_order(c.position):break
	drive(false)
	print("Walk from stop ",c.position)
	check(scene.field.can_order(c.position),"stop to depot")
	for day in 4:
		story.run.settle()
		story.run.next_day()
	story.prepare()
	story.hour=21.1
	for riding in [false,true]:
		scene.yaw=0
		c.stand_at(Vector3(0,.1,80))
		if riding:
			scene.bike.transform=Transform3D(Basis.IDENTITY,Vector3(0,.72,80))
			scene.bike.linear_velocity=Vector3.ZERO
			scene.bike.angular_velocity=Vector3.ZERO
			scene.bike.board(c,0)
		var fuel:float=scene.bike.fuel
		drive(true)
		var crossings:=0
		var previous:=80.0
		for frame in 1200:
			await physics_frame
			if riding:
				var yaw_target:float=clampf(scene.bike.position.x*.08,-.24,.24)
				var error:float=yaw_target-scene.bike.rotation.y-scene.bike.angular_velocity.y*.22
				drive(error>.04,KEY_A)
				drive(error<-.04,KEY_D)
			var z:float=scene.bike.position.z if riding else c.position.z
			if z-previous>25:crossings+=1
			previous=z
			if crossings==2:break
		drive(false)
		print("riding=",riding," wraps=",crossings," pos=",c.position)
		check(crossings==2,"two crossings")
		if riding:check(scene.bike.fuel<fuel,"fuel")
	scene.free()
	await create_timer(.2).timeout
	print("ROUTE failures=",failures)
	quit(int(failures>0))
