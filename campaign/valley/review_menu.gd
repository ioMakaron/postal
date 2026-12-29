extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var game=load("res://TestGround.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	for i in 8:await RenderingServer.frame_post_draw
	var out="res://docs/art/valley_review/weather_v002/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	root.get_texture().get_image().save_png(out+"menu.png")
	game.menu("Управление")
	for i in 8:await RenderingServer.frame_post_draw
	var selector=game.ui.find_children("*","OptionButton",true,false)[0]
	print("Renderer options ",selector.item_count," selected ",selector.text)
	root.get_texture().get_image().save_png(out+"settings.png")
	if selector.item_count!=game.renderer_options().size():
		quit(1)
		return
	# Exercise the real menu without overwriting player settings.
	game.settings_path="res://.godot/review_filter.cfg"
	var original_scale=game.render_scale
	for i in 4:
		var expected=(game.filter_index+1)%4
		for button in game.ui.find_children("*","Button",true,false):
			if button.text.begins_with("Пиксельный фильтр"):
				button.pressed.emit()
				break
		await RenderingServer.frame_post_draw
		game.filter_index=-1
		game.load_settings()
		if game.filter_index!=expected or not is_equal_approx(game.render_scale,original_scale):
			push_error("Filter persistence failed")
			quit(1)
			return
		print("Saved filter ",game.filter_index," scale ",game.render_scale)
	quit()
