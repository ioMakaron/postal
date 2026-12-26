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
	var quality := 1
	if OS.has_environment("POSTAL_GRAPHICS_QUALITY"):
		quality = clampi(int(OS.get_environment("POSTAL_GRAPHICS_QUALITY")), 0, 3)
	game.region.apply_graphics_quality(quality)
	print("quality=", quality, " viewport=", root.size, " renderer=", RenderingServer.get_current_rendering_method())
	for point in [Vector2(0, 320), Vector2(game.region.road_x(270), 270), Vector2(0, -11), Vector2(-4, -298)]:
		game.courier.stand_at(game.region.location(point, 0.05))
		game.pivot.position = game.courier.position + Vector3.UP * 1.35
		game.yaw = 0.0
		game.pivot.rotation.y = 0.0
		for i in 45: await RenderingServer.frame_post_draw
		var start := Time.get_ticks_usec()
		var frame_times := PackedFloat64Array()
		var previous := start
		for i in 120:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			frame_times.append((now - previous) / 1000.0)
			previous = now
		frame_times.sort()
		var ms := (Time.get_ticks_usec() - start) / 1000.0
		print("point=", point, " avg_fps=", 120000.0 / ms, " p95_ms=", frame_times[113], " draw_calls=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
