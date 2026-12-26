extends SceneTree

# Run with the graphical renderer at the requested window resolution.
class RouteDriver extends RefCounted:
	var waypoint:=0
	const PATH:=[Vector2(10,-36),Vector2(0,-39)]

	func step(scene)->void:
		var courier:Courier=scene.players[0]
		if waypoint>=PATH.size():
			courier.move=Vector2.ZERO
			return
		var delta:Vector2=PATH[waypoint]-Vector2(courier.position.x,courier.position.z)
		if delta.length()<.58:
			waypoint+=1
			courier.move=Vector2.ZERO
			return
		scene.yaw=atan2(-delta.x,-delta.y)
		courier.yaw=scene.yaw
		courier.move=Vector2(0,-1)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://TestGround.tscn").instantiate()
	root.add_child(scene)
	var requested_quality:=OS.get_environment("POSTAL_GRAPHICS_QUALITY")
	if not requested_quality.is_empty():scene.graphics_quality=clampi(requested_quality.to_int(),0,3)
	scene.render_scale=1.0
	scene.play("duo")
	scene.set_process_unhandled_input(false)
	var travel:=OS.get_environment("POSTAL_BENCH_TRAVEL")=="1"
	var driver:RouteDriver
	# Use the same view in both renderers regardless of mouse movement on startup.
	if travel:
		driver=RouteDriver.new()
		scene.players[0].position=Vector3(10,.12,-7)
		scene.pivot.position=scene.players[0].position+Vector3.UP*1.35
		scene.yaw=0.0
	else:
		var camera:=Camera3D.new()
		root.add_child(camera)
		camera.position=Vector3(3.7,2.9,5.8)
		camera.fov=62
		camera.look_at(Vector3(-8.6,1.7,-4.9))
		camera.current=true
	for frame in 120:
		await process_frame
	if travel:scene.delivery_test=driver
	var frame_times: Array[float] = []
	var origin:Vector3=scene.players[0].position
	var duration:=12000000 if travel else 5000000
	var started := Time.get_ticks_usec()
	var previous := started
	while Time.get_ticks_usec() - started < duration:
		await process_frame
		var now := Time.get_ticks_usec()
		frame_times.append((now - previous) / 1000.0)
		previous = now
	var elapsed := (previous - started) / 1000000.0
	frame_times.sort()
	print("BENCH renderer=", RenderingServer.get_current_rendering_method(), " viewport=", root.size, " quality=", scene.graphics_quality, " scale=", scene.render_scale," travel=",travel)
	print("BENCH frames=", frame_times.size(), " seconds=", elapsed, " fps=", frame_times.size() / elapsed,
		" p95_ms=", frame_times[int((frame_times.size() - 1) * 0.95)])
	print("BENCH draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" static_memory_bytes=", Performance.get_monitor(Performance.MEMORY_STATIC),
		" active_3d_bodies=", Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))
	print("BENCH process_ms=",Performance.get_monitor(Performance.TIME_PROCESS)*1000.0," physics_ms=",Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0)
	if travel:print("BENCH route_start=",origin," route_end=",scene.players[0].position," waypoints=",driver.waypoint)
	await RenderingServer.frame_post_draw
	var output := OS.get_environment("POSTAL_BENCH_SCREENSHOT")
	if not output.is_empty():
		var error := root.get_texture().get_image().save_png(output)
		if error != OK:
			push_error("Screenshot failed: %s" % error_string(error))
			quit(1)
			return
	quit()
