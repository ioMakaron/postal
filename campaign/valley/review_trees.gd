extends SceneTree
var v
func _initialize():call_deferred("run")
func shot(id):
	for k in 5:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/art/valley_review/forest_v002/"+id+".png")
	print("SHOT ",id)
func run():
	v=load("res://campaign/valley/Valley.tscn").instantiate()
	root.add_child(v)
	v.hint.hide()
	var key=InputEventKey.new()
	key.physical_keycode=KEY_0
	key.shift_pressed=true
	key.pressed=true
	v._unhandled_input(key)
	assert(Vector2(v.focus.x,v.focus.z).distance_to(v.trees.SCAR)<1.)
	await shot("scar")
	v.jump(v.places[3])
	v.heading=1.
	v.distance=6
	v.pitch=-.085
	await shot("street")
	v.jump(Vector3(5730,0,3560))
	v.heading=1.81
	v.pitch=-.1
	v.distance=5
	await shot("field")
	v.jump(v.places[1])
	var seen={}
	for cell in v.tiles.values():
		for node in cell.get_children():
			if not node is MultiMeshInstance3D:continue
			var id=v.trees.meshes.find_key(node.multimesh.mesh)
			if id==null:continue
			for i in node.multimesh.instance_count:
				var p=cell.position+node.multimesh.get_instance_transform(i).origin
				if not seen.has(id) or p.distance_to(v.places[1])<seen[id].distance_to(v.places[1]):seen[id]=p
	print("MODELS ",seen.keys())
	for id in ["pine","spruce","aspen","larch","pine_wind"]:
		if seen.has(id):
			v.jump(seen[id])
			v.view_lift=3.45
			v.pitch=-.085
			v.distance=16
			v.heading=-1.24 if id in ["pine","aspen"] else .6
			await shot("forest_"+id)
	v.process_mode=Node.PROCESS_MODE_DISABLED
	var env=v.get_node("WorldEnvironment").environment
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("f4e3bf")
	env.fog_enabled=false
	v.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	v.camera.size=13.7
	var dummy=Node3D.new()
	root.add_child(dummy)
	dummy.position=Vector3(6000,1800,4000)
	v.camera.position=dummy.position+Vector3(0,5.75,28)
	v.camera.rotation=Vector3.ZERO
	var panels=[["pine_young","pine","pine_wind"],["spruce","spruce_young","larch"],["autumn_tree","aspen","rowan","apple"],["oak_bare","elm_bare","willow_bare"],["apple_bare","rowan_bare","aspen_bare"],["pine_burnt","birch_burnt","spruce_burnt","hollow_burnt"],["oak_burnt","split_burnt","orchard_burnt","snag_burnt"]]
	for k in panels.size():
		var ids=panels[k]
		var width=0.
		for id in ids:width+=v.trees.meshes[id].get_aabb().size.x+.65
		v.camera.size=maxf(13.7,width*.59)
		var x=-width*.5
		for id in ids:
			var obj=MeshInstance3D.new()
			obj.mesh=v.trees.meshes[id]
			var box=obj.mesh.get_aabb()
			dummy.add_child(obj)
			obj.position.x=x+.325-box.position.x
			x+=box.size.x+.65
		await shot("set"+str(k))
		for node in dummy.get_children():node.rotation.y=.72
		await shot("angle"+str(k))
		for node in dummy.get_children():node.free()
	quit()
