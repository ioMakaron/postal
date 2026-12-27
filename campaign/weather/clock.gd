extends Node
## Driven by the session's saved simulation clock. Events are time windows,
## never triggered on entering a zone, so sleeping does not replay them.
const Nature := preload("res://campaign/weather/nature.gd")
const ZONE := Vector2(10.0, -33.0)
const RADIUS := 35.0
const SILENCE_START := 12.0
var event_start:=SILENCE_START
var event_day:=5
var hours_per_second := 24.0 / 2700.0
var scene: Node
var env: Environment
var sun: DirectionalLight3D
var sky_material := ShaderMaterial.new()
var sounds := {}
var rain := CPUParticles3D.new()
var silence := false
var aurora := 0.0
var _last := -100.0
var _last_day := 0
var _original: Environment
var _world: WorldEnvironment
var _sun_state: Array


func setup(session: Node) -> void:
	scene = session
	_world = scene.field.get_child(0)
	_original = _world.environment
	env = _original.duplicate()
	_world.environment = env
	sun = scene.field.sun
	_sun_state = [sun.light_color, sun.light_energy, sun.rotation]
	sky_material.shader = preload("res://campaign/weather/autumn.gdshader")
	sky_material.set_shader_parameter("panorama", preload("res://environment/textures/evening_sky.hdr"))
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky.sky_material = sky_material
	env.sky_rotation = Vector3.ZERO
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	_make_rain()
	for kind: String in ["wind", "birds", "water", "rain"]:
		var voice := AudioStreamPlayer.new()
		voice.name = kind
		voice.stream = Nature.loop(kind)
		voice.volume_db = -80.0
		add_child(voice)
		voice.play()
		sounds[kind] = voice


func _exit_tree() -> void:
	for voice: AudioStreamPlayer in sounds.values():
		voice.stop()
	if is_instance_valid(_world) and _world.environment == env:
		_world.environment = _original
		if is_instance_valid(sun):
			sun.light_color = _sun_state[0]
			sun.light_energy = _sun_state[1]
			sun.rotation = _sun_state[2]
		if is_instance_valid(scene) and is_instance_valid(scene.field):
			scene.field.rainfall = 0.0
			scene.field.wind = Vector3.ZERO
			scene.field.landscape.grass_material.set_shader_parameter("wind_strength", 0.19)


func _make_rain() -> void:
	var streak := QuadMesh.new()
	streak.size = Vector2(0.012, 0.22)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.albedo_color = Color(0.75, 0.82, 0.92, 0.23)
	streak.material = material
	rain.mesh = streak
	rain.amount = 540
	rain.lifetime = 0.73
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(8, 0.4, 8)
	rain.direction = Vector3(0.08, -1, 0)
	rain.spread = 2.5
	rain.initial_velocity_min = 9.5
	rain.initial_velocity_max = 11.5
	rain.emitting = false
	add_child(rain)


func advance(dt: float, day: int, hour: float) -> void:
	var p: Vector3 = scene.players[0].global_position
	var inside: bool = scene.field.is_inside_post(p)
	var daylight := smoothstep(5.0, 8.0, hour) * (1.0 - smoothstep(17.4, 20.7, hour))
	var shower := 0.0
	var clouds := 0.15
	if day == 3:
		clouds = 0.77
		shower = 0.18 * smoothstep(0.3, 0.8, sin(hour * 2.3))
	elif day == 5:
		clouds = 0.95 - 0.58 * smoothstep(19.0, 21.0, hour)
		shower = smoothstep(9.4, 14.0, hour) * (1.0 - smoothstep(18.7, 20.0, hour))
	elif day == 4:
		clouds = 0.0
	aurora = smoothstep(20.75, 21.5, hour) * (1.0-smoothstep(23.5, 24.0, hour)) if day == 2 else 0.0
	silence = day == event_day and hour >= event_start and hour < event_start + hours_per_second * 60.0 \
		and Vector2(p.x, p.z).distance_squared_to(ZONE) < RADIUS * RADIUS
	var gust := (1.5 + clouds*3.0) * (0.85 + 0.15 * sin(hour * 78.0))
	scene.field.wind = Vector3(gust,0,0.24*gust)
	scene.field.rainfall = shower
	rain.global_position = p + Vector3(-0.4, 7.2, 0.0)
	rain.emitting = shower > 0.015 and not inside
	var nature := 0.0 if silence else (0.19 if inside else 1.0)
	_gain("birds", nature * 0.30 * daylight * (1.0 - shower), dt)
	_gain("water", nature * 0.48 * (1.0 - smoothstep(4, 24, absf(p.z+20))), dt)
	_gain("wind", nature * (0.16 + gust * 0.046), dt)
	_gain("rain", nature * 0.44 * shower, dt)
	# Updating sky uniforms invalidates the reflection cache.
	if day == _last_day and absf(_last - hour) < 0.004:
		return
	_last = hour
	_last_day = day
	scene.field.landscape.grass_material.set_shader_parameter("wind_strength", 0.12 + gust * 0.047)
	var rain_count := maxi(50, roundi(540 * shower / 50.0) * 50)
	if rain.amount != rain_count:
		rain.amount = rain_count
	_light(day, hour, daylight, clouds, shower)


func _gain(kind: String, target: float, dt: float) -> void:
	var voice: AudioStreamPlayer = sounds[kind]
	voice.volume_linear = move_toward(voice.volume_linear, target, dt * 3.5)


func _light(day: int, hour: float, daylight: float, clouds: float, shower: float) -> void:
	var dusk := (1.0 - smoothstep(0.36,1.0, daylight)) * (1.0 - clouds)
	var mist := 0.0
	if day == 2:
		mist = 1.0 - smoothstep(7.0, 10.0, hour)
	if day == 5:
		mist = 0.72 * smoothstep(18.0, 20.7, hour)
	sun.light_color = Color("8ca6db").lerp(Color("fff2de").lerp(Color("ffac69"), dusk), daylight)
	sun.light_energy = lerpf(0.14, 0.87 - clouds*0.57, daylight)
	sun.rotation_degrees = Vector3(-17.0 - 33.0*daylight, 67.0 + (hour-12.0)*15.0, 0)
	env.ambient_light_energy = lerpf(0.29,0.52,daylight)
	env.ambient_light_color = Color("809dc7").lerp(Color("c6cdd0"), daylight)
	env.fog_density = 0.0029 + 0.008 * mist + 0.006 * shower
	env.fog_light_color = Color("293751").lerp(Color("a3acb0"), daylight)
	sky_material.set_shader_parameter("daylight", daylight)
	sky_material.set_shader_parameter("clouds", clouds)
	sky_material.set_shader_parameter("dusk", dusk)
	sky_material.set_shader_parameter("aurora", aurora)
	sky_material.set_shader_parameter("phase", (hour - 21.0)*3.4)
