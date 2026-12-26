extends SceneTree

const Chapter = preload("res://narrative/chapters/chapter_00/Chapter.tscn")
var game: Node3D
var good := true
var walking := OS.get_cmdline_user_args().has("walk")
var walk_time := 0.0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, stage: String) -> void:
	print(stage, ": ", condition)
	good = good and condition

func drain_dialogue() -> void:
	for i in 100:
		if not game.dialogue.visible: return
		game.dialogue.advance()
		game.dialogue.advance()
	check(false, "dialogue did not finish")

func walk_to(p: Vector3, limit := 400) -> bool:
	var was_running: bool = game.running
	game.running = false
	for frame in limit:
		var offset: Vector3 = (p - game.courier.position).slide(Vector3.UP)
		if offset.length() < 0.60:
			game.running = was_running
			game.courier.move = Vector2.ZERO
			return true
		game.courier.yaw = atan2(-offset.x, -offset.z)
		game.yaw = game.courier.yaw
		game.courier.move = Vector2(0, -1)
		game.courier.flags = Courier.ASSIST
		await physics_frame
		game.courier.step(1.0 / 60.0, game.region)
		game.story_depot.update(1.0 / 60.0)
		walk_time += 1.0 / 60.0
	game.running = was_running
	print("walk blocked: ", p, " from ", game.courier.position)
	return false

func at(p: Vector3) -> void:
	if walking:
		check(await walk_to(p, 2200), "walk to " + str(p))
	else: game.courier.stand_at(p)
	game.checkpoint = game.courier.position
	for frame in 5: await physics_frame

func run() -> void:
	game = Chapter.instantiate()
	root.add_child(game)
	game.save_file = "/tmp/postal-chapter-test-%d.dat" % OS.get_process_id()
	game.start_new(true)
	game.intro(2.0)
	check(game.cinematic, "intro playing")
	game.finish_intro()
	drain_dialogue()
	check(game.phase == game.Phase.LUGGAGE, "bus dialogue")
	await at(game.story_depot.boxes[0].position - Vector3.FORWARD - Vector3.UP * 0.4)
	game.interact()
	check(game.courier.held == 0, "physical luggage pickup")
	check(game.story_depot.auto_pack(0), "luggage packing")
	game.check_luggage()
	check(game.phase == game.Phase.TRAVEL, "travel")
	# The optional -- walk path drives the same courier through every zone.
	if walking:
		for z in range(310, -291, -10):
			if not await walk_to(game.region.location(Vector2(game.region.road_x(z), z)), 320):
				check(false, "loaded route")
				quit(1)
				return
		await at(game.region.location(Vector2(0, -298)))
	await at(game.region.location(Vector2(-13.0, -298), 0.38))
	game.interact()
	drain_dialogue()
	check(game.phase == game.Phase.POST, "post dialogue")
	game.interact()
	drain_dialogue()
	check(game.phase == game.Phase.DELIVERY and game.story_depot.jobs[0] == 1, "job accepted")
	if walking:
		await at(game.region.location(Vector2(-8.8, -298)))
		await at(game.region.location(Vector2(-7.7, -296.7)))
	else: await at(game.story_depot.boxes[1].position + Vector3(0, -0.5, 1))
	game.interact()
	check(game.courier.held == 1, "parcel pickup")
	check(game.story_depot.auto_pack(0), "parcel packing")
	if walking:
		await at(game.region.location(Vector2(0, -298)))
		await at(game.region.location(Vector2(0, -280)))
		await at(game.region.location(Vector2(10.0, -280)))
		await at(game.region.location(Vector2(10.0, -282)))
	await at(game.story_depot.delivery_destination(0) + Vector3(0, 0.05, 0))
	game.interact()
	drain_dialogue()
	check(game.phase == game.Phase.RETURN and game.story_depot.money > 0 and game.story_depot.receipts.size() == 1, "delivery paid once")
	var amount: int = game.story_depot.money
	game.story_depot.unload(game.story_depot.boxes[1])
	check(game.story_depot.money == amount and game.story_depot.receipts.size() == 1, "duplicate rejected")
	check(not game.read_save().is_empty(), "save valid")
	game.load_chapter()
	check(game.cat and game.phase == game.Phase.RETURN and game.story_depot.money == amount, "load progress")
	if walking:
		await at(game.region.location(Vector2(10.0, -282)))
		await at(game.region.location(Vector2(10.0, -280)))
		await at(game.region.location(Vector2(0, -280)))
		await at(game.region.location(Vector2(0, -298)))
	await at(game.region.location(Vector2(-13.0, -298), 0.38))
	game.interact()
	drain_dialogue()
	check(game.phase == game.Phase.REST, "return to post")
	if walking:
		await at(game.region.location(Vector2(-8.0, -298)))
		await at(game.region.location(Vector2(-8.0, -288)))
		await at(game.region.location(Vector2(-19.0, -288)))
		await at(game.region.location(Vector2(-19.0, -298)))
		await at(game.region.location(Vector2(-23.8, -298.0), 0.2))
	else: await at(game.room_bed() + Vector3(0, 0, 1.1))
	game.interact()
	check(game.phase == game.Phase.COMPLETE, "chapter completed")
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(game.save_file + suffix)
	print("Walk seconds: ", walk_time)
	game.queue_free()
	await process_frame
	await create_timer(0.4).timeout
	print("TEST chapter story ", good)
	quit(0 if good else 1)
