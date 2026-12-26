extends SceneTree

const Chapter = preload("res://narrative/chapters/chapter_00/Chapter.tscn")
var game: Node3D
var good := true

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	print(label, ": ", condition)
	good = good and condition

func peak_for(bus_name: String, seconds: float) -> float:
	var index := AudioServer.get_bus_index(bus_name)
	var peak := -120.0
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < deadline:
		await process_frame
		peak = maxf(peak, AudioServer.get_bus_peak_volume_left_db(index, 0))
	print(bus_name, " measured peak dBFS=", peak)
	return peak

func run() -> void:
	game = Chapter.instantiate()
	root.add_child(game)
	game.save_file = "/tmp/postal-audio-test-%d.dat" % OS.get_process_id()
	for name in ["Master", "Music", "Ambience", "SFX", "Dialogue", "UI", "Radio"]:
		var bus := AudioServer.get_bus_index(name)
		check(bus >= 0, name + " bus")
		if bus >= 0: AudioServer.set_bus_volume_db(bus, 0.0)
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://audio/chapter_00/sources.json"))
	var count := 0
	for item in manifest.values():
		for file in item.files:
			var stream := load("res://audio/chapter_00/" + file.file) as AudioStream
			if stream != null and stream.get_length() > 0.04: count += 1
	check(count == 75, "all 75 recorded assets decode in Godot")
	check(game.effects.music.playing, "menu score active")
	check((await peak_for("Music", 2.5)) > -75.0, "menu audio signal")
	game.start_new(false)
	check(game.effects.engine.playing and game.effects.bus_radio.playing, "intro bus motor and radio")
	game.cinema_time = 25.0
	game.intro(0.0)
	check((await peak_for("Radio", 2.0)) > -80.0, "radio signal inside moving bus")
	game.cinema_time = 39.0
	game.intro(0.0)
	check(not game.effects.engine.playing and game.effects.bus_detail.playing, "failed start replaces running motor")
	game.finish_intro()
	check(not game.effects.engine.playing, "motor stopped after intro")
	check((await peak_for("Dialogue", 1.7)) > -75.0, "recorded pseudo-voice signal")
	for i in 100:
		if not game.dialogue.visible: break
		game.dialogue.advance()
		game.dialogue.advance()
	check(game.phase == game.Phase.LUGGAGE, "dialogue and game state preserved")
	game.running = false
	game.courier.stand_at(game.region.location(Vector2(0, -20), 0.08))
	game.pivot.position = game.courier.position + Vector3.UP * 1.35
	check(game.effects.river.playing, "spatial river loop")
	check((await peak_for("Ambience", 1.2)) > -75.0, "ambient audio signal")
	game.courier.stand_at(game.region.location(Vector2(0, 318), 0.08))
	game.pivot.position = game.courier.position + Vector3.UP * 1.35
	game.effects.steps.stop()
	for frame in 36:
		await physics_frame
		game.courier.move = Vector2(0,-1)
		game.courier.yaw = 0.0
		game.courier.step(1.0 / 60.0, game.region)
		game.effects.step(1.0 / 60.0, game.courier, game.region.surface(game.courier.position), false)
	check(game.effects.steps.stream != null and game.effects.steps.stream.resource_path.contains("step_asphalt"), "real courier motion triggers asphalt sample")
	for surface in ["asphalt", "gravel", "grass", "wood", "water"]:
		var ids: Dictionary = {}
		for i in 5:
			var stream: AudioStream = game.effects.clip("step_%s_%d" % [surface, i])
			if stream: ids[stream.get_instance_id()] = true
		check(ids.size() == 5, surface + " distinct recordings")
	for name in ["music_forest", "music_anomaly", "music_view", "music_end"]:
		game.effects.set_music(name)
		check(game.effects.music.playing and game.effects.music.stream.get_length() > 20, name + " plays")
		await create_timer(0.5).timeout
	game.effects.ui_click()
	check(game.effects.interface.playing, "recorded interface click")
	check((await peak_for("UI",0.3)) > -85.0, "UI signal")
	game.effects.paper_sound()
	check(game.effects.paper.playing, "recorded document foley")
	game.effects.item_sound(game.courier.position)
	check(game.effects.foley.playing, "recorded bag foley")
	game.effects.item_sound(game.courier.position, true)
	check(game.effects.foley.playing and game.effects.foley.stream.resource_path.contains("parcel_"), "recorded cardboard handling")
	check(game.effects.post_radio.playing and game.effects.clock.playing, "spatial post radio and clock")
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(game.save_file + suffix)
	game.queue_free()
	await process_frame
	await create_timer(0.4).timeout
	print("TEST chapter audio ", good)
	quit(0 if good else 1)
