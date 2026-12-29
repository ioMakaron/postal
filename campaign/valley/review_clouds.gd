extends SceneTree
func _initialize():call_deferred("run")
func run():
	var v=load("res://campaign/valley/Valley.tscn").instantiate()
	root.add_child(v)
	v.hint.hide()
	v.jump(Vector3(5730,0,3560))
	v.pitch=-.035
	v.distance=6
	var out="res://docs/art/valley_review/weather_v002/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	for i in 5:
		v.heading=[.09,1.9,2.4,.09,.09][i]
		v.effects.select(maxi(0,i-1),true)
		v.update_view()
		for k in 10:await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out+["meadow","day","sunset","night","rain"][i]+".png")
	v.effects.select(0,true)
	v.distance=2
	v.pitch=-.38
	v.update_view()
	for k in 10:await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out+"flowers.png")
	quit()
