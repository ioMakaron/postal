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
	var prefix:=OS.get_environment("POSTAL_REVIEW_PREFIX")
	if prefix.is_empty():prefix="postal-stage1"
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
		["couriers-back",Vector3(.8,1.32,8.5),Vector3(.8,1.02,5.0)],
		["post-detail",Vector3(-5.4,2.4,1.3),Vector3(-12.4,1.8,-4.8)],
		["water-detail",Vector3(-2.2,1.85,-13.75),Vector3(10.3,1.0,-22.3)],
		["interior",Vector3(-15.9,1.92,-3.65),Vector3(-11.7,1.42,-4.8)],
		["interior-counter",Vector3(-12.6,1.9,-6.8),Vector3(-15.9,1.45,-2.5)],
		["hero",Vector3(-5.4,2.05,3.8),Vector3(-12.2,1.65,-4.8)]
	]
	for view in views:
		if view[0]=="hero":
			scene.players[0].position=Vector3(-8.5,.06,.10)
			scene.players[1].position=Vector3(-6.9,.06,-.6)
			scene.players[1].yaw=0.5
			for frame in 20:await physics_frame
		camera.position=view[1]
		camera.look_at(view[2])
		for frame in 4:await process_frame
		await RenderingServer.frame_post_draw
		var path:=output.path_join("%s-%s-%s.png"%[prefix,view[0],RenderingServer.get_current_rendering_method()])
		var result:=root.get_texture().get_image().save_png(path)
		if result!=OK:
			push_error("Screenshot failed: %s"%error_string(result))
			quit(1)
			return
		print("REVIEW ",path)
	quit()
