extends SceneTree
var d
var capture=false
func _initialize():
	call_deferred("test")

func snap(key):
	if not capture:return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/art/valley_review/day1/"+key+".png")

func finish():
	for n in 30:
		if not d.dialog.is_open():return
		d.dialog._answer(4 if d.tag in ["hire","questions"] and d.dialog.buttons.size()==5 else 0)
	assert(false,"loop")

func press(k):
	var e=InputEventKey.new()
	e.physical_keycode=k
	e.pressed=true
	d._unhandled_input(e)

func go(key):
	d.rider.stand_at(d.loc[key]+Vector3.UP*.12+Vector3.RIGHT*1.5)
	d.view()
	d.interact()

func test():
	capture=DisplayServer.get_name()!="headless"
	if capture:DirAccess.make_dir_recursive_absolute("res://docs/art/valley_review/day1")
	change_scene_to_file("res://TestGround.tscn")
	await scene_changed
	current_scene.menu("Долина")
	assert(current_scene.page=="Долина")
	var launch=current_scene.ui.get_child(0)
	assert(launch.text=="День 1")
	launch.pressed.emit()
	await scene_changed
	d=current_scene
	d.save_path="user://test_valley_shift.cfg"
	print("MENU ",d.name)
	print("LOC ",d.loc)
	d.set_physics_process(false)
	for t in [2.5,6.2,12.8]:
		d.shots.advance(t-d.shots.elapsed)
		await snap("bus"+str(int(t)))
	press(KEY_SPACE)
	await snap("arrival")
	finish()
	d.set_physics_process(true)
	for n in 40:await physics_frame
	var walk_origin=d.rider.position
	var input=InputEventKey.new()
	input.physical_keycode=KEY_W
	input.pressed=true
	Input.parse_input_event(input.duplicate())
	for n in 24:await physics_frame
	input.pressed=false
	Input.parse_input_event(input.duplicate())
	print("WALK ",walk_origin.distance_to(d.rider.position))
	print("FLOOR ",d.rider.is_on_floor(),d.rider.position)
	await snap("walk")
	press(KEY_ESCAPE)
	await snap("pause")
	d.dialog._answer(1)
	press(KEY_M)
	await snap("map")
	press(KEY_M)
	go("stop")
	finish()
	go("post")
	d.shots.advance(2.)
	await snap("post")
	d.end_film()
	for n in 5:d.dialog._answer(0)
	await snap("hire")
	d.dialog._answer(2)
	finish()
	assert(d.stage=="home")
	go("home")
	finish()
	go("garage")
	d.shots.advance(2.)
	await snap("bike")
	d.end_film()
	finish()
	for n in 40:await physics_frame
	print("BIKE ",d.bike.position)
	d.rider.stand_at(d.bike.position+Vector3.LEFT*2)
	press(KEY_V)
	assert(d.rider.seat==0)
	var start=d.bike.position
	input.pressed=true
	Input.parse_input_event(input.duplicate())
	for n in 65:await physics_frame
	input.pressed=false
	Input.parse_input_event(input.duplicate())
	await snap("ride")
	print("DRIVE ",start.distance_to(d.bike.position))
	input.physical_keycode=KEY_CTRL
	input.pressed=true
	Input.parse_input_event(input.duplicate())
	for n in 110:await physics_frame
	input.pressed=false
	Input.parse_input_event(input.duplicate())
	press(KEY_V)
	print("SEAT ",d.rider.seat)
	assert(d.rider.seat<0)
	go("post")
	d.dialog._answer(0)
	d.dialog._answer(0)
	await snap("orders")
	finish()
	assert(d.stage=="deliver")
	await snap("cargo")
	d.save_shift()
	for damage in [false,true]:
		if damage:
			d.save_path="user://test_valley_shift.cfg"
			assert(d.restore_shift())
			d.depot.boxes[1].condition=50
		d.save_path="user://test_valley_report.cfg"
		go("food")
		assert(not d.dialog.is_open())
		for i in [2,0,1]:
			d.selected=i
			d.rider.stand_at(d.bike.position+Vector3.LEFT*2)
			press(KEY_F)
			go(d.DEST[i])
			print("HANDOFF ",d.tag)
			finish()
		assert(d.stage=="report")
		go("post")
		d.dialog._answer(0)
		d.dialog._answer(0)
		if not damage:await snap("receipt")
		finish()
		assert(d.stage=="sleep")
		assert(d.run.balance==(625 if damage else 750))
		assert(d.run.settle()==0)
		assert(d.restore_shift() and d.run.closed and d.run.settle()==0)
		d.shots.advance(2.)
		d.v.effects.select(1,true)
		if not damage:await snap("evening")
		d.end_film()
		go("home")
		d.dialog._answer(0)
		d.dialog._answer(0)
		assert(d.tag=="end")
		d.dialog._answer(1)
		print("PASS ",d.run.balance)
	var path=d.save_path
	d.dialog.dismiss()
	change_scene_to_file("res://campaign/valley/day1/DayOne.tscn")
	set_meta("day1_resume",true)
	node_added.connect(func(node):
		if node.name=="DayOne":node.save_path=path
	)
	await scene_changed
	assert(current_scene.stage=="sleep" and current_scene.run.balance==625)
	for n in 6:await physics_frame
	print("PASS RESUME")
	quit()
