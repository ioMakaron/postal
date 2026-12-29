extends Node3D
## Standalone art viewer only. The campaign keeps its own clock and weather events.
const LABELS=["Ясный день","Закат","Сумерки","Дождь"]
const MODES=[Vector3.ZERO,Vector3.RIGHT,Vector3.UP,Vector3.BACK]
var field=preload("res://campaign/valley/weather_field.gd").new()
var mode=0
var blend=Vector3.ZERO
var transition:Tween
var world
var environment:Environment
var sun:DirectionalLight3D
var materials:Array[ShaderMaterial]=[]
var fog=.00073
var rain:CPUParticles3D
var lamps:Array[OmniLight3D]=[]
var house_material=ShaderMaterial.new()
var wind_material=ShaderMaterial.new()

var timber=ShaderMaterial.new()
var steel=ShaderMaterial.new()

func set_tiles(mat:ShaderMaterial,metal=false):
	mat.set_shader_parameter("boards",preload("res://campaign/valley/pixels/boards.png"))
	mat.set_shader_parameter("tin",preload("res://campaign/valley/pixels/tin.png"))
	mat.set_shader_parameter("blue",preload("res://campaign/valley/pixels/blue.png"))
	mat.set_shader_parameter("red",preload("res://campaign/valley/pixels/red.png"))
	mat.set_shader_parameter("roof",preload("res://campaign/valley/pixels/roof.png"))
	mat.set_shader_parameter("ivory",preload("res://campaign/valley/pixels/ivory.png"))
	mat.set_shader_parameter("metal",metal)

func setup(v,ground:ShaderMaterial,water:ShaderMaterial):
	world=v
	var screen=preload("res://campaign/valley/pixel_filter.gd").new()
	add_child(screen)
	var settings=ConfigFile.new()
	if settings.load("user://graphics_settings.cfg")==OK:
		screen.configure(screen.read_index(settings))
		var scale_value=settings.get_value("graphics","scale",1.0)
		if scale_value is float and is_finite(scale_value):
			get_viewport().scaling_3d_scale=clampf(scale_value,.65,1.)
	ground.set_shader_parameter("cumulus",preload("res://campaign/valley/cumulus.res"))
	environment=v.get_node("WorldEnvironment").environment
	sun=v.get_node("Sun")
	environment.sky_rotation=Vector3.ZERO
	environment.sky.radiance_size=Sky.RADIANCE_SIZE_64
	environment.sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	environment.sky.sky_material=environment.sky.sky_material.duplicate()
	house_material.shader=preload("res://campaign/valley/windows.gdshader")
	wind_material.shader=preload("res://campaign/valley/wind.gdshader")
	timber.shader=house_material.shader
	steel.shader=house_material.shader
	set_tiles(house_material)
	house_material.set_shader_parameter("house",true)
	set_tiles(timber)
	set_tiles(steel,true)
	wind_material.set_shader_parameter("canopy",preload("res://campaign/valley/pixels/canopy.png"))
	wind_material.set_shader_parameter("needles",preload("res://campaign/valley/pixels/needles.png"))
	wind_material.set_shader_parameter("birch",preload("res://campaign/valley/pixels/birch.png"))
	wind_material.set_shader_parameter("bark",preload("res://campaign/valley/pixels/bark.png"))
	ground.set_shader_parameter("litter",preload("res://campaign/valley/pixels/litter_patch.png"))
	ground.set_shader_parameter("flowers",preload("res://campaign/valley/pixels/flowers.png"))
	ground.set_shader_parameter("straw",preload("res://campaign/valley/pixels/straw.png"))
	ground.set_shader_parameter("tracks",preload("res://campaign/valley/pixels/tracks.png"))
	ground.set_shader_parameter("mud",preload("res://campaign/valley/pixels/mud.png"))
	for id in ["rail","logs","pole","windfall","signpost"]:v.detail.pieces[id].surface_set_material(0,timber)
	for i in 6:v.resources["home%d"%i].surface_set_material(0,house_material)
	v.resources["brush"].surface_set_material(0,wind_material)
	materials=[environment.sky.sky_material,ground,water]
	# Reuse the campaign rain emitter without running the story clock or its audio.
	var climate=preload("res://campaign/weather/clock.gd").new()
	climate._make_rain()
	rain=climate.rain
	climate.remove_child(rain)
	climate.free()
	add_child(rain)
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.preprocess=.68
	for i in 3:
		var lamp=OmniLight3D.new()
		lamp.light_color=Color("ffb260")
		lamp.omni_range=6.4
		lamp.omni_attenuation=1.3
		lamp.shadow_enabled=false
		add_child(lamp)
		lamps.append(lamp)
	apply(blend)

func select(index:int,instant=false):
	if transition:transition.kill()
	mode=posmod(index,MODES.size())
	if instant:
		field.settle(MODES[mode])
		apply(MODES[mode])
	else:
		transition=create_tween()
		transition.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		transition.tween_method(apply,blend,MODES[mode],2.2)

func apply(m:Vector3):
	blend=m
	var day=1.-m.x-m.y-m.z
	var glow=m.x*.48+m.y+m.z*.32
	sun.rotation_degrees=Vector3(-29.*day-9.*m.x-14.*m.y-35.*m.z,-38.-24.*m.x,0)
	sun.light_energy=.61*day+.62*m.x+.19*m.y+.14*m.z
	sun.light_color=Color("ffe1af").lerp(Color("ff9c54"),m.x).lerp(Color("80a9e3"),m.y).lerp(Color("c3d6e0"),m.z)
	environment.ambient_light_color=Color("b1c6e1").lerp(Color("bc9cc0"),m.x).lerp(Color("7896d2"),m.y).lerp(Color("a0b7c1"),m.z)
	environment.ambient_light_energy=.55*day+.48*m.x+.25*m.y+.46*m.z
	environment.fog_light_color=Color("a7bdd3").lerp(Color("ef9a73"),m.x).lerp(Color("5971a0"),m.y).lerp(Color("859ba4"),m.z)
	environment.fog_light_energy=.77*day+.69*m.x+.37*m.y+.65*m.z
	environment.fog_sun_scatter=.13+.33*m.x-.1*m.z
	environment.adjustment_saturation=1.01+.045*m.x-.18*m.z
	fog=.00074*day+.00104*m.x+.0011*m.y+.00175*m.z
	for mat in materials:mat.set_shader_parameter("weather",m)
	house_material.set_shader_parameter("glow",glow)
	for lamp in lamps:lamp.light_energy=glow*2.15

func _process(_dt):
	if not is_instance_valid(world):return
	field.advance(_dt,blend)
	RenderingServer.global_shader_parameter_set("valley_wind",Vector4(field.low.x,field.low.y,field.velocity.x,field.velocity.y))
	var sky=environment.sky.sky_material
	sky.set_shader_parameter("sky_grid",get_viewport().get_visible_rect().size / 2.)
	sky.set_shader_parameter("drift",Vector4(field.middle.x,field.middle.y,field.high.x,field.high.y))
	sky.set_shader_parameter("formation",Vector2(field.growth,field.humidity))
	var light=sun.global_basis.z
	materials[1].set_shader_parameter("cloud_light",Vector3(light.x/maxf(light.y,.14),light.z/maxf(light.y,.14),field.growth))
	world.trees.wind(field.gust)
	world.birches.material.set_shader_parameter("gust",field.gust)
	wind_material.set_shader_parameter("gust",field.gust)
	rain.direction=Vector3(field.velocity.x*.023,-1,field.velocity.y*.023).normalized()
	var cam=world.camera
	var p=cam.global_position
	rain.emitting=field.rain>.065 and not world.chart.visible and world.distance<55
	rain.visible=rain.emitting
	if rain.emitting:
		rain.global_position=p-cam.global_basis.z*5.+Vector3.UP*5.2
	var near=[]
	if not world.chart.visible and lamps[0].light_energy>.01 and world.distance<70:
		for i in 9:
			if p.distance_squared_to(world.places[i])>50000:continue
			for lot in world.network.lots[i]:
				var door=Vector3(lot[0],0,lot[1])+Vector3(.96,2.4,4.35).rotated(Vector3.UP,lot[2])
				door.y+=world.elevation(door)
				if p.distance_squared_to(door)<900:near.append(door)
		var post=world.places[0]+Vector3(-4.5,3.2,-12.6)
		if p.distance_squared_to(post)<1200:near.append(post)
		near.sort_custom(func(a,b):return p.distance_squared_to(a)<p.distance_squared_to(b))
	for i in lamps.size():
		lamps[i].visible=i<near.size()
		if i<near.size():lamps[i].position=near[i]
