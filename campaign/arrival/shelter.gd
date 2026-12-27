extends Node3D
## Adapted from world/regions/prologue/landmarks.gd (98c7b41e), reference chapter_00_region/v001.png.
## Front faces +Z. Set landscape before adding to the scene tree.
const Builder = preload("res://environment/rural_mesh.gd")
const Kit = preload("res://shape.gd")
var landscape: Node3D
var paint := Color("496d70")
var wood := Color("78664b")
var cream := Color("c4b598")
var rust := Color("806050")
var metal := Color("414749")
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	shelter(Vector3.ZERO, 0.0)

func body_at(at: Vector3, angle: float, title: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = title
	add_child(body)
	body.position = at
	body.rotation.y = angle
	return body

func attach(parent: Node3D, builder: RefCounted, material: String) -> void:
	if landscape:
		landscape.add_mesh(builder.finish(), landscape.library.structure(material), Vector3.ZERO, parent)
	else:
		var mesh := MeshInstance3D.new()
		mesh.mesh = builder.finish()
		var fallback := StandardMaterial3D.new()
		fallback.vertex_color_use_as_albedo = true
		mesh.material_override = fallback
		parent.add_child(mesh)

func solid(parent: StaticBody3D, builder: RefCounted, center: Vector3, size: Vector3, color: Color) -> void:
	builder.box(center, size, color)
	Kit.hit(parent, size, center)

func label_at(parent: Node3D, text: String, center: Vector3, size: int = 36) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.003
	label.outline_size = 0
	label.modulate = Color("3e382f")
	parent.add_child(label)
	label.position = center

func shelter(at: Vector3, angle: float) -> void:
	var original_state := rng.state
	rng.seed = 19028
	var body := body_at(at, angle, "RoadsideShelter")
	var panel := Builder.new()
	var trim := Builder.new()
	var roof := Builder.new()
	var base := Builder.new()
	solid(body, base, Vector3(0, 0.08, 0), Vector3(3.9, 0.16, 1.94), Color("81796b"))
	for i in 19:
		var color := paint.lightened(rng.randf_range(-0.15, 0.19))
		panel.box(Vector3(-1.72 + i * 0.191, 1.26, -0.83), Vector3(0.184, 2.22, 0.09), color)
	Kit.hit(body, Vector3(3.7, 2.3, 0.13), Vector3(0, 1.26, -0.83))
	for side in [-1, 1]:
		for i in 9:
			panel.box(Vector3(side * 1.78, 1.29 + i * 0.024, -0.73 + i * 0.19), Vector3(0.09, 2.22 + i * 0.048, 0.184), paint.lightened(rng.randf_range(-0.12, 0.16)))
		Kit.hit(body, Vector3(0.13, 2.4, 1.74), Vector3(side * 1.78, 1.3, 0))
		for z in [-0.86, 0.9]:
			trim.box(Vector3(side * 1.78, 1.30, z), Vector3(0.17, 2.45, 0.17), wood)
		trim.box(Vector3(side * 1.55, 2.24, 0.85), Vector3(0.68, 0.13, 0.14), wood, Basis(Vector3.FORWARD, side * 0.7))
		trim.box(Vector3(side * 1.22, 0.37, -0.45), Vector3(0.12, 0.58, 0.47), wood)
	solid(body, trim, Vector3(0, 0.63, -0.43), Vector3(3.06, 0.13, 0.50), wood.lightened(0.14))
	trim.box(Vector3(0, 0.94, -0.69), Vector3(3.06, 0.30, 0.12), wood)
	for i in 36:
		var x := -2.05 + i * 0.117
		roof.box(Vector3(x, 2.56 + (0.025 if i % 2 == 0 else 0.0), 0.03), Vector3(0.12, 0.07, 2.34), rust.lightened(rng.randf_range(-0.16, 0.16)), Basis(Vector3.RIGHT, -0.12))
	trim.box(Vector3(0, 1.78, -0.75), Vector3(0.94, 0.70, 0.08), wood)
	trim.box(Vector3(0, 1.78, -0.70), Vector3(0.85, 0.61, 0.03), cream)
	for i in 5: trim.box(Vector3(0, 1.59 + i * 0.066, -0.68), Vector3(0.72, 0.006, 0.009), metal)
	label_at(body, "РАСПИСАНИЕ\nУТРО     08:00\nВЕЧЕР    18:40", Vector3(0, 1.81, -0.674), 24)
	attach(body, panel, "painted_wood")
	attach(body, trim, "wood")
	Kit.hit(body, Vector3(4.22, 0.09, 2.34), Vector3(0, 2.57, 0.03)).rotation.x = -0.12
	attach(body, roof, "roof")
	attach(body, base, "concrete")
	rng.state = original_state

func add_sign(at: Vector3, title: String, angle := 0.0) -> StaticBody3D:
	var body := body_at(at, angle, "VillageSign")
	var sign := Builder.new()
	for x in [-0.72, 0.72]:
		sign.box(Vector3(x, 0.93, 0), Vector3(0.12, 1.86, 0.12), rust)
		Kit.hit(body, Vector3(0.12, 1.86, 0.12), Vector3(x, 0.93, 0))
	sign.rounded_box(Vector3(0, 1.85, 0), Vector3(2.27, 0.56, 0.09), 0.03, rust)
	sign.box(Vector3(0, 1.85, 0.052), Vector3(2.12, 0.44, 0.026), cream)
	Kit.hit(body, Vector3(2.27, 0.56, 0.09), Vector3(0, 1.85, 0))
	label_at(body, title, Vector3(0, 1.85, 0.078), 75)
	attach(body, sign, "roof")
	return body

