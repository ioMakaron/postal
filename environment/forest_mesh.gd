extends RefCounted

const MeshBuilder=preload("res://environment/rural_mesh.gd")
const Atlas=preload("res://environment/textures/foliage_atlas.png")
const CardShader=preload("res://environment/foliage_cards.gdshader")
var cards_material:=ShaderMaterial.new()
var library

func _init(material_library)->void:
	library=material_library
	cards_material.shader=CardShader
	cards_material.set_shader_parameter("atlas",Atlas)

func card(surface:SurfaceTool,root:Vector3,tip:Vector3,side:Vector3,width:float,birch:bool,color:Color)->void:
	var tangent:=(tip-root).normalized()
	var across:=(side-tangent*side.dot(tangent)).normalized()*width*.5
	var points:=[root-across,root+across,tip+across,tip-across]
	var left:=.506 if birch else .006
	var right:=.994 if birch else .494
	var uv:=[Vector2(left,.994),Vector2(right,.994),Vector2(right,.006),Vector2(left,.006)]
	var normal:=(Vector3.UP*.62+tangent*.38).normalized()
	for i in [0,1,2,0,2,3]:
		surface.set_normal(normal)
		surface.set_uv(uv[i])
		surface.set_color(color)
		surface.add_vertex(points[i])

func spray(surface:SurfaceTool,root:Vector3,tip:Vector3,width:float,birch:bool,color:Color,crossed:bool)->void:
	var axis:=(tip-root).normalized()
	var side:=axis.cross(Vector3.UP)
	if side.length_squared()<.04:side=axis.cross(Vector3.FORWARD)
	side=side.normalized()
	card(surface,root,tip,side,width,birch,color)
	if crossed:card(surface,root,tip,side.rotated(axis,1.05),width*.91,birch,color.darkened(.05))

func assemble(trunks,leaves:SurfaceTool,birch:bool)->ArrayMesh:
	var mesh:ArrayMesh=trunks.finish()
	mesh.surface_set_material(0,library.structure("birch" if birch else "bark"))
	leaves.commit(mesh)
	mesh.surface_set_material(1,cards_material)
	return mesh

func pine(seed:int,low_detail:bool)->ArrayMesh:
	var random:=RandomNumberGenerator.new()
	random.seed=seed
	var trunks:=MeshBuilder.new()
	var leaves:=SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var height:=random.randf_range(8.7,10.2)
	var lean:=Vector3(random.randf_range(-.34,.34),0,random.randf_range(-.31,.31))
	var rings:=8 if low_detail else 15
	for i in rings:
		var a:=float(i)/rings
		var b:=float(i+1)/rings
		trunks.tapered(lean*a*a+Vector3.UP*height*a,lean*b*b+Vector3.UP*height*b,.24*(1.0-a)+.018,.24*(1.0-b)+.018,Color("716049"),7 if low_detail else 12)
	var tiers:=9 if low_detail else 11
	var branch_count:=7 if low_detail else 8
	for tier in tiers:
		var level:=float(tier)/tiers
		var y:=height*(.18+level*.76)
		var radius:=2.62*pow(1.0-level,.86)+.12
		var root:=lean*pow(y/height,2.0)+Vector3.UP*y
		for branch in branch_count:
			var angle:=TAU*branch/branch_count+tier*1.77+random.randf_range(-.24,.24)
			var dir:=Vector3(cos(angle),0,sin(angle))
			var side:=Vector3(-dir.z,0,dir.x)
			var length:=radius*random.randf_range(.76,1.16)
			var endpoint:=root+dir*length+Vector3.UP*(.20-level*.16+random.randf_range(-.18,.15))
			var mid:=root.lerp(endpoint,.52)-Vector3.UP*.07
			if not low_detail:
				trunks.tapered(root,mid,.055*(1.0-level)+.012,.025,Color("6c5947"),6)
				trunks.tapered(mid,endpoint,.025,.004,Color("6c5947"),5)
			var tint:=Color.WHITE.lerp(Color("c0d0a4"),random.randf_range(.05,.46))
			var tip:=endpoint+Vector3.UP*.31
			spray(leaves,root+dir*length*.11,tip,length*(1.02 if low_detail else .78),false,tint,true)
			if not low_detail:
				for flank in [-1,1]:
					var twig_root:=root+dir*length*.44
					var twig_tip:Vector3=endpoint+side*flank*length*.31+Vector3.UP*random.randf_range(.18,.48)
					spray(leaves,twig_root,twig_tip,length*.39,false,tint.lightened(.025),true)
	for angle in [0.0,1.57]:
		var tip:=Vector3.UP*height+lean
		card(leaves,tip-Vector3.UP*1.5,tip,Vector3(cos(angle),0,sin(angle)),.85,false,Color.WHITE)
	return assemble(trunks,leaves,false)

func birch(seed:int,low_detail:bool)->ArrayMesh:
	var random:=RandomNumberGenerator.new()
	random.seed=seed
	var trunks:=MeshBuilder.new()
	var leaves:=SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var height:=random.randf_range(8.5,10.0)
	var lean:=Vector3(random.randf_range(-.6,.6),0,random.randf_range(-.4,.4))
	var ring_count:=8 if low_detail else 14
	for i in ring_count:
		var a:=float(i)/ring_count
		var b:=float(i+1)/ring_count
		trunks.tapered(lean*a*a+Vector3.UP*height*a,lean*b*b+Vector3.UP*height*b,.17*(1-a)+.012,.17*(1-b)+.012,Color("d2cbb8"),8 if low_detail else 12)
	var branches:=17 if low_detail else 30
	for index in branches:
		var level:=float(index)/branches
		var y:=height*(.34+level*.58)
		var root:=lean*pow(y/height,2.0)+Vector3.UP*y
		var angle:=index*2.399+random.randf_range(-.25,.25)
		var outward:=Vector3(cos(angle),0,sin(angle))
		var side:=Vector3(-outward.z,0,outward.x)
		var radius:=((1.0-level)*1.80+.35)*random.randf_range(.72,1.18)
		var mid:=root+outward*radius*.53+Vector3.UP*.42
		var tip:=root+outward*radius+Vector3.UP*random.randf_range(.90,1.65)
		trunks.tapered(root,mid,.060*(1.0-level)+.008,.022,Color("b9b09d"),6)
		trunks.tapered(mid,tip,.022,.003,Color("b9b09d"),5)
		var tint:=Color.WHITE.lerp(Color("e4b66e"),random.randf_range(.12,.43))
		spray(leaves,mid,tip+Vector3.UP*.3,radius*.92+.45,true,tint,true)
		if not low_detail:
			for flank in [-1,1]:
				var twig:=mid+outward*radius*.19
				var twig_tip:Vector3=tip+side*flank*radius*.42+Vector3.UP*random.randf_range(-.21,.38)
				spray(leaves,twig,twig_tip,radius*.74+.28,true,tint, true)
	for angle in [0.0,1.57,2.9]:
		var tip:=lean+Vector3.UP*(height+.3)
		card(leaves,tip-Vector3.UP*1.95,tip,Vector3(cos(angle),0,sin(angle)),1.28,true,Color.WHITE)
	return assemble(trunks,leaves,true)

func shrub(seed:int)->ArrayMesh:
	var random:=RandomNumberGenerator.new()
	random.seed=seed
	var trunks:=MeshBuilder.new()
	var leaves:=SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var a:=i*2.399
		var root:=Vector3(cos(a)*.09,.02,sin(a)*.09)
		var tip:=Vector3(cos(a)*random.randf_range(.25,.68),random.randf_range(.45,.95),sin(a)*random.randf_range(.25,.68))
		trunks.tapered(root,tip,.015,.002,Color("6b6045"),5)
		spray(leaves,root+Vector3.UP*.18,tip,.44,true,Color("b4b98c"),true)
	return assemble(trunks,leaves,false)
