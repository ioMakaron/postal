extends Node3D

## Collider fixtures only. No shipping geometry or user save data.
const Rig := preload("res://campaign/camera/rig.gd")
const Session := preload("res://TestGround.tscn")
const Shape := preload("res://shape.gd")
const NAMES := ["Коридор", "Низкий потолок", "Косяк", "Внутренний угол",
	"Внешний угол", "Ступени", "Тесная комната", "Группа стволов", "Гараж", "Открытое поле"]
const STEP := 16.0
const FRAMES := 90
var world
var rig := Rig.new()
var frame := 0
var measured := 0
var started := false
var failures := 0
var label := Label.new()
var closest := INF
var case_index := 0
var auto := DisplayServer.get_name() == "headless"

func base(i: int) -> Vector3:
	return Vector3((i-5)*STEP, 25, 0)

func fixture(i: int, center: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	add_child(wall)
	wall.position = base(i) + center
	var collider := Shape.hit(wall, size)
	if not auto:
		var outline := MeshInstance3D.new()
		outline.mesh = collider.shape.get_debug_mesh()
		wall.add_child(outline)

func _ready() -> void:
	world = Session.instantiate()
	add_child(world)
	world.set_physics_process(false)
	world.set_process_unhandled_input(false)
	world.field.visible = true
	world.panel.hide()
	world.bike.freeze = true
	world.enable_guest(true)
	world.arm.rotation.x = 0
	world.cam.fov = 84
	world.cam.current = true
	rig.setup(world)
	for i in NAMES.size():
		fixture(i, Vector3(0,-.05,0), Vector3(12,.1,12))
	for side in [-1,1]:
		fixture(0, Vector3(side*.78,1.5,0), Vector3(.15,3,9))
		fixture(8, Vector3(side*1.7,1.65,0), Vector3(.15,3.3,6))
	fixture(1,Vector3(0,2.25,0),Vector3(7,.12,7))
	fixture(2,Vector3(.84,1.25,1.6),Vector3(.93,2.5,.1))
	fixture(3,Vector3(0,1.5,1.5),Vector3(6,3,.12))
	fixture(3,Vector3(-1.6,1.5,0),Vector3(.12,3,6))
	fixture(4,Vector3(1.5,1.5,1.5),Vector3(1.5,3,1.5))
	for n in 11:
		fixture(5,Vector3(0,.09*(n+1),1+n*.34),Vector3(3,.18*(n+1),.34))
	fixture(6,Vector3(0,1.2,2),Vector3(4,2.4,.15))
	fixture(6,Vector3(.4,.52,1.15),Vector3(1.4,1.04,.7))
	fixture(6,Vector3(-1,1.1,-.7),Vector3(.54,2.2,1.3))
	for n in 9:
		var angle := TAU*n/9
		fixture(7,Vector3(sin(angle)*2,2,cos(angle)*2),Vector3(.3,4,.3))
	fixture(8,Vector3(0,3.3,0),Vector3(3.5,.12,6))
	fixture(8,Vector3(0,1.65,3),Vector3(3.5,3.3,.12))
	add_child(label)
	label.position = Vector2(20,20)
	label.add_theme_font_size_override("font_size",22)
	label.add_theme_constant_override("outline_size",5)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and event.keycode in [KEY_LEFT,KEY_RIGHT]:
		case_index = posmod(case_index + (1 if event.keycode == KEY_RIGHT else -1), NAMES.size())
		frame = 0

func _physics_process(dt: float) -> void:
	if started:
		_check_real_lens()
	if auto and case_index >= NAMES.size():
		print("CAMERA samples=", FRAMES*NAMES.size()," real=",measured," failures=",failures)
		set_physics_process(false)
		get_tree().quit(int(failures>0))
		return
	started = true
	var phase := float(frame % FRAMES)/FRAMES
	var pos := base(case_index)
	var c: Courier = world.players[0]
	var ride := case_index == 8
	world.players[1].position = pos + Vector3(-.55,0,-1.6)
	world.bike.position = pos + (Vector3(.39,.84,.2) if ride else Vector3(5,.84,0))
	c.seat = 0 if ride else -1
	c.position = pos + (Vector3(0,.78,0) if ride else Vector3(0,0,sin(phase*TAU)*.25))
	c.animate(dt)
	world.pivot.position = c.position + Vector3.UP*1.35
	world.pivot.rotation.y = phase*TAU
	world.arm.rotation.x = -.48 if case_index == 1 else (.32 if case_index in [5,6] else 0.0)
	world.cam.h_offset = .38 if phase < .5 else -.38
	world.arm.spring_length = lerpf(world.arm.spring_length, 5, .15)
	rig.advance(dt)
	var arm: SpringArm3D = world.arm
	var distance := arm.spring_length
	var start := arm.global_position
	var lens: Vector3 = start + arm.global_basis.z*distance + arm.global_basis.x*world.cam.h_offset
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(start,lens,1)
	var check := PhysicsShapeQueryParameters3D.new()
	check.shape = rig.probe
	check.collision_mask = 1
	check.transform = Transform3D(Basis.IDENTITY,lens)
	if not space.intersect_ray(ray).is_empty() or not space.intersect_shape(check,1).is_empty():
		if failures < 4:
			push_error("%s frame %s camera blocked" % [NAMES[case_index], frame])
		failures += 1
	closest = minf(closest,distance)
	label.text = "CameraLab   ← →   %s     %.2f м    ·    ошибок %s" % [NAMES[case_index],distance,failures]
	frame += 1
	if frame == FRAMES and auto:
		print(NAMES[case_index]," min=",closest," last=",distance)
		if (case_index < 9 and closest >= 4.99) or (case_index == 9 and distance < 4.95):
			failures += 1
		frame = 0
		closest = INF
		case_index += 1

func _check_real_lens() -> void:
	var check := PhysicsShapeQueryParameters3D.new()
	check.shape = rig.probe
	check.collision_mask = 1
	var origin: Vector3 = world.cam.get_camera_transform().origin
	check.transform = Transform3D(Basis.IDENTITY, origin)
	var space := get_world_3d().direct_space_state
	measured += 1
	if not space.intersect_shape(check,1).is_empty():
		if failures < 4:
			push_error("Actual camera intersection at %s" % [origin])
		failures += 1
