extends Node3D
## Scene audio uses licensed, replaceable recordings from audio/chapter_00.
const ROOT := "res://audio/chapter_00/"
const MUSIC_LEVEL := -18.0
var steps := AudioStreamPlayer3D.new()
var engine := AudioStreamPlayer3D.new()
var river := AudioStreamPlayer3D.new()
var bus_radio := AudioStreamPlayer3D.new()
var post_radio := AudioStreamPlayer3D.new()
var clock := AudioStreamPlayer3D.new()
var dog := AudioStreamPlayer3D.new()
var village := AudioStreamPlayer3D.new()
var foley := AudioStreamPlayer3D.new()
var bus_detail := AudioStreamPlayer3D.new()
var wind := AudioStreamPlayer.new()
var birds := AudioStreamPlayer.new()
var music := AudioStreamPlayer.new()
var previous_music := AudioStreamPlayer.new()
var interface := AudioStreamPlayer.new()
var paper := AudioStreamPlayer.new()
var cache: Dictionary = {}
var last_step: Dictionary = {}
var rng := RandomNumberGenerator.new()
var distance := 0.0
var music_name := ""
var fade: Tween
var intro_broken := false
var intro_rattled := false
var door_played := false
var dog_timer := 0.0
var was_in_building := false
var in_menu := true
var audio_enabled := DisplayServer.get_name() != "headless"
var last_paper := 0

func clip(name: String, loop := false) -> AudioStream:
	var key := name + ("_loop" if loop else "")
	if cache.has(key): return cache[key]
	for suffix in [".wav", ".ogg", ".mp3"]:
		var path: String = ROOT + name + suffix
		if not ResourceLoader.exists(path): continue
		var track := load(path) as AudioStream
		if track == null: continue
		if loop:
			track = track.duplicate()
			if track is AudioStreamMP3 or track is AudioStreamOggVorbis: track.loop = true
			elif track is AudioStreamWAV:
				track.loop_mode = AudioStreamWAV.LOOP_FORWARD
				track.loop_end = int(track.get_length() * track.mix_rate)
		cache[key] = track
		return track
	return null

func attach_spatial(source: AudioStreamPlayer3D, bus_name: String, level: float, range_m: float, at := Vector3.ZERO) -> void:
	add_child(source)
	source.bus = bus_name
	source.volume_db = level
	source.max_distance = range_m
	source.unit_size = 3.0
	source.position = at

func attach_flat(source: AudioStreamPlayer, bus_name: String, level: float) -> void:
	add_child(source)
	source.bus = bus_name
	source.volume_db = level

func setup(river_position: Vector3, bus_position: Vector3, post_position := Vector3(-14, 1, -298)) -> void:
	rng.randomize()
	attach_spatial(steps, "SFX", -13.0, 15.0)
	attach_spatial(engine, "SFX", -15.0, 45.0, bus_position)
	attach_spatial(river, "Ambience", -8.0, 40.0, river_position)
	attach_spatial(bus_radio, "Radio", -5.0, 18.0, bus_position)
	attach_spatial(bus_detail, "SFX", -17.0, 22.0, bus_position)
	attach_spatial(post_radio, "Radio", -2.0, 8.0, post_position + Vector3(-1.07, 1.26, -2.65))
	attach_spatial(clock, "Ambience", -13.0, 6.5, post_position + Vector3(-1.8, 1.8, 0.6))
	attach_spatial(dog, "Ambience", -23.0, 70.0, post_position + Vector3(44, 1, 25))
	attach_spatial(village, "Ambience", 4.0, 65.0, post_position + Vector3(32, 1, 16))
	attach_spatial(foley, "SFX", -15.0, 12.0)
	attach_flat(wind, "Ambience", -4.0)
	attach_flat(birds, "Ambience", -16.0)
	attach_flat(music, "Music", MUSIC_LEVEL)
	attach_flat(previous_music, "Music", -48.0)
	attach_flat(interface, "UI", -12.0)
	attach_flat(paper, "SFX", -17.0)
	var radio_index := AudioServer.get_bus_index("Radio")
	if radio_index >= 0 and AudioServer.get_bus_effect_count(radio_index) == 0:
		var high_pass := AudioEffectHighPassFilter.new()
		high_pass.cutoff_hz = 420.0
		var low_pass := AudioEffectLowPassFilter.new()
		low_pass.cutoff_hz = 3600.0
		AudioServer.add_bus_effect(radio_index, high_pass)
		AudioServer.add_bus_effect(radio_index, low_pass)
	play(river, "river", true)
	play(wind, "forest_wind", true)
	play(birds, "forest_birds", true)
	if audio_enabled: engine.stream = clip("bus_engine", true)
	play(post_radio, "music_post", true)
	play(clock, "clock", true)
	play(village, "village", true)

func play(source: Node, name: String, loop := false) -> bool:
	if not audio_enabled: return false
	var track := clip(name, loop)
	if track == null: return false
	source.stream = track
	source.play()
	return true

func set_music(name: String, loop := false, level := MUSIC_LEVEL) -> void:
	if not audio_enabled: return
	if music_name == name: return
	var track := clip(name, loop) if not name.is_empty() else null
	if not name.is_empty() and track == null: return
	music_name = name
	if fade and fade.is_valid(): fade.kill()
	previous_music.stop()
	var old := music
	music = previous_music
	previous_music = old
	fade = create_tween().set_parallel(true)
	if previous_music.playing:
		fade.tween_property(previous_music, "volume_db", -48.0, 1.1)
	if track:
		music.stream = track
		music.volume_db = -48.0
		music.play()
		fade.tween_property(music, "volume_db", music_gain(name, level), 1.1)
	fade.chain().tween_callback(previous_music.stop)

func music_gain(name: String, level: float) -> float:
	# Measured decoded RMS from the CC0 source manifest. Relative scene levels
	# remain adjustable with the normal Music bus and settings.
	var rms: float = {"music_menu":-39.95, "music_forest":-28.81, "music_view":-24.58, "music_end":-25.36, "music_anomaly":-26.94}.get(name, -30.0)
	var peak: float = {"music_menu":-20.22, "music_forest":-13.47, "music_view":-2.94, "music_end":-7.08, "music_anomaly":-16.61}.get(name, -6.0)
	return clampf(level - 12.0 - rms, -40.0, minf(18.0, -4.0 - peak))

func menu_sound() -> void:
	in_menu = true
	set_music("music_menu", true)

func start_intro(at: Vector3) -> void:
	in_menu = false
	set_music("")
	intro_broken = false
	intro_rattled = false
	door_played = false
	engine.position = at
	bus_radio.position = at
	bus_detail.position = at
	play(engine, "bus_engine", true)
	play(bus_detail, "bus_old_engine")
	play(bus_radio, "music_radio", true)

func update_intro(t: float, at: Vector3) -> void:
	engine.position = at
	bus_radio.position = at
	bus_detail.position = at
	engine.pitch_scale = 1.0 + sin(t * 0.8) * (0.085 if t > 33 else 0.035)
	if t > 20.0 and not intro_rattled:
		intro_rattled = true
		play(bus_detail, "bus_rattle")
	if t > 38.0 and not intro_broken:
		intro_broken = true
		engine.stop()
		bus_radio.stop()
		play(bus_detail, "bus_failed_short")
		play(bus_radio, "radio_static_short")
	if t > 52.0 and not door_played:
		door_played = true
		play(bus_detail, "bus_door")

func finish_intro() -> void:
	engine.stop()
	bus_radio.stop()
	bus_detail.stop()
	if not door_played: play(bus_detail, "bus_door")
	in_menu = false

func ui_click() -> void:
	play(interface, "ui_click")

func paper_sound() -> void:
	last_paper = 1 - last_paper
	play(paper, "paper_%d" % last_paper)

func item_sound(where: Vector3, cardboard := false) -> void:
	foley.position = where
	foley.pitch_scale = rng.randf_range(0.91, 1.07)
	play(foley, ("parcel_%d" if cardboard else "cloth_%d") % rng.randi_range(0, 2))

func choose_voice(speaker: String) -> AudioStream:
	var key: String = {"Дядя Боря":"voice_borya", "Семеныч":"voice_post", "Герой":"voice_hero", "Тётя Зина":"voice_zina"}.get(speaker, "")
	if key.is_empty(): return null
	if key == "voice_post" and rng.randf() > 0.82: return clip("voice_sigh")
	if key == "voice_zina" and rng.randf() > 0.45:
		var alternate := clip("voice_zina_alt_%d" % rng.randi_range(0, 3))
		if alternate != null: return alternate
	var variant := clip(key + "_%d" % rng.randi_range(0, 3))
	return variant if variant != null else clip(key)

func voice_pitch(speaker: String) -> float:
	var base: float = {"Дядя Боря":0.78, "Семеныч":0.93, "Герой":1.20, "Тётя Зина":1.12}.get(speaker, 1.0)
	return base * rng.randf_range(0.93, 1.07)

func step(dt: float, player: Courier, surface_name: String, indoors: bool) -> void:
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	if not player.is_on_floor() or speed < 0.3:
		distance = 0.0
		return
	distance += speed * dt
	if distance < (0.71 if speed > 5.0 else 0.55): return
	distance = 0.0
	var surface: String = {"Асфальт":"asphalt", "Грунт":"gravel", "Брод":"water", "Река":"water", "Дерево":"wood", "Луг":"grass"}.get(surface_name, "grass")
	if indoors: surface = "wood"
	elif surface == "water" and player.position.y >= RangeMap.WATER_LEVEL: surface = "gravel"
	var number := rng.randi_range(0, 4)
	if number == int(last_step.get(surface, -1)): number = (number + 1) % 5
	last_step[surface] = number
	steps.position = player.position + Vector3.UP * 0.12
	steps.pitch_scale = rng.randf_range(0.92, 1.08)
	play(steps, "step_%s_%d" % [surface, number])

func update_world(dt: float, player: Courier, indoors: bool) -> void:
	var z := player.position.z
	var anomaly := 1.0 - smoothstep(5.0, 24.0, absf(z + 70.0))
	var village_factor := smoothstep(-210.0, -250.0, z)
	var attenuation := -20.0 * anomaly - 16.0 * float(indoors)
	wind.volume_db = lerpf(wind.volume_db, -4.0 + attenuation - village_factor * 8.0, minf(dt * 1.4, 1.0))
	birds.volume_db = lerpf(birds.volume_db, -16.0 + attenuation - village_factor * 8.0, minf(dt * 1.4, 1.0))
	if indoors != was_in_building:
		was_in_building = indoors
		foley.position = player.position
		foley.pitch_scale = 1.0
		play(foley, "creak")
	dog_timer -= dt
	if z < -235.0 and dog_timer <= 0.0:
		dog_timer = rng.randf_range(17.0, 37.0)
		dog.pitch_scale = rng.randf_range(0.92, 1.05)
		play(dog, "dog")

func pause_world(paused: bool) -> void:
	for source in [steps, engine, river, bus_radio, post_radio, clock, dog, village, foley, bus_detail, wind, birds]:
		source.stream_paused = paused

func _exit_tree() -> void:
	if fade and fade.is_valid(): fade.kill()
	for source in [steps, engine, river, bus_radio, post_radio, clock, dog, village, foley, bus_detail, wind, birds, music, previous_music, interface, paper]:
		source.stop()
		source.stream = null
	cache.clear()
