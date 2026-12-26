extends Depot
## Same ownership, physical grab, packing, condition and payment code as Depot.
const Region = preload("res://world/regions/prologue/region.gd")
const LUGGAGE := 0
const FIRST_PARCEL := 1

func setup(p: Array[Courier], map: RangeMap) -> void:
	people = p
	field = map
	people[0].fallen.connect(drop.bind(0))
	for k in [1, 0]:
		var box := Parcel.new()
		add_child(box)
		box.build(k)
		boxes.append(box)
	boxes[LUGGAGE].spec.title = "Дорожная сумка"
	build_luggage(boxes[LUGGAGE])
	boxes[LUGGAGE].position = field.location(Vector2(2.0, 318.0), 0.6)
	boxes[FIRST_PARCEL].spec.title = "Дверная ручка"
	boxes[FIRST_PARCEL].locate(-2)

func accept(i: int, j: int) -> void:
	if i != 0 or j != 0 or jobs[0] != 0 or not field.can_order(people[0].position): return
	jobs[0] = 1
	var box := boxes[FIRST_PARCEL]
	box.locate(-1)
	box.order = 0
	box.position = field.location(Vector2(-9.0, -297.0), 0.6)

func delivery_destination(_j: int) -> Vector3:
	return field.location(Region.RECEIVER + Vector2(-4.3, 0.0))

func delivery_address(_j: int) -> String:
	return "Лесная, 4"

func stow_luggage() -> bool:
	var luggage := boxes[LUGGAGE]
	if luggage.place != 0 and not luggage.grips.has(0): return false
	if luggage.grips.has(0): people[0].held = -1
	luggage.locate(-2)
	return true

func build_luggage(box: Parcel) -> void:
	var builder = preload("res://environment/rural_mesh.gd").new()
	var cloth := Color("7e6247")
	var strap := Color("503e31")
	box.spec.size = Vector3(0.52, 0.28, 0.28)
	for child in box.visual.get_children():
		box.visual.remove_child(child)
		child.queue_free()
	box.harness_root = null
	for collision in box.find_children("*", "CollisionShape3D", false, false):
		collision.shape.size = box.spec.size
	builder.rounded_box(Vector3.ZERO, box.spec.size, 0.065, cloth)
	for side in [-1, 1]:
		builder.rounded_box(Vector3(side * 0.155, 0, 0), Vector3(0.037, 0.286, 0.286), 0.013, strap)
		builder.tapered(Vector3(side * 0.15, 0.105, 0.095), Vector3(side * 0.075, 0.205, 0.095), 0.014, 0.014, strap, 10)
		builder.tapered(Vector3(side * 0.15, 0.105, -0.095), Vector3(side * 0.075, 0.205, -0.095), 0.014, 0.014, strap, 10)
	for z in [-0.095, 0.095]: builder.tapered(Vector3(-0.075, 0.205, z), Vector3(0.075, 0.205, z), 0.017, 0.017, strap, 10)
	builder.box(Vector3(0, 0.138, 0), Vector3(0.43, 0.012, 0.019), Color("b8aa85"))
	for i in 24: builder.box(Vector3(-0.20 + i * 0.017, 0.143, 0), Vector3(0.006, 0.006, 0.021), Color("ceb993"))
	builder.rounded_box(Vector3(0, 0.015, 0.143), Vector3(0.12, 0.083, 0.013), 0.004, Color("d0b38b"))
	var material := ShaderMaterial.new()
	material.shader = preload("res://environment/fabric.gdshader")
	var instance := MeshInstance3D.new()
	instance.mesh = builder.finish()
	instance.material_override = material
	box.visual.add_child(instance)
