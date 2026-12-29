extends SceneTree
# Inspect world texels directly. Do not use the optional screen-space pixel filter.
func _initialize():call_deferred("run")
func run():
	var v=load("res://campaign/valley/Valley.tscn").instantiate()
	root.add_child(v)
	v.hint.hide()
	for effect in v.effects.get_children():
		if effect is ColorRect:effect.hide()
	root.scaling_3d_scale=1.
	v.jump(v.bridges[1].position+Vector3(-7.,0,-18.))
	v.heading=-.12
	v.distance=4.
	v.pitch=-.35
	v.update_view()
	for i in 12:await RenderingServer.frame_post_draw
	var out="res://docs/art/valley_review/weather_v002/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var result=root.get_texture().get_image().save_png(out+"water.png")
	print("Valley water, scale ",root.scaling_3d_scale,", screen filter disabled, ",error_string(result))
	quit(result)
