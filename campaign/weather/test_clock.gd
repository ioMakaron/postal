extends SceneTree

const Clock := preload("res://campaign/weather/clock.gd")
var failures := 0


class Session extends Node3D:
	var field := RangeMap.new()
	var players := [Node3D.new()]


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var scene := Session.new()
	root.add_child(scene)
	scene.add_child(scene.field)
	scene.field.configure_world_light()
	var original: Environment = scene.field.get_child(0).environment
	scene.add_child(scene.players[0])
	scene.players[0].position = Vector3(10,0,-20)
	var motor := AudioStreamPlayer.new()
	scene.add_child(motor)
	motor.volume_db = -7.0
	var clock := Clock.new()
	scene.add_child(clock)
	var start := Time.get_ticks_msec()
	clock.setup(scene)
	print("Weather setup ms: ", Time.get_ticks_msec() - start)
	await create_timer(0.15).timeout
	for day in range(1,5):
		clock.advance(1,day,12.1)
		check(not clock.silence and clock.sounds.wind.volume_linear > 0.0, "Early silence")
		clock.advance(1,day,22)
		check((clock.aurora > 0) == (day == 2), "Wrong aurora")
	var night := scene.field.sun.light_energy
	clock.advance(1,4,12)
	check(scene.field.sun.light_energy > night and scene.field.rainfall == 0, "Sun")
	clock.advance(1,5,11.99)
	check(clock.sounds.water.volume_linear > 0, "Expected river")
	clock.advance(1,5,12)
	check(clock.silence and scene.field.rainfall > 0.0 and clock.rain.emitting, "Weather during silence")
	for voice in clock.sounds.values():
		check(voice.playing and voice.volume_linear < 0.001, "Nature not muted")
	check(motor.volume_db == -7.0, "Other channels changed")
	scene.players[0].position = Vector3(10,0,6)
	clock.advance(1,5,12.15)
	check(not clock.silence and clock.sounds.rain.volume_linear > 0, "Leaving zone")
	scene.players[0].position = Vector3(10,0,-33)
	clock.advance(1,5,12.0+59.9*24/2700)
	check(clock.silence, "Reentering while active")
	clock.advance(1,5,12.0+60.1*24/2700)
	check(not clock.silence and clock.sounds.wind.volume_linear > 0, "Minute elapsed")
	clock.advance(1,5,14)
	check(scene.field.rainfall > 0.9, "Heavy rain")
	clock.advance(1,5,21)
	check(scene.field.rainfall == 0 and clock.env.fog_density > 0.005, "Evening fog")
	clock.advance(1,6,12)
	check(not clock.silence, "Event replays")
	if DisplayServer.get_name() != "headless" and "--preview" in OS.get_cmdline_user_args():
		var camera := Camera3D.new()
		scene.add_child(camera)
		camera.position = Vector3(10, 2, -28)
		camera.rotation.x = 0.18
		for frame in [[2, 22.0], [4, 12.0], [5, 14.0]]:
			clock.advance(1.0, frame[0], frame[1])
			for step in 6:
				await RenderingServer.frame_post_draw
			var path := OS.get_environment("POSTAL_WEATHER_DIR").path_join("day%d.png" % frame[0])
			check(root.get_texture().get_image().save_png(path) == OK, "Capture")
	clock.free()
	check(scene.field.get_child(0).environment == original, "Environment not restored")
	scene.free()
	await create_timer(0.12).timeout
	print("Campaign weather failures: ", failures)
	quit(int(failures != 0))


