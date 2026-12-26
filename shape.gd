class_name ShapeKit extends RefCounted

static func piece(parent:Node3D, pos:Vector3, size:Vector3, color:String, kind:int=0) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	if kind==0:
		var b:=BoxMesh.new()
		b.size=size
		n.mesh=b
	elif kind==1:
		var s:=SphereMesh.new()
		s.radial_segments=10
		s.rings=5
		n.mesh=s
		n.scale=size
	else:
		var c:=CylinderMesh.new()
		c.radial_segments=10
		c.height=1
		c.top_radius=0 if kind==2 else 0.5
		n.mesh=c
		n.scale=size
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.roughness=0.88
	n.material_override=mat
	parent.add_child(n)
	n.position=pos
	return n

static func hit(parent:CollisionObject3D, size:Vector3, pos:=Vector3.ZERO) -> CollisionShape3D:
	var n:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=size
	n.shape=box
	parent.add_child(n)
	n.position=pos
	return n

static func signpost(parent:Node3D, p:Vector3, title:String) -> void:
	piece(parent,p+Vector3.UP,Vector3(.09,2,.09),"624738")
	var tag:=Label3D.new()
	parent.add_child(tag)
	tag.text=title
	tag.font_size=44
	tag.pixel_size=.0055
	tag.outline_size=8
	tag.modulate=Color("fff1cc")
	tag.outline_modulate=Color("1c3045")
	tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	tag.position=p+Vector3.UP*2.25
	tag.visibility_range_end=42


