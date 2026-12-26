extends SceneTree

const Explore = preload("res://narrative/chapters/chapter_00/Explore.tscn")
var game: Node3D

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	game = Explore.instantiate()
	root.add_child(game)
	game.mouse_captured = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for frame in 20: await process_frame
	var output := OS.get_environment("POSTAL_CHAPTER_REVIEW_DIR")
	if output.is_empty(): output = "/tmp"
	var shots := [
		["01_bus", Vector2(0, 320), -PI / 2.0],
		["02_forest_road", Vector2(game.region.road_x(270), 270), 0.0],
		["03_shelter", Vector2(game.region.road_x(226), 226), -PI / 2.0],
		["04_creek", Vector2(0, -11), 0.0],
		["05_village", Vector2(game.region.road_x(-225), -225), 0.0],
		["06_post", Vector2(-4, -298), PI / 2.0],
		["16_fallen_tree", Vector2(game.region.road_x(78, game.region.TRAIL_POINTS), 78), 0.0],
		["17_derelict_exterior", Vector2(30, 61), -PI / 2.0],
		["18_derelict_interior", Vector2(38.1, 61), -PI / 2.0],
		["19_anomaly_shelter", Vector2(game.region.road_x(-69), -69), -PI / 2.0],
		["20_village_panorama", Vector2(game.region.road_x(-190), -190), 0.0],
		["24_bridge", Vector2(10, -12), 0.0],
	]
	for shot in shots:
		game.courier.stand_at(game.region.location(shot[1], 0.05))
		game.yaw = shot[2]
		game.pivot.position = game.courier.position + Vector3.UP * 1.35
		game.pivot.rotation.y = game.yaw
		for frame in 30: await process_frame
		await RenderingServer.frame_post_draw
		var path := output.path_join(shot[0] + ".png")
		var error := root.get_texture().get_image().save_png(path)
		print(path, " ", error, " fps=", Engine.get_frames_per_second(), " draw calls=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
