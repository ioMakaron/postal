extends SceneTree
const Focus=preload("res://interaction.gd")
var scene
var ok:=true
var folder:=""

func _initialize()->void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--capture-dir="):folder=arg.trim_prefix("--capture-dir=")
	run.call_deferred()

func expect(value:bool,label:String)->void:
	print(label," ",value)
	if not value:ok=false

func key(code:Key,on:=true)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=on
	root.push_input(event)

func tap(code:Key)->void:
	key(code)
	key(code,false)

func modifier(code:Key,on:bool)->void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=on
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func mouse(button:MouseButton,on:bool)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=on
	root.push_input(e)

func capture(label:String)->void:
	if folder=="":return
	var c:Courier=scene.players[0]
	scene.pivot.position=c.position+Vector3.UP*1.25
	scene.pivot.rotation.y=0
	scene.card.get_parent().gauges.queue_redraw()
	for actor in scene.players:
		actor.reset_physics_interpolation()
		actor.animate(1.0/60)
	for i in 3:await process_frame
	print("capture ",label," ",scene.options(0).label)
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK,label)
	await physics_frame

func run()->void:
	scene=load("res://TestGround.tscn").instantiate()
	root.add_child(scene)
	scene.play("duo")
	scene.set_physics_process(false)
	var c:Courier=scene.players[0]
	var partner:Courier=scene.players[1]
	var bike:Sidecar=scene.bike
	var box:Parcel=scene.depot.boxes[0]
	bike.freeze=true
	bike.position=Vector3(15,.8,39)
	c.position=Vector3(15,0,40.5)
	partner.position=Vector3(20,0,40)
	scene.yaw=0
	for n in 5:await physics_frame
	mouse(MOUSE_BUTTON_LEFT,true)
	scene._physics_process(1.0/60)
	expect(c.flags&4!=0 and c.lean<0,"left balance")
	mouse(MOUSE_BUTTON_LEFT,false)
	mouse(MOUSE_BUTTON_RIGHT,true)
	scene._physics_process(1.0/60)
	expect(c.flags&8!=0 and c.lean>-.02,"right balance")
	scene.menu("Управление")
	mouse(MOUSE_BUTTON_LEFT,true)
	expect(scene.balance_buttons==0,"menu blocks balance")
	scene.menu("")
	mouse(MOUSE_BUTTON_RIGHT,false)
	scene.set_photo_mode(true)
	tap(KEY_E)
	mouse(MOUSE_BUTTON_RIGHT,true)
	expect(c.seat<0 and scene.balance_buttons==0,"photo mode blocks actions")
	scene.set_photo_mode(false)
	await capture("bike")
	tap(KEY_V)
	expect(c.seat<0,"no V binding")
	tap(KEY_E)
	expect(c.seat==0,"E driver")
	tap(KEY_E)
	expect(c.seat==-1,"E exit")
	c.position=Vector3(15,.02,40.5)
	modifier(KEY_CTRL,true)
	tap(KEY_E)
	modifier(KEY_CTRL,false)
	expect(c.seat==2,"sidecar")
	tap(KEY_E)
	c.position=Vector3(15,.02,40.5)
	box.freeze=true
	await physics_frame
	box.position=Vector3(15,.2,40)
	box.reset_physics_interpolation()
	await capture("box")
	box.freeze=false
	await physics_frame
	tap(KEY_E)
	expect(c.held==0,"E box before bike")
	tap(KEY_F)
	expect(box.place==2 and c.held<0,"F load sidecar")
	tap(KEY_F)
	expect(box.place==-1,"F unload sidecar")
	c.position=Vector3(0,.02,15)
	box.position=Vector3(0,.2,14)
	tap(KEY_E)
	tap(KEY_F)
	expect(box.place==0 and c.held<0,"F backpack")
	tap(KEY_G)
	box.position=Vector3(0,.2,14)
	box.linear_velocity=Vector3.ZERO
	await physics_frame
	tap(KEY_F)
	await physics_frame
	expect(box.linear_velocity.z<0,"push")
	box.linear_velocity=Vector3.ZERO
	box.position=Vector3(0,.2,14)
	modifier(KEY_S,true)
	tap(KEY_F)
	modifier(KEY_S,false)
	await physics_frame
	expect(box.linear_velocity.z>0,"pull")
	partner.position=Vector3(0,0,14.25)
	box.position=Vector3(0,.2,12)
	tap(KEY_F)
	expect(partner.force.z<0,"push partner")
	partner.force=Vector3.ZERO
	partner.fall()
	key(KEY_E)
	scene.update_lift(0,.15)
	key(KEY_E,false)
	scene.update_lift(0,.6)
	expect(partner.carried_by<0,"cancel short E")
	key(KEY_E)
	scene.update_lift(0,.22)
	await capture("hold")
	scene.update_lift(0,.28)
	key(KEY_E,false)
	expect(partner.carried_by==0,"hold E to lift")
	tap(KEY_E)
	expect(partner.carried_by==-1 and partner.force.is_zero_approx(),"safe lower")
	partner.down=0
	partner.position=Vector3(0,0,10)
	partner.rotation.y=PI
	box.position=Vector3(0,.2,11)
	tap(KEY_ENTER)
	expect(partner.held==0,"second player Enter")
	tap(KEY_PERIOD)
	expect(box.place==1,"second player period")
	box.locate(-2)
	c.position=Vector3(-3,0,2)
	tap(KEY_E)
	expect(scene.page=="Заказы","orders")
	scene.menu("")
	c.position=Vector3(0,0,13)
	box.locate(-1)
	box.position=Vector3(0,.2,12)
	scene.interact(0,Focus.GRAB,4)
	expect(c.held<0,"reject stale target")
	scene.menu("Управление")
	await capture("settings")
	scene.menu("")
	await process_frame
	scene.active=false
	root.remove_child(scene)
	scene.free()
	await process_frame
	print("TEST controls ",ok)
	quit(0 if ok else 1)
