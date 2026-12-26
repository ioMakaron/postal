extends SceneTree

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var scene=load("res://TestGround.tscn").instantiate()
	root.add_child(scene)
	scene.graphics_quality=2
	scene.render_scale=1.0
	scene.play("duo")
	scene.set_process_unhandled_input(false)
	for frame in 20:await physics_frame
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.fov=34.0
	camera.current=true
	var output:=OS.get_environment("POSTAL_REVIEW_DIR")
	if output.is_empty() or not DirAccess.dir_exists_absolute(output):
		push_error("Set POSTAL_REVIEW_DIR")
		quit(1)
		return
	var views:=[
		["front",Vector3(.8,1.08,.90),Vector3(.8,1.05,5.0)],
		["side",Vector3(-3.45,1.12,3.8),Vector3(.55,1.05,5.0)],
		["back",Vector3(.8,1.18,9.3),Vector3(.8,1.05,5.0)],
		["packed",Vector3(-2.2,1.3,9.0),Vector3(.32,1.16,5.0)]
	]
	for view in views:
		if view[0]=="packed":
			var box:Parcel=scene.depot.boxes[1]
			scene.players[0].held=1
			box.grips[0]=Vector3.ZERO
			scene.depot.pack(0,1,0)
			for frame in 30:await physics_frame
		camera.position=view[1]
		camera.look_at(view[2])
		for frame in 4:await process_frame
		await RenderingServer.frame_post_draw
		var path:=output.path_join("postal-stage1-gear-%s-%s.png"%[view[0],RenderingServer.get_current_rendering_method()])
		if root.get_texture().get_image().save_png(path)!=OK:
			push_error("Could not capture "+path)
			quit(1)
			return
		print("REVIEW ",path)
	quit()
