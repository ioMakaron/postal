extends SceneTree

# Fixed-camera screenshots of the running game. Set POSTAL_REVIEW_DIR to an existing directory.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://TestGround.tscn").instantiate()
	root.add_child(scene)
	var requested_quality:=OS.get_environment("POSTAL_GRAPHICS_QUALITY")
	if not requested_quality.is_empty():scene.graphics_quality=clampi(requested_quality.to_int(),0,3)
	scene.render_scale=1.0
	scene.play("duo")
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.fov=62
	camera.current=true
	var output:=OS.get_environment("POSTAL_REVIEW_DIR")
	if output.is_empty() or not DirAccess.dir_exists_absolute(output):
		push_error("Set POSTAL_REVIEW_DIR to an existing directory")
		quit(1)
		return
	for frame in 20:await physics_frame
	var views:=[
		["post",Vector3(3.7,2.9,5.8),Vector3(-8.6,1.7,-4.9)],
		["river",Vector3(-5.4,2.6,-12.1),Vector3(3.4,.4,-23.0)],
		["destination",Vector3(7.7,3.8,-34.0),Vector3(-7.3,1.5,-45.0)],
		["couriers-front",Vector3(.8,1.32,1.6),Vector3(.8,1.02,5.0)],
		["couriers-side",Vector3(-3.7,1.4,5.0),Vector3(.55,1.03,5.0)],
		["couriers-back",Vector3(.8,1.32,8.5),Vector3(.8,1.02,5.0)]
	]
	for view in views:
		camera.position=view[1]
		camera.look_at(view[2])
		for frame in 4:await process_frame
		await RenderingServer.frame_post_draw
		var path:=output.path_join("postal-stage1-%s-%s.png"%[view[0],RenderingServer.get_current_rendering_method()])
		var result:=root.get_texture().get_image().save_png(path)
		if result!=OK:
			push_error("Screenshot failed: %s"%error_string(result))
			quit(1)
			return
		print("REVIEW ",path)
	quit()
