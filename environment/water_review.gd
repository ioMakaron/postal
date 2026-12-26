extends SceneTree

class FordDriver extends RefCounted:
	func step(scene)->void:
		scene.players[0].move=Vector2(0,-1)
		scene.players[1].move=Vector2(0,-1)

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
	scene.players[0].position=Vector3(-.9,-.68,-17.5)
	scene.players[1].position=Vector3(.8,-.68,-18.0)
	scene.delivery_test=FordDriver.new()
	for frame in 45:await physics_frame
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.fov=52
	camera.current=true
	var target:Vector3=(scene.players[0].position+scene.players[1].position)*.5
	camera.position=target+Vector3(3.5,2.4,-3.6)
	camera.look_at(target+Vector3.UP*.65)
	for frame in 3:await process_frame
	await RenderingServer.frame_post_draw
	var output:=OS.get_environment("POSTAL_REVIEW_DIR")
	var path:=output.path_join("postal-stage1-water-motion-%s.png"%RenderingServer.get_current_rendering_method())
	var active:int=scene.field.landscape.water_effects.active_count()
	print("WATER REVIEW active=",active," pos=",target)
	var result:=root.get_texture().get_image().save_png(path)
	quit(0 if result==OK and active>0 else 1)
