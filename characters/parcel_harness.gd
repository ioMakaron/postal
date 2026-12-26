extends RefCounted

const MeshBuilder=preload("res://environment/rural_mesh.gd")
static var leather:StandardMaterial3D
static var metal:StandardMaterial3D

func build(dimensions:Vector3)->Node3D:
	var root:=Node3D.new()
	root.name="CargoHarness"
	if leather==null:
		leather=StandardMaterial3D.new()
		leather.albedo_color=Color("89663d")
		leather.albedo_texture=load("res://characters/textures/leather_albedo.jpg")
		leather.normal_enabled=true
		leather.normal_texture=load("res://characters/textures/leather_normal.jpg")
		leather.normal_scale=.28
		leather.roughness=.74
		leather.uv1_triplanar=true
		leather.uv1_scale=Vector3.ONE*3.0
		metal=StandardMaterial3D.new()
		metal.albedo_color=Color("b29b6d")
		metal.metallic=.63
		metal.roughness=.46
	var strips:=MeshBuilder.new()
	var buckles:=MeshBuilder.new()
	var d:=dimensions
	var width:=clampf(d.x*.13,.035,.065)
	var anchors:Array=[0.0] if d.x<.44 else [-d.x*.24,d.x*.24]
	for x in anchors:
		# Four contiguous segments wrap the actual parcel size.
		for side in [-1,1]:
			strips.box(Vector3(x,0,side*(d.z*.5+.004)),Vector3(width,d.y+.016,.010),Color.WHITE)
			strips.box(Vector3(x,side*(d.y*.5+.005),0),Vector3(width,.010,d.z+.014),Color.WHITE)
		var outer_z:=d.z*.5+.017
		var y:=d.y*.12
		for side in [-1,1]:
			buckles.box(Vector3(x+side*width*.60,y,outer_z),Vector3(.008,.066,.013),Color.WHITE)
			buckles.box(Vector3(x,y+side*.029,outer_z),Vector3(width*1.25,.009,.013),Color.WHITE)
		buckles.box(Vector3(x,y,outer_z+.004),Vector3(width*1.04,.008,.010),Color.WHITE)
		# Strap end sits below the buckle, with the original wrapping tape untouched.
		strips.box(Vector3(x,y-.054,outer_z+.003),Vector3(width*.86,.048,.009),Color.WHITE)
	for pair in [[strips.finish(),leather],[buckles.finish(),metal]]:
		var instance:=MeshInstance3D.new()
		instance.mesh=pair[0]
		instance.material_override=pair[1]
		root.add_child(instance)
	return root
