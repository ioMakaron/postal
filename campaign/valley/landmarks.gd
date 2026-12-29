extends Node3D
const Kit=preload("res://shape.gd")
const MODELS=["bus_stop","lookout","boathouse","water_tower","silos","winch","windpump","elevator","windmill"]
const TITLES=["Остановка у почты","Лесная вышка","Лодочная станция","Водонапорная башня","Парные силосы","Паромная лебёдка","Ветронасос","Элеватор","Ветряная мельница"]
const RANGE=[12.,27.,17.,27.,25.,16.,23.,23.,28.]
var bodies:Array[StaticBody3D]=[]
var centers:Array[Vector3]=[]
var valley

func setup(world):
	valley=world
	for i in MODELS.size():
		var pair=world.network.landmarks[i]
		var b=StaticBody3D.new()
		b.name=MODELS[i]
		b.position=world.xyz(pair)
		b.rotation.y=pair[2]
		add_child(b)
		bodies.append(b)
		centers.append(Vector3(b.position.x,0,b.position.z))
		var model=load("res://campaign/valley/"+MODELS[i]+".glb").instantiate()
		b.add_child(model)
		var mesh=model.find_children("*","MeshInstance3D",true,false)[0]
		mesh.material_override=world.effects.steel if i in [3,4,5,7] else world.effects.timber
		mesh.visibility_range_end=2700
		if i in [6,8]:
			var moving=ShaderMaterial.new()
			moving.shader=preload("res://campaign/valley/rotor.gdshader")
			moving.set_shader_parameter("pump",i==6)
			world.effects.set_tiles(moving,i==6)
			mesh.material_override=moving
			mesh.extra_cull_margin=4.
		match i:
			0:
				Kit.hit(b,Vector3(5,2.4,.18),Vector3(0,1.2,-1))
				for side in [-1,1]:Kit.hit(b,Vector3(.18,2.4,2.3),Vector3(2.28*side,1.2,0))
				Kit.hit(b,Vector3(4,.57,.53),Vector3(0,.28,-.48))
			1:Kit.hit(b,Vector3(6,10,6.4),Vector3(0,5,0))
			2:Kit.hit(b,Vector3(6.6,4.6,7.6),Vector3(0,2.3,0))
			3:Kit.hit(b,Vector3(7,8,7),Vector3(0,4,0))
			4:
				for side in [-1,1]:Kit.hit(b,Vector3(5,12,5),Vector3(side*3.1,6,0))
			5:Kit.hit(b,Vector3(9,3.8,4.4),Vector3(0,1.9,0))
			6:Kit.hit(b,Vector3(4.5,6,4.5),Vector3(0,3,0))
			7:Kit.hit(b,Vector3(11.6,5,8),Vector3(0,2.5,0))
			8:Kit.hit(b,Vector3(8,10,8),Vector3(0,5,0))

func visit(i:int):
	var b=bodies[i]
	var yaw=b.rotation.y+[.38,.33,.41,-.35,-.3,.35,-.48,.33,.28][i]
	valley.jump(b.position+Vector3.BACK.rotated(Vector3.UP,yaw)*9.)
	valley.heading=yaw
	valley.pitch=-.17
	valley.distance=RANGE[i]-8.
	valley.focus.y=b.position.y+[1.35,7.2,2.8,7.7,6.,3.,6.8,5.6,8.7][i]
	valley.view_lift=valley.focus.y-valley.surface(valley.focus)-1.6
	valley.update_view()

func blocked(p:Vector3,r:float)->bool:
	for c in centers:
		if absf(p.x-c.x)<r and absf(p.z-c.z)<r:return true
	return false
