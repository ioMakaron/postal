extends Node3D
## Visuals live in farm.glb. Geometry and dimensions in source/valley/build_farm.py.
const Kit = preload("res://shape.gd")

func _ready() -> void:
	var body := StaticBody3D.new()
	body.name = "FarmBuildings"
	add_child(body)
	for side: int in [-1,1]:
		Kit.hit(body,Vector3(5,3.8,12),Vector3(side*4.5,1.9,-22))
		Kit.hit(body,Vector3(.14,1.32,25.5),Vector3(side*17,.66,-17.25))
		Kit.hit(body,Vector3(13,1.32,.14),Vector3(side*10.5,.66,-4.5))
		Kit.hit(body,Vector3(.16,1.32,3.55),Vector3(side*4,.66,-6.275))
	Kit.hit(body,Vector3(34,1.32,.14),Vector3(0,.66,-30))
	Kit.hit(body,Vector3(4,4,10),Vector3(0,2,-23))
	Kit.hit(body,Vector3(8,3,12),Vector3(0,5.2,-22))
	Kit.hit(body,Vector3(7.25,3,7.8),Vector3(-10.65,1.5,-20))
	Kit.hit(body,Vector3(2.2,1,1.2),Vector3(-12.2,.5,-15.4))
	Kit.hit(body,Vector3(6,.92,2.1),Vector3(3,.46,-14.92))
	Kit.hit(body,Vector3(3,.72,.69),Vector3(1.75,1.28,-14.95))
	Kit.hit(body,Vector3(1.65,.13,2.11),Vector3(4.85,.40,-12.95)).rotation.x=.45
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 2
	shape.height = 9.4
	collision.shape = shape
	collision.position = Vector3(10,4.7,-22)
	body.add_child(collision)
