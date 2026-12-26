extends SceneTree

# Run with the graphical renderer at the requested window resolution.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://TestGround.tscn").instantiate()
	root.add_child(scene)
	var requested_quality:=OS.get_environment("POSTAL_GRAPHICS_QUALITY")
	if not requested_quality.is_empty():scene.graphics_quality=clampi(requested_quality.to_int(),0,3)
	scene.render_scale=1.0
	scene.play("duo")
	# Use the same view in both renderers regardless of mouse movement on startup.
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.position=Vector3(3.7,2.9,5.8)
	camera.fov=62
	camera.look_at(Vector3(-8.6,1.7,-4.9))
	camera.current=true
	for frame in 120:
		await process_frame
	var frame_times: Array[float] = []
	var started := Time.get_ticks_usec()
	var previous := started
	while Time.get_ticks_usec() - started < 5000000:
		await process_frame
		var now := Time.get_ticks_usec()
		frame_times.append((now - previous) / 1000.0)
		previous = now
	var elapsed := (previous - started) / 1000000.0
	frame_times.sort()
	print("BENCH renderer=", RenderingServer.get_current_rendering_method(), " viewport=", root.size, " quality=", scene.graphics_quality, " scale=", scene.render_scale)
	print("BENCH frames=", frame_times.size(), " seconds=", elapsed, " fps=", frame_times.size() / elapsed,
		" p95_ms=", frame_times[int((frame_times.size() - 1) * 0.95)])
	print("BENCH draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" static_memory_bytes=", Performance.get_monitor(Performance.MEMORY_STATIC),
		" active_3d_bodies=", Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))
	await RenderingServer.frame_post_draw
	var output := OS.get_environment("POSTAL_BENCH_SCREENSHOT")
	if not output.is_empty():
		var error := root.get_texture().get_image().save_png(output)
		if error != OK:
			push_error("Screenshot failed: %s" % error_string(error))
			quit(1)
			return
	quit()
