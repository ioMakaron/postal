extends SceneTree
## Run with Godot --headless --script res://campaign/valley/day1/audio/test_audio.gd
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var sound := preload("res://campaign/valley/day1/audio/audio.gd").new()
	root.add_child(sound)
	for key in sound.CUES:
		var src := sound._source(key, false)
		assert(src and not src.loop)
		var item: Array = sound.CUES[key]
		for t in item[0]:
			assert(t + item[1] < src.get_length())
		print(key, " ", src.get_length(), " seconds")
	sound.loop("bus")
	sound.loop("country")
	sound.loop("bike")
	sound.set_speed(14.5)
	for i in 8:
		sound.play_cue("parcel")
	await create_timer(.56).timeout
	assert(sound._mode == "bike")
	assert(sound._beds[sound._active].playing)
	assert(sound._beds[sound._active].pitch_scale > 1.)
	assert(not sound._beds[1-sound._active].playing)
	sound.loop("country")
	sound.play_cue("step")
	sound.silence()
	await process_frame
	for player in sound.get_children():
		assert(not player.playing)
	assert(sound._streams.size() == 9)
	sound.queue_free()
	await create_timer(.25).timeout
	print("Day 1 audio OK, 3 loops / 6 cues / 7 CC0 recordings")
	quit()

