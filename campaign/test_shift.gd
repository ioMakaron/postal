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
	print("STORY failures=",failures)
	quit(int(failures>0))
