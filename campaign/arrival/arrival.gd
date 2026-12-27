extends Node3D
## The bus mesh and four wheels come from 98c7b41e, environment/models/chapter00/bus.glb.
## There is no imported scene dependency on the prologue branch.
const BUS_PATH := "res://campaign/arrival/bus.glb"
const Shelter := preload("res://campaign/arrival/shelter.gd")
const START := Vector3(-3.58, 0.04, 64.0)
const STOP := Vector3(-5.65, 0, 61.65)
var scene
var bus := AnimatableBody3D.new()
var wheels: Array[Node3D] = []
var velocity := 0.0
var waiting := 1.2
var engine := AudioStreamPlayer3D.new()


static func install_shelter(world) -> Node3D:
	var existing: Node3D = world.field.get_node_or_null("Terminal")
	if existing:
		return existing
	var terminal := Shelter.new()
	terminal.name = "Terminal"
	terminal.landscape = world.field.landscape
	terminal.position = STOP
	terminal.rotation.y = PI / 2
	world.field.add_child(terminal)
	return terminal


func _bus_mesh() -> Node3D:
	# Prefer Godot's imported PackedScene in the editor and in exported builds.
	# In a fresh working tree the GLB can also be read before editor import.
	if ResourceLoader.exists(BUS_PATH, "PackedScene"):
		var asset: PackedScene = load(BUS_PATH)
		if asset:
			return asset.instantiate()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_buffer(FileAccess.get_file_as_bytes(BUS_PATH), "", state)
	if err != OK:
		push_error("Bus model failed to load (%d)" % err)
		return null
	return doc.generate_scene(state)


func setup(world) -> void:
	scene = world
	install_shelter(world)
	var actor: Courier = world.players[0]
	actor.yaw = 0.0
	actor.stand_at(START)
	world.yaw = 0.0
	world.pivot.position = START + Vector3.UP * 1.35
	world.pivot.rotation.y = 0
	var model := _bus_mesh()
	if not model:
		bus.free()
		engine.free()
		queue_free()
		return
	bus.position = Vector3(-0.80, 0.031, 60.64)
	bus.rotation.y = PI
	bus.sync_to_physics = false
	add_child(bus)
	bus.add_child(model)
	for wheel: Node in model.find_children("Wheel*", "MeshInstance3D", true, false):
		wheels.append(wheel)
	ShapeKit.hit(bus, Vector3(2.56, 2.94, 8.69), Vector3(0, 1.51, 0))
	ShapeKit.hit(bus, Vector3(0.72, 0.75, 0.90), Vector3(1.64, 0.42, -3.36))
	bus.add_child(engine)
	engine.stream = _diesel()
	engine.unit_size = 5
	engine.max_distance = 48
	engine.volume_db = -14
	engine.play()


func _physics_process(dt: float) -> void:
	if not scene or not scene.active or scene.page != "":
		return
	if waiting > 0.0:
		if scene.campaign and scene.campaign.dialog.is_open():
			return
		waiting -= dt
		return
	var relative: Vector3 = scene.players[0].position - bus.position
	# Let the player cross in front, even if they rush back into the road.
	if relative.z > 0 and relative.z < 6.0 + velocity * 0.5 and absf(relative.x) < 2.1:
		velocity = 0.0
	else:
		velocity = move_toward(velocity, 10.5, dt*1.8)
	var travel := velocity * dt
	engine.pitch_scale = 1.0 + velocity * 0.046
	bus.position.z += travel
	for wheel in wheels:
		wheel.rotate_x(-travel / 0.5)
	if bus.position.z >= 123:
		engine.stop()
		queue_free()


func _diesel() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	var bytes := PackedByteArray()
	var rate := 16000
	bytes.resize(rate * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4815
	var rumble := 0.0
	for i in rate:
		var t := float(i) / rate
		var firing := fmod(t*25.0, 1.0)
		var pulse := exp(-4.2*firing) * (1.0 - exp(-96.0*firing))
		rumble = lerpf(rumble,rng.randf_range(-1,1),0.26)
		var sample := 0.19*sin(TAU*50.0*t) + pulse*(0.55*sin(TAU*97.0*t) + rumble*0.45)
		bytes.encode_s16(i*2, roundi(clampf(sample,-1,1)*32767))
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = rate
	stream.data = bytes
	return stream
