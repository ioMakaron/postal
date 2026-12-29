extends SceneTree
var failures:=0
var s
func check(ok:bool,label:String):
	if not ok:
		push_error(label)
		failures+=1

func _initialize():
	call_deferred("go")

func advance_lines():
	for n in 20:
		if not s.campaign.dialog.is_open():return
		s.campaign.dialog._answer(0)
	check(false,"Conversation loop")

func go():
	s=load("res://TestGround.tscn").instantiate()
	root.add_child(s)
	await physics_frame
	s.start_story()
	s.save_path=OS.get_environment("TEMP").path_join("postal-story-test-%s.dat"%OS.get_process_id())
	var story=s.campaign
	check(is_instance_valid(story.arrival) and story.arrival.wheels.size()==4,"bus mesh")
	check(s.field.has_node("Terminal"),"arrival stop")
	advance_lines()
	for day in range(1,6):
		check(story.run.day==day,"day")
		s.players[0].position=Vector3(-3,0,3.5)
		s.menu("Заказы")
		advance_lines()
		check(s.page=="Заказы","post")
		for i in story.run.orders.size():story.accept(i)
		s.menu("")
		await physics_frame
		check(story.save_game(),"save")
		var saved:float=story.hour
		story.hour+=1
		s.load_world()
		check(story.hour==saved,"load")
		s.menu("Карта")
		await process_frame
		s.menu("")
		if day==5:
			test_events(story)
		var initial:int=s.depot.money
		for i in story.run.orders.size():
			var o:Dictionary=story.run.orders[i]
			var b:Parcel=s.depot.boxes[i]
			check(is_equal_approx(b.mass,o.kg) and b.place==-1,"physical "+o.id)
			var c:Courier=s.players[0]
			c.position=b.position+Vector3.BACK*.45
			c.position.y=0
			c.rotation=Vector3.ZERO
			s.depot.grab(0)
			check(c.held==i,"grab "+o.id)
			c.position=story.sites.positions[i]
			check(story.handoff(),"handoff "+o.id)
			advance_lines()
			check(not story.handoff(),"duplicate")
			check(s.depot.money==initial,"payment before report")
		s.players[0].position=Vector3(-3,0,3.5)
		story.confirm()
		story.dialog._answer(1)
		advance_lines()
		var paid:int=s.depot.money
		check(paid>initial,"settle")
		story.settle()
		check(paid==s.depot.money,"no duplicate payment")
		s.menu("")
		s.players[0].position=Vector3(-4,0,7)
		s.action(0,KEY_Z)
		await physics_frame
		print("Shift ",day," balance ",paid)
	check(story.run.day==6,"free play")
	s.load_world()
	check(story.run.day==6 and s.depot.money==14200,"day six checkpoint")
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(s.save_path+suffix)
	s.free()
	await create_timer(.2).timeout
	print("STORY failures=",failures)
	quit(int(failures>0))

func test_events(story):
	var c:Courier=s.players[0]
	var before:=c.transform
	var bike_pose:Transform3D=s.bike.transform
	var start:float=story.hour
	c.position=Vector3(10,0,-33)
	story.hour=12.1
	story.advance(0)
	check(story.weather.silence,"silent zone")
	story.hour=36.1
	story.advance(0)
	check(not story.weather.silence,"midnight must not replay silence")
	story.hour=21.5
	c.position=Vector3(0,0,105.9)
	story.advance(0)
	var seed_value:int=story.road.layout_seed
	check(story.save_game(),"save during event")
	story.road.layout_seed=0
	s.load_world()
	check(story.road.layout_seed==seed_value and story.road.loop_start==21,"restore schedule")
	var parcel:Parcel=s.depot.boxes[0]
	var ground_pose:=parcel.transform
	for riding in [false,true]:
		c.seat=0 if riding else -1
		var mover:Node3D=s.bike if riding else c
		mover.position=Vector3(0,1,105.9)
		story.road.tracked=false
		story.road.step(s,story.hour)
		mover.position.z=106.2
		story.road.step(s,story.hour)
		check(is_equal_approx(mover.position.z,76.2),"loop forward")
		mover.position.z=75.9
		story.road.step(s,story.hour)
		check(is_equal_approx(mover.position.z,105.9),"loop reverse")
		mover.position.x=6
		story.road.step(s,story.hour)
		mover.position.z=106.2
		story.road.step(s,story.hour)
		check(mover.position.z>106,"exit via verge")
	check(parcel.transform==ground_pose,"unattended parcel")
	c.seat=-1
	c.transform=before
	s.bike.transform=bike_pose
	story.hour=start
	story.road.tracked=false
