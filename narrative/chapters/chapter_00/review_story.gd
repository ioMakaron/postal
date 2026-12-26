extends SceneTree

const Chapter = preload("res://narrative/chapters/chapter_00/Chapter.tscn")
var game: Node3D
var output: String

func _initialize() -> void:
	run.call_deferred()

func capture(name: String) -> void:
	for frame in 24: await process_frame
	await RenderingServer.frame_post_draw
	var path := output.path_join(name + ".png")
	print(path, " ", root.get_texture().get_image().save_png(path))

func drain() -> void:
	for i in 100:
		if not game.dialogue.visible: return
		game.dialogue.advance()
		game.dialogue.advance()

func move(p: Vector3, yaw: float) -> void:
	game.courier.stand_at(p)
	game.yaw = yaw
	game.pivot.position = p + Vector3.UP * 1.35
	game.pivot.rotation.y = yaw

func run() -> void:
	output = OS.get_environment("POSTAL_CHAPTER_REVIEW_DIR")
	if output.is_empty(): output = "/tmp"
	game = Chapter.instantiate()
	root.add_child(game)
	game.save_file = "/tmp/postal-review-story-%d.dat" % OS.get_process_id()
	await capture("07_menu")
	game.start_new(false)
	game.cinema_time = 17.0
	game.intro(0.0)
	await capture("08_intro_bus")
	game.cinema_time = 23.0
	game.intro(0.0)
	await capture("09_bus_interior")
	game.cinema_time = 27.0
	game.intro(0.0)
	await capture("21_job_notice")
	game.finish_intro()
	game.dialogue.advance()
	await capture("10_driver_dialogue")
	drain()
	game.mouse_captured = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await capture("11_gameplay_hud")
	game.show_map()
	await capture("22_route_map")
	game.resume_game()
	game.phase = game.Phase.TRAVEL
	move(game.region.location(Vector2(-12.9, -298), 0.39), PI / 2.0)
	game.interact()
	game.dialogue.advance()
	await capture("12_post_dialogue")
	drain()
	game.interact()
	drain()
	game.mouse_captured = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	move(game.story_depot.boxes[1].position + Vector3(0, -0.5, 1), 0.0)
	game.interact()
	game.story_depot.auto_pack(0)
	move(game.region.location(Vector2(15, -282), 0.05), -PI / 2.0)
	await capture("13_recipient")
	move(game.region.location(game.region.ROOM + Vector2(1.0, 0), 0.20), PI / 2.0)
	await capture("14_service_room")
	move(game.region.location(game.region.GARAGE + Vector2(1.0, 0), 0.20), PI / 2.0)
	await capture("23_garage")
	game.phase = game.Phase.COMPLETE
	game.show_ending()
	await capture("15_completion")
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(game.save_file + suffix)
	quit()
