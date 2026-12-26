extends Node3D
## Original Blender BMesh assets. Body/head/eyes/mouth have independent transforms.
## Source: source/chapter00/villagers; model sheet: docs/art/references/chapter_00_npcs.
const MODELS := [preload("res://characters/chapter00/borya.glb"), preload("res://characters/chapter00/semyonych.glb"), preload("res://characters/chapter00/zina.glb")]
var model: Node3D
var torso: Node3D
var head: Node3D
var mouth: Node3D
var eyes: Array[Node3D] = []
var elapsed := 0.0
var role := 0
var talking := false

func build(which: int) -> void:
	role = clampi(which, 0, MODELS.size() - 1)
	model = MODELS[role].instantiate()
	add_child(model)
	torso = model.find_child("Body", true, false)
	head = model.find_child("Head", true, false)
	mouth = model.find_child("Mouth", true, false)
	for name in ["EyeLeft", "EyeRight"]:
		var eye := model.find_child(name, true, false) as Node3D
		if eye: eyes.append(eye)
	var collider := StaticBody3D.new()
	add_child(collider)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.29
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.85
	collider.add_child(shape)

func _process(dt: float) -> void:
	if not is_instance_valid(head): return
	elapsed += dt
	var tempo := 3.4 if talking else 1.05
	var nod := sin(elapsed * tempo) * (0.045 if talking else 0.014)
	head.rotation.x = lerpf(head.rotation.x, nod, minf(dt * 8.0, 1.0))
	head.rotation.z = sin(elapsed * 0.57 + role) * 0.015
	torso.scale.y = 1.0 + sin(elapsed * 1.7) * 0.004
	if mouth:
		var opening := 1.0 + absf(sin(elapsed * 11.0)) * 0.72 if talking else 1.0
		mouth.scale.y = lerpf(mouth.scale.y, opening, minf(dt * 11.0, 1.0))
	var blink_phase := fmod(elapsed + role * 1.23, 4.65 + role * 0.4)
	var closure := sin(blink_phase * PI / 0.165) if blink_phase < 0.165 else 0.0
	for eye: Node3D in eyes: eye.scale.y = lerpf(1.0, 0.075, closure)
