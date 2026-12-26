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

func shelter(at: Vector3, angle: float, second := false) -> void:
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
	label_at(body, "ПОСЛЕДНИЙ АВТОБУС\nУЖЕ УШЁЛ" if second else "РАСПИСАНИЕ\nЛЕСНОЕ — 07:15\n          18:40", Vector3(0, 1.81, -0.674), 24)
	attach(body, panel, "painted_wood")
	attach(body, trim, "wood")
	attach(body, roof, "roof")
	attach(body, base, "concrete")
	rng.state = original_state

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

func bus(at: Vector3, angle: float) -> void:
	var body := body_at(at, angle, "BrokenBus")
	var visual: Node3D = preload("res://environment/models/chapter00/bus.glb").instantiate()
	visual.name = "BusAsset"
	body.add_child(visual)
	# Preserve the original player's usable entrance, floor and seat envelopes.
	Kit.hit(body, Vector3(2.45, 0.24, 8.50), Vector3(0, 0.66, 0))
	for side in [-1, 1]:
		var x: float = side * 1.21
		var intervals: Array = [[0.35, 7.8]] if side < 0 else [[0.65, 6.45], [-4.02, 0.47]]
		for interval: Array in intervals:
			Kit.hit(body, Vector3(0.12, 0.65, interval[1]), Vector3(x, 1.02, interval[0]))
			Kit.hit(body, Vector3(0.12, 0.23, interval[1]), Vector3(x, 1.43, interval[0]))
			Kit.hit(body, Vector3(0.12, 0.32, interval[1]), Vector3(x, 2.74, interval[0]))
		for i in 6:
			var z: float = -3.60 + i * 1.18
			if side > 0 and z < -2.55: continue
			Kit.hit(body, Vector3(0.09, 1.03, 1.07), Vector3(x, 2.05, z + 0.59))
		for z in [-2.64, 2.56]:
			Kit.hit(body, Vector3(0.40, 0.92, 0.90), Vector3(side * 1.17, 0.48, z))
		for i in 4:
			var z := -1.95 + i * 1.30
			for seat_x in [side * 0.47, side * 0.93]:
				Kit.hit(body, Vector3(0.42, 0.61, 0.47), Vector3(seat_x, 1.05, z))
	for z in [-4.22, 4.22]:
		Kit.hit(body, Vector3(2.40, 0.95, 0.14), Vector3(0, 1.10, z))
		Kit.hit(body, Vector3(2.40, 0.32, 0.14), Vector3(0, 2.78, z))
		for side in [-1, 1]: Kit.hit(body, Vector3(1.09, 1.18, 0.06), Vector3(side * 0.61, 2.03, z))
	Kit.hit(body, Vector3(2.48, 0.18, 8.5), Vector3(0, 3.04, 0))
	for i in 3:
		Kit.hit(body, Vector3(0.25, 0.16, 0.86), Vector3(1.40 + i * 0.23, 0.61 - i * 0.18, -3.36))
	var destination := Label3D.new()
	destination.text = "ЛЕСНОЕ"
	destination.font_size = 42
	destination.pixel_size = 0.003
	destination.outline_size = 0
	destination.modulate = Color("4d463b")
	destination.rotation.y = PI
	destination.position = Vector3(0, 2.34, -3.96)
	visual.add_child(destination)
	var sheet := ShapeKit.piece(visual, Vector3(0.94, 1.279, 0.71), Vector3(0.24, 0.008, 0.29), "e9d8b8")
	sheet.rotation.y = -0.12
	var notice := Label3D.new()
	visual.add_child(notice)
	notice.text = "ПОЧТА №17\nТРЕБУЕТСЯ КУРЬЕР\nОПЫТ НЕОБЯЗАТЕЛЕН\nЖИЛЬЁ ПРЕДОСТАВЛЯЕТСЯ"
	notice.pixel_size = 0.0015
	notice.font_size = 14
	notice.outline_size = 0
	notice.modulate = Color("4d463b")
	notice.rotation.x = -PI / 2.0
	notice.position = sheet.position + Vector3.UP * 0.006

func cottage(at: Vector3, angle: float, abandoned: bool) -> void:
	var body := body_at(at, angle, "AbandonedHouse" if abandoned else "ReceiverHouse")
	var siding := Builder.new()
	var timber := Builder.new()
	var roof := Builder.new()
	var furniture := Builder.new()
	var interior_metal := Builder.new()
	var papers := Builder.new()
	var foundation := Builder.new()
	var exterior := Color("526c68") if abandoned else Color("77836c")
	solid(body, foundation, Vector3(0, 0.10, 0), Vector3(7.5, 0.20, 5.3), Color("777065"))
	# A single open room, with real windows and a 1.4 m entrance.
	for i in 38:
		var x := -3.64 + i * 0.192
		for side in [-1, 1]:
			if side > 0 and absf(x) < 0.72:
				siding.box(Vector3(x, 2.67, 2.59), Vector3(0.188, 0.61, 0.12), exterior)
			elif side > 0 and absf(absf(x) - 2.12) < 0.61:
				for interval in [[0.59, 0.79], [2.67, 0.61]]:
					siding.box(Vector3(x, interval[0], 2.59), Vector3(0.188, interval[1], 0.12), exterior)
			else: siding.box(Vector3(x, 1.6, side * 2.59), Vector3(0.188, 2.8, 0.12), exterior.lightened(rng.randf_range(-0.15, 0.10)))
	Kit.hit(body, Vector3(7.45, 2.8, 0.14), Vector3(0, 1.6, -2.59))
	for side in [-1, 1]:
		Kit.hit(body, Vector3(2.94, 2.8, 0.16), Vector3(side * 2.22, 1.6, 2.59))
		for i in 27:
			siding.box(Vector3(side * 3.70, 1.60, -2.50 + i * 0.192), Vector3(0.13, 2.8, 0.188), exterior.lightened(rng.randf_range(-0.12, 0.10)))
		Kit.hit(body, Vector3(0.15, 2.8, 5.2), Vector3(side * 3.70, 1.6, 0))
		timber.box(Vector3(side * 3.71, 1.60, 2.65), Vector3(0.22, 2.82, 0.21), wood)
		timber.box(Vector3(side * 0.72, 1.29, 2.67), Vector3(0.13, 2.20, 0.16), wood)
		for offset in [-1, 1]:
			timber.box(Vector3(side * 2.12 + offset * 0.66, 1.68, 2.69), Vector3(0.13, 1.44, 0.16), cream.darkened(0.24))
			timber.box(Vector3(side * 2.12, 1.68 + offset * 0.66, 2.69), Vector3(1.43, 0.13, 0.16), cream.darkened(0.24))
		timber.box(Vector3(side * 2.12, 1.68, 2.73), Vector3(0.085, 1.34, 0.08), wood)
		timber.box(Vector3(side * 2.12, 1.68, 2.73), Vector3(1.25, 0.085, 0.08), wood)
		for z in [-2.64, 2.64]:
			siding.triangle(Vector3(-3.7, 3.0, z), Vector3(0, 4.25, z), Vector3(3.7, 3.0, z), exterior)
		for i in 27:
			roof.box(Vector3(side * 1.96, 3.63, -2.73 + i * 0.207), Vector3(4.27, 0.085, 0.21), rust.lightened(rng.randf_range(-0.12, 0.12)), Basis(Vector3.FORWARD, -side * 0.324))
	roof.box(Vector3(0, 4.31, 0), Vector3(0.25, 0.11, 5.76), rust.darkened(0.17))
	foundation.box(Vector3(2.6, 3.80, -1.32), Vector3(0.51, 1.35, 0.55), rust.darkened(0.11))
	solid(body, timber, Vector3(0, 2.75, 2.58), Vector3(1.42, 0.51, 0.14), wood)
	solid(body, timber, Vector3(0, 0.10, 3.15), Vector3(2.10, 0.20, 1.02), wood)
	timber.box(Vector3(0.74, 1.20, 2.18), Vector3(0.14, 2.00, 0.83), wood)
	# Furnishings are built from the same material library as the postal interior.
	for i in 23:
		timber.box(Vector3(-3.54 + i * 0.313, 0.21, 0), Vector3(0.306, 0.035, 5.07), wood.lightened(rng.randf_range(-0.1, 0.08)))
	for x in [-0.75, 0.75]:
		for z in [-0.48, 0.48]: furniture.box(Vector3(x - 1.80, 0.55, z - 1.11), Vector3(0.13, 0.68, 0.13), wood)
	solid(body, furniture, Vector3(-1.80, 0.92, -1.11), Vector3(1.78, 0.12, 1.22), wood)
	# Three place settings and the paper note are visible in the actual room.
	for i in 3:
		var px := -2.35 + i * 0.55
		interior_metal.tapered(Vector3(px, 0.984, -1.13), Vector3(px, 1.005, -1.13), 0.135, 0.13, cream, 24)
		for offset in [-0.19, 0.19]:
			interior_metal.box(Vector3(px + offset, 0.998, -1.13), Vector3(0.035, 0.015, 0.19), metal)
	for z in [-0.16, -2.04]:
		for side in [-1, 1]:
			for offset in [-0.18, 0.18]: furniture.box(Vector3(-1.80 + side * 0.19, 0.45, z + offset), Vector3(0.09, 0.43, 0.09), wood)
		solid(body, furniture, Vector3(-1.80, 0.68, z), Vector3(0.48, 0.09, 0.47), wood)
	for i in 7:
		var y := 0.30 + floorf(float(i) / 3.0) * 0.14
		var x := 2.45 + (i % 3) * 0.23
		furniture.tapered(Vector3(x, y, -0.85), Vector3(x, y, -0.27), 0.078, 0.065, wood, 12)
	for i in 3: papers.box(Vector3(-1.73, 1.008 + i * 0.006, -0.70), Vector3(0.24, 0.005, 0.21), cream.darkened(0.04 * i))
	if abandoned:
		# Weathered shutters and a cracked pane, following the abandoned-house sheet.
		var shutter := Builder.new()
		for side in [-1, 1]:
			for i in 5: shutter.box(Vector3(side * 2.12 + side * 0.73, 1.14 + i * 0.23, 2.78), Vector3(0.46, 0.215, 0.09), wood.darkened(0.25))
		attach(body, shutter, "painted_wood")
	var window_mat := StandardMaterial3D.new()
	window_mat.albedo_color = Color(0.62, 0.69, 0.65, 0.22)
	window_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	window_mat.roughness = 0.18
	for side in [-1, 1]:
		for dx in [-0.31, 0.31]:
			for dy in [-0.31, 0.31]:
				if abandoned and side > 0 and dx > 0 and dy > 0: continue
				var glass := BoxMesh.new()
				glass.size = Vector3(0.54, 0.54, 0.035)
				landscape.add_mesh(glass, window_mat, Vector3(side * 2.12 + dx, 1.68 + dy, 2.65), body)
	solid(body, foundation, Vector3(2.65, 0.99, -1.70), Vector3(0.82, 1.55, 0.80), Color("6b6259"))
	roof.box(Vector3(2.65, 0.95, -1.27), Vector3(0.53, 0.47, 0.08), metal)
	roof.tapered(Vector3(2.65, 1.76, -1.70), Vector3(2.65, 2.92, -1.70), 0.095, 0.095, metal, 14)
	if not abandoned:
		var lamp := OmniLight3D.new()
		body.add_child(lamp)
		lamp.position = Vector3(0, 2.50, 0)
		lamp.light_color = Color("ffd1a0")
		lamp.omni_range = 6.0
		lamp.light_energy = 0.8
	attach(body, siding, "painted_wood")
	attach(body, timber, "wood")
	attach(body, roof, "roof")
	attach(body, foundation, "concrete")
	attach(body, furniture, "wood")
	attach(body, interior_metal, "roof")
	attach(body, papers, "wood")

func service_room(at: Vector3, angle: float) -> void:
	var body := body_at(at, angle, "ServiceRoom")
	var walls := Builder.new()
	var timber := Builder.new()
	var roof := Builder.new()
	var textiles := Builder.new()
	var base := Builder.new()
	# Accessible, separate annex at the post office yard.
	solid(body, base, Vector3(0, 0.08, 0), Vector3(4.5, 0.16, 3.8), Color("756f61"))
	for i in 23:
		var x := -2.13 + i * 0.194
		walls.box(Vector3(x, 1.33, -1.85), Vector3(0.188, 2.45, 0.14), paint.lightened(rng.randf_range(-0.15, 0.10)))
		if absf(x) < 0.70: walls.box(Vector3(x, 2.34, 1.85), Vector3(0.188, 0.43, 0.14), paint)
		elif x > 0.83 and x < 1.93:
			walls.box(Vector3(x, 0.52, 1.85), Vector3(0.188, 0.73, 0.14), paint)
			walls.box(Vector3(x, 2.33, 1.85), Vector3(0.188, 0.43, 0.14), paint)
		else: walls.box(Vector3(x, 1.33, 1.85), Vector3(0.188, 2.45, 0.14), paint)
	Kit.hit(body, Vector3(4.45, 2.45, 0.15), Vector3(0, 1.33, -1.85))
	for side in [-1, 1]:
		for i in 19: walls.box(Vector3(side * 2.17, 1.33, -1.74 + i * 0.192), Vector3(0.13, 2.45, 0.188), paint.lightened(rng.randf_range(-0.12, 0.11)))
		Kit.hit(body, Vector3(0.15, 2.45, 3.7), Vector3(side * 2.17, 1.33, 0))
		Kit.hit(body, Vector3(1.47, 2.45, 0.15), Vector3(side * 1.44, 1.33, 1.85))
		timber.box(Vector3(side * 0.72, 1.20, 1.92), Vector3(0.15, 2.12, 0.16), wood)
		for i in 20:
			roof.box(Vector3(side * 1.13, 2.94, -2.0 + i * 0.215), Vector3(2.57, 0.09, 0.22), rust.lightened(rng.randf_range(-0.1, 0.1)), Basis(Vector3.FORWARD, -side * 0.36))
		for z in [-1.87, 1.87]: walls.triangle(Vector3(-2.2, 2.57, z), Vector3(0, 3.39, z), Vector3(2.2, 2.57, z), paint)
	solid(body, timber, Vector3(0, 0.08, 2.36), Vector3(1.82, 0.16, 1.02), wood)
	for i in 15: timber.box(Vector3(-2.04 + i * 0.292, 0.17, 0), Vector3(0.286, 0.025, 3.55), wood.lightened(rng.randf_range(-0.1, 0.08)))
	for x in [0.83, 1.92]: timber.box(Vector3(x, 1.48, 1.91), Vector3(0.11, 1.24, 0.15), cream)
	for y in [0.89, 2.06]: timber.box(Vector3(1.37, y, 1.91), Vector3(1.20, 0.10, 0.15), cream)
	for side in [-1, 1]: textiles.box(Vector3(1.37 + side * 0.39, 1.51, 1.72), Vector3(0.29, 1.14, 0.07), Color("c4a99a"))
	var bed := Vector3(1.52, 0.50, -0.55)
	solid(body, timber, bed - Vector3.UP * 0.16, Vector3(0.94, 0.30, 2.10), wood)
	for z in [-0.98, 0.98]: timber.box(bed + Vector3(0, 0.14, z), Vector3(1.00, 0.69, 0.105), wood)
	textiles.rounded_box(bed + Vector3.UP * 0.08, Vector3(0.92, 0.21, 1.90), 0.075, Color("bf9c89"))
	textiles.rounded_box(bed + Vector3(0, 0.21, -0.68), Vector3(0.76, 0.12, 0.40), 0.055, cream)
	for i in 7:
		for j in 3: textiles.box(bed + Vector3(-0.31 + j * 0.30, 0.192, -0.31 + i * 0.19), Vector3(0.12, 0.009, 0.09), Color("93745c"))
	solid(body, timber, Vector3(-1.61, 1.12, -0.93), Vector3(0.80, 1.91, 1.25), wood)
	for z in [-1.23, -0.64]: timber.box(Vector3(-1.19, 1.12, z), Vector3(0.075, 1.74, 0.54), wood.lightened(0.1))
	solid(body, timber, Vector3(0.56, 0.47, -1.36), Vector3(0.62, 0.65, 0.57), wood)
	roof.tapered(Vector3(0.53, 0.80, -1.36), Vector3(0.53, 1.14, -1.36), 0.034, 0.027, metal, 12)
	roof.tapered(Vector3(0.53, 1.10, -1.36), Vector3(0.53, 1.29, -1.36), 0.16, 0.08, Color("997952"), 18)
	textiles.box(Vector3(0, 0.19, 0), Vector3(0.93, 0.017, 1.61), rust)
	var lamp := OmniLight3D.new()
	body.add_child(lamp)
	lamp.position = Vector3(0.53, 1.14, -1.36)
	lamp.light_color = Color("ffd3a0")
	lamp.light_energy = 1.4
	lamp.omni_range = 4.0
	attach(body, walls, "painted_wood")
	attach(body, timber, "wood")
	attach(body, roof, "roof")
	var textile_material := ShaderMaterial.new()
	textile_material.shader = preload("res://environment/fabric.gdshader")
	landscape.add_mesh(textiles.finish(), textile_material, Vector3.ZERO, body)
	attach(body, base, "concrete")

func fence(at: Vector3, angle: float) -> void:
	var body := body_at(at, angle, "GreenFence")
	var fence_mesh := Builder.new()
	for side in [-1, 1]:
		for i in 15:
			var x: float = side * (1.05 + i * 0.233)
			var h := rng.randf_range(0.92, 1.12)
			fence_mesh.box(Vector3(x, h * 0.5, 0), Vector3(0.15, h, 0.08), Color("68785b").lightened(rng.randf_range(-0.14, 0.09)))
			fence_mesh.triangle(Vector3(x - 0.075, h, 0.042), Vector3(x, h + 0.12, 0.042), Vector3(x + 0.075, h, 0.042), paint)
		Kit.hit(body, Vector3(3.55, 1.07, 0.10), Vector3(side * 2.7, 0.53, 0))
		for y in [0.32, 0.79]: fence_mesh.box(Vector3(side * 2.7, y, -0.06), Vector3(3.55, 0.10, 0.09), wood)
	attach(body, fence_mesh, "painted_wood")

func post_ramp(at: Vector3) -> void:
	var builder := Builder.new()
	var low := at + Vector3(5.5, 0.018, 0)
	var high := at + Vector3(3.8, 0.409, 0)
	var edge := Vector3(0, 0, 0.89)
	builder.quad(low - edge, high - edge, high + edge, low + edge, wood)
	builder.quad(low + edge, high + edge, high - edge, low - edge, wood)
	var instance: MeshInstance3D = landscape.add_mesh(builder.finish(), landscape.library.structure("wood"), Vector3.ZERO, self)
	instance.create_trimesh_collision()

func garage(at: Vector3, angle: float) -> void:
	# Based on the existing garage model sheet; a genuine walkable storage bay.
	var body := body_at(at, angle, "PostalGarage")
	var panels := Builder.new()
	var trim := Builder.new()
	var roof := Builder.new()
	var concrete := Builder.new()
	solid(body, concrete, Vector3(0, 0.08, 0), Vector3(4.4, 0.16, 5.3), Color("756f62"))
	for i in 22:
		var x := -2.04 + i * 0.194
		panels.box(Vector3(x, 1.38, -2.58), Vector3(0.188, 2.55, 0.14), paint.lightened(rng.randf_range(-0.15, 0.08)))
		panels.box(Vector3(x, 2.47, 2.58), Vector3(0.188, 0.38, 0.14), paint)
	Kit.hit(body, Vector3(4.35, 2.55, 0.14), Vector3(0, 1.38, -2.58))
	for side in [-1, 1]:
		for i in 27: panels.box(Vector3(side * 2.14, 1.38, -2.5 + i * 0.192), Vector3(0.13, 2.55, 0.188), paint.lightened(rng.randf_range(-0.12, 0.12)))
		Kit.hit(body, Vector3(0.16, 2.55, 5.20), Vector3(side * 2.14, 1.38, 0))
		trim.box(Vector3(side * 2.04, 1.34, 2.65), Vector3(0.23, 2.58, 0.20), wood)
		# Both garage doors are swung out, leaving an actual wide doorway.
		for i in 10: trim.box(Vector3(side * 2.04, 1.23, 2.71 + i * 0.158), Vector3(0.13, 2.15, 0.151), wood.lightened(rng.randf_range(-0.1, 0.08)))
		Kit.hit(body, Vector3(0.15, 2.18, 1.60), Vector3(side * 2.04, 1.24, 3.42))
		for y in [0.45, 1.82]: trim.box(Vector3(side * 2.12, y, 3.42), Vector3(0.09, 0.18, 1.61), wood.darkened(0.2))
		for i in 27: roof.box(Vector3(side * 1.15, 3.04, -2.72+i*0.21), Vector3(2.60, 0.085, 0.22), rust.lightened(rng.randf_range(-0.12, 0.12)), Basis(Vector3.FORWARD, -side * 0.36))
		for z in [-2.64, 2.64]: panels.triangle(Vector3(-2.2, 2.65, z), Vector3(0, 3.44, z), Vector3(2.2, 2.65, z), paint)
	solid(body, trim, Vector3(-1.5, 0.72, -1.68), Vector3(0.95, 1.12, 1.36), wood)
	trim.box(Vector3(-1.5, 1.32, -1.68), Vector3(1.02, 0.12, 1.45), wood.lightened(0.08))
	for y in [1.50, 1.95]: trim.box(Vector3(0, y, -2.41), Vector3(3.35, 0.10, 0.33), wood)
	for i in 5: trim.box(Vector3(-1.20+i*0.48, 1.65, -2.30), Vector3(0.34, 0.23, 0.25), cream.darkened(i*.08))
	attach(body, panels, "painted_wood")
	attach(body, trim, "wood")
	attach(body, roof, "roof")
	attach(body, concrete, "concrete")
	var parked: Node3D = preload("res://steering.glb").instantiate()
	body.add_child(parked)
	parked.position = Vector3(0.58, 0.16, -0.33)
	parked.rotation.y = PI
	Kit.hit(body, Vector3(1.85, 0.92, 1.99), Vector3(0.58, 0.62, -0.33))
	var fixture := OmniLight3D.new()
	body.add_child(fixture)
	fixture.position = Vector3(0, 2.40, 0)
	fixture.omni_range = 5.8
	fixture.light_color = Color("ffd1a0")
	fixture.light_energy = 0.8
