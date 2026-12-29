extends Node3D
## Metres. Source geometry and atlas in source/valley/build_post.py.
const Kit = preload("res://shape.gd")

func _ready() -> void:
	var body := StaticBody3D.new()
	body.name = "PostalBuildings"
	add_child(body)
	for x in [-9.0,0.0,9.0]:
		Kit.hit(body,Vector3(.17,3.8,7),Vector3(x,1.9,-19.5))
	Kit.hit(body,Vector3(18,3.8,.17),Vector3(0,1.9,-23))
	Kit.hit(body,Vector3(18,.3,7),Vector3(0,3.78,-19.5))
	Kit.hit(body,Vector3(9,.75,7),Vector3(-4.5,.375,-19.5))
	Kit.hit(body,Vector3(9,.76,9.25),Vector3(4.5,.38,-18.375))
	for side in [-1,1]:
		Kit.hit(body,Vector3(3.6,3.05,.2),Vector3(-4.5+side*2.7,2.275,-16))
		Kit.hit(body,Vector3(.16,3.9,.16),Vector3(-4.5+side*1.74,1.95,-14.14))
		Kit.hit(body,Vector3(.14,1.35,1.5),Vector3(-4.5+side*1.74,.675,-13.45))
		Kit.hit(body,Vector3(2.5,2.95,.5),Vector3(4.5+side*3.25,2.235,-15.86))
		Kit.hit(body,Vector3(2.08,2.6,.8),Vector3(4.45+side*3.35,2.04,-21))
	Kit.hit(body,Vector3(1.8,.5,.18),Vector3(-4.5,3.55,-16))
	Kit.hit(body,Vector3(4.7,1.12,.98),Vector3(-4.5,1.3,-20))
	Kit.hit(body,Vector3(3.75,.72,2),Vector3(-4.5,.36,-15))
	Kit.hit(body,Vector3(3.6,.08,1.60),Vector3(-4.5,.325,-13.3)).rotation.x=.475
	Kit.hit(body,Vector3(1.85,.08,3.10),Vector3(7.5,.34,-12.25)).rotation.x=.24
	Kit.hit(body,Vector3(2.1,1.02,.58),Vector3(1.7,1.27,-14.4))
