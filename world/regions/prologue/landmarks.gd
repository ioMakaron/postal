extends Node3D
## Original roadside assets based on docs/art/references/chapter_00_region/v001.png.
const Builder = preload("res://environment/rural_mesh.gd")
const Kit = preload("res://shape.gd")
var landscape: Node3D
var paint := Color("496d70")
var wood := Color("78664b")
var cream := Color("c4b598")
var rust := Color("806050")
var metal := Color("414749")
var rng := RandomNumberGenerator.new()

func setup(rural: Node3D) -> void:
	landscape = rural
	rng.seed = 19027

func body_at(at: Vector3, angle: float, title: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = title
	add_child(body)
	body.position = at
	body.rotation.y = angle
	return body

func attach(parent: Node3D, builder: RefCounted, material: String) -> void:
	landscape.add_mesh(builder.finish(), landscape.library.structure(material), Vector3.ZERO, parent)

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
	label_at(body, "РАСПИСАНИЕ\nЛЕСНОЕ — 07:15\n          18:40", Vector3(0, 1.81, -0.674), 28)
	attach(body, panel, "painted_wood")
	attach(body, trim, "wood")
	attach(body, roof, "roof")
	attach(body, base, "concrete")

func pole(at: Vector3) -> Vector3:
	var body := body_at(at, 0.0, "TelegraphPole")
	var beams := Builder.new()
	beams.tapered(Vector3.ZERO, Vector3(0.06, 6.24, 0), 0.17, 0.10, wood, 12)
	beams.tapered(Vector3(1.0, 0, 0.08), Vector3(0.02, 4.65, 0), 0.10, 0.07, wood, 9)
	beams.box(Vector3(0.05, 5.86, 0), Vector3(1.63, 0.14, 0.16), wood)
	for x in [-0.65, 0.05, 0.75]:
		beams.tapered(Vector3(x, 5.93, 0), Vector3(x, 6.14, 0), 0.07, 0.057, cream, 12)
	Kit.hit(body, Vector3(0.32, 6.2, 0.32), Vector3(0, 3.1, 0))
	attach(body, beams, "wood")
	return at + Vector3(0, 6.15, 0)

func wires(a: Vector3, b: Vector3) -> void:
	var wire := Builder.new()
	for x in [-0.65, 0.05, 0.75]:
		var previous := a + Vector3(x, 0, 0)
		for i in range(1, 13):
			var t := i / 12.0
			var point := a.lerp(b, t) + Vector3(x, -sin(t * PI) * 0.95, 0)
			wire.tapered(previous, point, 0.013, 0.013, metal, 5)
			previous = point
	attach(self, wire, "roof")

func village_sign(at: Vector3, angle: float) -> void:
	var body := body_at(at, angle, "VillageSign")
	var sign := Builder.new()
	for x in [-0.72, 0.72]:
		sign.box(Vector3(x, 0.93, 0), Vector3(0.12, 1.86, 0.12), rust)
		Kit.hit(body, Vector3(0.12, 1.86, 0.12), Vector3(x, 0.93, 0))
	sign.rounded_box(Vector3(0, 1.85, 0), Vector3(2.27, 0.56, 0.09), 0.03, rust)
	sign.box(Vector3(0, 1.85, 0.052), Vector3(2.12, 0.44, 0.026), cream)
	label_at(body, "ЛЕСНОЕ", Vector3(0, 1.85, 0.078), 75)
	attach(body, sign, "roof")

func fallen_tree(at: Vector3, angle: float) -> void:
	var body := body_at(at, angle, "FallenPine")
	var bark := Builder.new()
	var leaf := Builder.new()
	var trunk_start := Vector3(-2.2, 0.8, 0)
	var trunk_end := Vector3(3.6, 0.34, 0.3)
	bark.tapered(trunk_start, trunk_end, 0.34, 0.13, wood.darkened(0.23), 15)
	for i in 9:
		var a := TAU * i / 9.0
		var root := trunk_start + Vector3(-0.5, cos(a) * 0.31, sin(a) * 0.31)
		var tip := root + Vector3(-rng.randf_range(0.5, 1.3), cos(a) * 0.70, sin(a) * 0.96)
		bark.tapered(trunk_start, root, 0.16, 0.10, wood, 8)
		bark.tapered(root, tip, 0.10, 0.028, wood, 8)
	for i in 7:
		var p := trunk_start.lerp(trunk_end, 0.3 + i * 0.095)
		var direction := 1.0 if i % 2 == 0 else -1.0
		var tip := p + Vector3(0.55, rng.randf_range(0.12, 0.68), direction * rng.randf_range(0.5, 1.2))
		bark.tapered(p, tip, 0.085, 0.025, wood, 8)
		if i > 1: leaf.crown(tip, Vector3(0.73, 0.28, 0.50), Color("49563b"), rng)
	var segment := Kit.hit(body, Vector3(5.65, 0.55, 0.52), Vector3(0.6, 0.56, 0.12))
	segment.rotation.z = -0.08
	attach(body, bark, "bark")
	attach(body, leaf, "wood")

func cap_wheel(builder: RefCounted, center: Vector3, radius: float, color: Color) -> void:
	for i in 28:
		var a := TAU * i / 28.0
		var b := TAU * (i + 1) / 28.0
		builder.triangle(center, center + Vector3(0, cos(a) * radius, sin(a) * radius), center + Vector3(0, cos(b) * radius, sin(b) * radius), color)

func bus(at: Vector3, angle: float) -> void:
	var body := body_at(at, angle, "BrokenBus")
	var shell := Builder.new()
	var fittings := Builder.new()
	var upholstery := Builder.new()
	var tires := Builder.new()
	var glass := Builder.new()
	var blue := Color("344f62")
	var trim := Color("3a3b36")
	var seat := Color("775b46")
	# 8.6 × 2.5 × 3.0 metres. Individual panels leave a real entryway on the right.
	solid(body, shell, Vector3(0, 0.66, 0), Vector3(2.45, 0.24, 8.50), metal)
	for side in [-1, 1]:
		var x: float = side * 1.21
		var lengths: Array = [[0.35, 7.8]] if side < 0 else [[0.65, 6.45], [-4.02, 0.47]]
		for interval: Array in lengths:
			solid(body, shell, Vector3(x, 1.02, interval[0]), Vector3(0.12, 0.65, interval[1]), blue)
			solid(body, shell, Vector3(x, 1.43, interval[0]), Vector3(0.12, 0.23, interval[1]), cream)
			solid(body, shell, Vector3(x, 2.74, interval[0]), Vector3(0.12, 0.32, interval[1]), cream)
		for i in 7:
			var z := -3.60 + i * 1.18
			if side > 0 and z < -2.55: continue
			shell.box(Vector3(x, 2.05, z), Vector3(0.12, 1.10, 0.09), cream)
			if i < 6:
				glass.box(Vector3(x, 2.05, z + 0.59), Vector3(0.045, 1.03, 1.07), Color("9ba8a4"))
				Kit.hit(body, Vector3(0.09, 1.03, 1.07), Vector3(x, 2.05, z + 0.59))
		for z in [-2.64, 2.56]:
			var axis_a := Vector3(side * 1.36, 0.48, z)
			var axis_b := Vector3(side * 0.96, 0.48, z)
			tires.tapered(axis_a, axis_b, 0.49, 0.49, Color("313331"), 28)
			cap_wheel(tires, axis_a, 0.49, Color("30312e"))
			cap_wheel(tires, axis_b, 0.49, Color("30312e"))
			cap_wheel(fittings, axis_a + Vector3(side * 0.025, 0, 0), 0.29, rust)
			cap_wheel(fittings, axis_a + Vector3(side * 0.055, 0, 0), 0.13, trim)
			fittings.tapered(axis_a + Vector3(side * 0.015, 0, 0), axis_a - Vector3(side * 0.045, 0, 0), 0.29, 0.29, rust, 24)
			fittings.tapered(axis_a + Vector3(side * 0.045, 0, 0), axis_a, 0.13, 0.13, trim, 18)
	for z in [-4.22, 4.22]:
		solid(body, shell, Vector3(0, 1.10, z), Vector3(2.40, 0.95, 0.14), blue)
		solid(body, shell, Vector3(0, 2.78, z), Vector3(2.40, 0.32, 0.14), cream)
		shell.box(Vector3(0, 2.03, z), Vector3(0.10, 1.35, 0.13), cream)
		for side in [-1, 1]:
			glass.box(Vector3(side * 0.61, 2.03, z), Vector3(1.09, 1.18, 0.05), Color("9ba8a4"))
			Kit.hit(body, Vector3(1.09, 1.18, 0.06), Vector3(side * 0.61, 2.03, z))
			fittings.tapered(Vector3(side * 0.90, 1.13, z * 1.025), Vector3(side * 0.90, 1.13, z * 1.015), 0.13, 0.13, cream if z < 0 else Color("86574a"), 20)
		fittings.box(Vector3(0, 0.74, z * 1.032), Vector3(2.43, 0.19, 0.17), trim)
	shell.rounded_box(Vector3(0, 2.94, 0), Vector3(2.51, 0.29, 8.58), 0.13, cream)
	Kit.hit(body, Vector3(2.48, 0.18, 8.5), Vector3(0, 3.04, 0))
	fittings.box(Vector3(0, 1.25, -4.31), Vector3(0.76, 0.26, 0.03), trim)
	for i in 9:
		fittings.box(Vector3(0, 1.12 + i * 0.025, -4.33), Vector3(0.70, 0.011, 0.03), metal)
	for side in [-1, 1]:
		fittings.box(Vector3(side * 1.36, 2.37, -3.75), Vector3(0.28, 0.37, 0.09), trim)
		for i in 4:
			var z := -1.95 + i * 1.30
			for x in [side * 0.47, side * 0.93]:
				upholstery.rounded_box(Vector3(x, 1.17, z), Vector3(0.43, 0.16, 0.45), 0.06, seat)
				upholstery.rounded_box(Vector3(x, 1.47, z + 0.22), Vector3(0.43, 0.53, 0.12), 0.04, seat)
				fittings.box(Vector3(x, 0.92, z), Vector3(0.09, 0.36, 0.10), metal)
				Kit.hit(body, Vector3(0.42, 0.61, 0.47), Vector3(x, 1.05, z))
		fittings.tapered(Vector3(side * 0.45, 2.59, -2.71), Vector3(side * 0.45, 2.59, 3.78), 0.031, 0.031, Color("b29a55"), 10)
		for z in [-2.72, 0.16, 3.64]:
			fittings.tapered(Vector3(side * 0.36, 0.81, z), Vector3(side * 0.36, 2.63, z), 0.026, 0.026, Color("b29a55"), 10)
	upholstery.rounded_box(Vector3(-0.67, 1.19, -3.35), Vector3(0.53, 0.19, 0.54), 0.07, seat)
	upholstery.rounded_box(Vector3(-0.67, 1.52, -3.07), Vector3(0.52, 0.56, 0.15), 0.06, seat)
	fittings.box(Vector3(0, 1.26, -3.93), Vector3(2.14, 0.36, 0.46), trim)
	fittings.tapered(Vector3(-0.68, 1.52, -3.70), Vector3(-0.68, 1.68, -3.56), 0.04, 0.04, metal, 10)
	for i in 24:
		var a := i * TAU / 24.0
		var b := (i + 1) * TAU / 24.0
		var center := Vector3(-0.68, 1.69, -3.55)
		fittings.tapered(center + Vector3(cos(a) * 0.20, 0, sin(a) * 0.20), center + Vector3(cos(b) * 0.20, 0, sin(b) * 0.20), 0.022, 0.022, trim, 6)
	for i in 3:
		solid(body, fittings, Vector3(1.40 + i * 0.23, 0.61 - i * 0.18, -3.36), Vector3(0.25, 0.16, 0.86), metal)
	# The open folding door remains visible against the forward pillar.
	shell.box(Vector3(1.18, 1.80, -3.85), Vector3(0.13, 1.96, 0.27), cream)
	var paint_material := ShaderMaterial.new()
	paint_material.shader = preload("res://world/regions/prologue/bus_paint.gdshader")
	landscape.add_mesh(shell.finish(), paint_material, Vector3.ZERO, body)
	landscape.add_mesh(fittings.finish(), paint_material, Vector3.ZERO, body)
	var rubber := StandardMaterial3D.new()
	rubber.vertex_color_use_as_albedo = true
	rubber.roughness = 0.94
	rubber.cull_mode = BaseMaterial3D.CULL_DISABLED
	landscape.add_mesh(tires.finish(), rubber, Vector3.ZERO, body)
	attach(body, upholstery, "wood")
	var glass_material := StandardMaterial3D.new()
	glass_material.albedo_color = Color(0.27, 0.36, 0.37, 0.40)
	glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_material.roughness = 0.18
	landscape.add_mesh(glass.finish(), glass_material, Vector3.ZERO, body)
