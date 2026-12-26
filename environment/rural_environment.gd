extends Node3D

const MeshBuilder = preload("res://environment/rural_mesh.gd")
const TerrainShader = preload("res://environment/terrain.gdshader")
const RiverShader = preload("res://environment/river.gdshader")
const ShapeKit = preload("res://shape.gd")
var rng := RandomNumberGenerator.new()
var materials := {}
var plant_material := ShaderMaterial.new()
var grass_material := ShaderMaterial.new()
var solid_material := ShaderMaterial.new()
var terrain_noise := FastNoiseLite.new()
var vegetation_batches:Array[MultiMeshInstance3D]=[]

func _init() -> void:
	rng.seed=34109
	terrain_noise.seed=34109
	terrain_noise.frequency=.038
	plant_material.shader=preload("res://environment/foliage.gdshader")
	plant_material.set_shader_parameter("wind_strength",.022)
	plant_material.set_shader_parameter("flexible_height",2.0)
	grass_material.shader=plant_material.shader
	grass_material.set_shader_parameter("wind_strength",.19)
	solid_material.shader=preload("res://environment/timber.gdshader")

func ground_material(old_color:String) -> Material:
	if materials.has(old_color):return materials[old_color]
	var colors:Dictionary={
		"879757":"626843", "62666b":"555653", "bd9059":"8b7959",
		"59574c":"55544b", "88785c":"80725b", "746b4f":"68624d",
		"926442":"75624d", "684637":"675344", "577e56":"526348",
		"837e7a":"76716a", "a98865":"95816a", "ae9279":"8c795f",
		"766b63":"77736a", "74543a":"695037", "af5141":"766959",
		"9f4939":"705443", "905735":"6d513b", "c04b34":"8d5743"}
	var material:=ShaderMaterial.new()
	material.shader=TerrainShader
	material.set_shader_parameter("base_color",Color(colors.get(old_color,old_color)))
	var kind:int={"62666b":1,"bd9059":2,"926442":3,"74543a":3,"9f4939":3,"905735":3}.get(old_color,0)
	material.set_shader_parameter("surface_kind",kind)
	materials[old_color]=material
	return material

func configure_environment(environment:Environment,sun:DirectionalLight3D) -> void:
	var sky:=Sky.new()
	var atmosphere:=ShaderMaterial.new()
	atmosphere.shader=preload("res://environment/sky.gdshader")
	sky.sky_material=atmosphere
	environment.sky=sky
	environment.background_mode=Environment.BG_SKY
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("b8c5c6")
	environment.ambient_light_energy=.29
	environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled=true
	environment.fog_light_color=Color("9aa8a6")
	environment.fog_density=.0045
	environment.fog_sky_affect=.16
	sun.light_color=Color("ffe2bc")
	sun.light_energy=.77
	sun.rotation_degrees=Vector3(-36,-55,0)
	sun.directional_shadow_max_distance=80
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		environment.ssao_enabled=true
		environment.ssao_radius=1.4
		environment.ssil_enabled=false
		environment.ssr_enabled=true
		environment.volumetric_fog_enabled=true
		environment.volumetric_fog_density=.004
		environment.volumetric_fog_albedo=Color("c3c9c4")
		environment.volumetric_fog_length=70

func apply_quality(quality:int,environment:Environment,sun:DirectionalLight3D) -> void:
	var distance:float=[.60,.83,1.0,1.15][quality]
	for batch in vegetation_batches:
		batch.visibility_range_end=float(batch.get_meta("base_range"))*distance
		if batch.get_meta("is_grass"):
			batch.multimesh.visible_instance_count=roundi(batch.multimesh.instance_count*[.42,.75,1.0,1.0][quality])
	sun.directional_shadow_max_distance=[38.0,60.0,80.0,105.0][quality]
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		environment.ssao_enabled=quality>=1
		environment.ssr_enabled=quality>=2
		environment.volumetric_fog_enabled=quality>=2
		environment.ssil_enabled=quality>=3

func add_mesh(mesh:Mesh,material:Material,where:Vector3,parent:Node3D=self) -> MeshInstance3D:
	var instance:=MeshInstance3D.new()
	instance.mesh=mesh
	instance.material_override=material
	parent.add_child(instance)
	instance.position=where
	return instance

func water() -> void:
	var plane:=PlaneMesh.new()
	plane.size=Vector2(250,12)
	var material:=ShaderMaterial.new()
	material.shader=RiverShader
	add_mesh(plane,material,Vector3(0,-.06,-20))

func pine_mesh() -> Mesh:
	var b:=MeshBuilder.new()
	b.tapered(Vector3.ZERO,Vector3(0,8.2,0),.21,.045,Color("635548"),10)
	for layer in 8:
		var h:=1.5+layer*.86
		var r:=2.05*(1.0-layer/9.3)
		for branch in 8:
			var a:=TAU*branch/8.0+layer*.83+rng.randf_range(-.16,.16)
			var radial:=Vector3(cos(a),0,sin(a))
			var side:=Vector3(-sin(a),0,cos(a))
			var tip:=radial*r*rng.randf_range(.8,1.15)+Vector3.UP*(h-.32)
			var base:=Vector3.UP*(h+.78)
			var c:=Color("364b36").lightened(rng.randf_range(-.04,.1))
			b.triangle(base, tip, radial*r*.52+side*r*.35+Vector3.UP*h,c)
			b.triangle(base, radial*r*.52-side*r*.35+Vector3.UP*h,tip,c.darkened(.13))
			b.triangle(base+Vector3.UP*.38,tip, radial*r*.44+Vector3.UP*(h+.25),c.lightened(.09))
	return b.finish()

func birch_mesh() -> Mesh:
	var b:=MeshBuilder.new()
	b.tapered(Vector3.ZERO,Vector3(.32,7.8,.12),.15,.035,Color("c1bba6"),9)
	for k in 16:
		var h:=.22+k*.43
		var a:=rng.randf()*TAU
		var p:=Vector3(cos(a)*.14+h*.041,h,sin(a)*.14+h*.015)
		b.box(p,Vector3(.08,.07,.18),Color("4b463d"),Basis(Vector3.UP,-a))
	for k in 18:
		var a:=k*2.39
		var h:=3.2+k*.205
		var d:=Vector3(cos(a),0,sin(a))
		var end:=d*rng.randf_range(1.0,1.8)+Vector3(.25,h+1.25,0)
		b.tapered(Vector3(.18,h,0),end,.06,.015,Color("82776a"),6)
		var color:=Color("a4853e").lerp(Color("746f3b"),rng.randf())
		b.crown(end,Vector3(.82,.78,.85)*rng.randf_range(.74,1.18),color,rng)
	b.crown(Vector3(.3,7.65,0),Vector3(.8,1.0,.8),Color("ab9850"),rng)
	return b.finish()

func grass_mesh() -> Mesh:
	var b:=MeshBuilder.new()
	for i in 8:
		var a:=rng.randf()*TAU
		var d:=Vector3(cos(a),0,sin(a))
		var side:=Vector3(-d.z,0,d.x)*rng.randf_range(.018,.04)
		var base:=d*rng.randf_range(.015,.14)
		var h:=rng.randf_range(.22,.62)
		var tip:=base+d*h*.42+Vector3.UP*h
		var mid:=base+d*h*.12+Vector3.UP*h*.52
		var c:=Color("747b42").lerp(Color("a28b52"),rng.randf())
		b.quad(base-side,base+side,mid+side*.6,mid-side*.6,c.darkened(.18))
		b.triangle(mid-side*.6,mid+side*.6,tip,c)
	return b.finish()

func scatter(mesh:Mesh,transforms:Array[Transform3D],material:Material,range_end:float,shadow:bool) -> void:
	if transforms.is_empty():return
	var multimesh:=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=mesh
	multimesh.instance_count=transforms.size()
	for i in transforms.size():multimesh.set_instance_transform(i,transforms[i])
	var instance:=MultiMeshInstance3D.new()
	instance.multimesh=multimesh
	instance.material_override=material
	instance.visibility_range_end=range_end
	instance.visibility_range_end_margin=12
	if not shadow:instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.set_meta("base_range",range_end)
	instance.set_meta("is_grass",not shadow)
	add_child(instance)
	vegetation_batches.append(instance)

func hill_height(x:float,z:float) -> float:
	var edge:=smoothstep(33.0,49.0,absf(x))
	var river_bank:=smoothstep(6.0,16.0,absf(z+20))
	return edge*river_bank*(3.6+terrain_noise.get_noise_2d(x,z)*3.2+sin(x*.07+z*.035)*2.1)

func hills() -> void:
	# Only the outer landscape changes elevation. Delivery lanes retain exact collision geometry.
	for side in [-1,1]:
		for z0 in [-124.0, -14.0]:
			var z1:float=-26.0 if z0<-100 else 124.0
			var surface:=SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			var xmin:float=33.0 if side>0 else -125.0
			var xmax:float=125.0 if side>0 else -33.0
			for xi in range(roundi((xmax-xmin)/3.0)):
				for zi in range(ceili((z1-z0)/3.0)):
					var x:=xmin+xi*3.0
					var z:float=z0+zi*3.0
					var xx:=minf(x+3.0,xmax)
					var zz:=minf(z+3.0,z1)
					for p in [Vector2(x,z),Vector2(xx,z),Vector2(x,zz),Vector2(xx,z),Vector2(xx,zz),Vector2(x,zz)]:
						surface.add_vertex(Vector3(p.x,hill_height(p.x,p.y)-.018,p.y))
			surface.generate_normals()
			var instance:=add_mesh(surface.commit(),ground_material("879757"),Vector3.ZERO)
			instance.create_trimesh_collision()

func vegetation() -> void:
	var pine:=pine_mesh()
	var birch:=birch_mesh()
	var grass:=grass_mesh()
	for z0 in range(-95,78,20):
		for x0 in [-74,-54,-34,-14,14,34,54,74]:
			var pines:Array[Transform3D]=[]
			var birches:Array[Transform3D]=[]
			var grasses:Array[Transform3D]=[]
			for i in 15:
				var x:=float(x0)+rng.randf_range(-9,9)
				var z:=float(z0)+rng.randf_range(-9,9)
				if absf(z+20)<8 or absf(x)<5 or absf(x-10)<4:continue
				if z>-14 and z<18 and absf(x)<35:continue
				if z<-28 and z>-55 and absf(x)<33:continue
				var scale:=rng.randf_range(.65,1.25)
				var t:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale),Vector3(x,hill_height(x,z),z))
				if absf(x)<55 and z>-75:tree_collision(t)
				if rng.randf()<.28:birches.append(t)
				else:pines.append(t)
			for i in 180:
				var x:=float(x0)+rng.randf_range(-10,10)
				var z:=float(z0)+rng.randf_range(-10,10)
				if absf(x)<4.25 or absf(x-10)<3.15 or absf(z+20)<6.0:continue
				if z>-9 and z<9 and x>-33 and x<-4:continue
				if z<-35 and z>-53 and (absf(x)<4.0 or absf(x-24)<4.0):continue
				var scale:=rng.randf_range(.45,1.25)
				grasses.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale),Vector3(x,hill_height(x,z)+.02,z)))
			scatter(pine,pines,plant_material,155,true)
			scatter(birch,birches,plant_material,115,true)
			scatter(grass,grasses,grass_material,43,false)

func tree_collision(t:Transform3D) -> void:
	var body:=StaticBody3D.new()
	add_child(body)
	body.position=t.origin
	var shape:=CylinderShape3D.new()
	shape.radius=.18*t.basis.get_scale().x
	shape.height=2.8*t.basis.get_scale().y
	var collision:=CollisionShape3D.new()
	collision.shape=shape
	collision.position.y=shape.height*.5
	body.add_child(collision)

func roadside() -> void:
	var pine:=pine_mesh()
	var birch:=birch_mesh()
	var grasses:Array[Transform3D]=[]
	var trees:Array[Transform3D]=[]
	var birches:Array[Transform3D]=[]
	for p in [Vector3(-19,0,-12),Vector3(-18,0,9),Vector3(-22,0,-11),Vector3(19,0,-11),Vector3(17,0,-30),Vector3(-7,0,-32),Vector3(-8,0,-55),Vector3(16,0,-52),Vector3(-22,0,-31),Vector3(20,0,-57)]:
		var size:=rng.randf_range(.85,1.14)
		var t:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),p)
		tree_collision(t)
		if rng.randf()<.5:trees.append(t)
		else:birches.append(t)
	scatter(pine,trees,plant_material,100,true)
	scatter(birch,birches,plant_material,100,true)
	for z0 in [-56,-36,-8,12,32]:
		grasses.clear()
		for k in 540:
			var z:float=z0+rng.randf_range(-9.8,9.8)
			if absf(z+20)<6.1:continue
			var x:float=[-4.9,4.9,14.4,-12.4][k%4]+rng.randf_range(-.62,.62)
			if z>-8 and z<9 and x<0:continue
			var scale:=rng.randf_range(.55,1.35)
			grasses.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale),Vector3(x,.017,z)))
		scatter(grass_mesh(),grasses,grass_material,44,false)
	var b:=MeshBuilder.new()
	var pole_color:=Color("6c5948")
	var pole_positions: Array[Vector3] = []
	for z:float in [14.0,-3.0,-12.0,-29.0,-46.0,-63.0]:
		var p:=Vector3(14.4,0,z)
		pole_positions.append(p)
		b.tapered(p,p+Vector3.UP*6.4,.15,.095,pole_color,9)
		b.box(p+Vector3.UP*5.96,Vector3(1.65,.13,.15),pole_color.darkened(.13))
		for x in [-.67,.67]:b.box(p+Vector3(x,6.12,0),Vector3(.14,.28,.14),Color("a8afa5"))
		var t:=Transform3D(Basis.IDENTITY,p)
		tree_collision(t)
	for i in range(1,pole_positions.size()):
		var start:=pole_positions[i-1]+Vector3.UP*6.23
		var end:=pole_positions[i]+Vector3.UP*6.23
		for x in [-.67,.67]:
			for k in 12:
				var a:=k/12.0
				var c:=(k+1)/12.0
				var offset:=Vector3(x,0,0)
				b.tapered(start.lerp(end,a)+offset-Vector3.UP*sin(a*PI)*.88,start.lerp(end,c)+offset-Vector3.UP*sin(c*PI)*.88,.022,.022,Color("484640"),4)
	add_mesh(b.finish(),solid_material,Vector3.ZERO)

func timber_house(where:Vector3,angle:float,is_post:bool) -> void:
	var body:=StaticBody3D.new()
	add_child(body)
	body.position=where
	body.rotation.y=angle
	ShapeKit.hit(body,Vector3(8.0,3.15,5.2),Vector3(0,1.575,0))
	var b:=MeshBuilder.new()
	var wood:=Color("526a65") if is_post else Color("7a6d55")
	var trim:=Color("b2a183")
	var roof:=Color("655750")
	b.box(Vector3(0,.18,0),Vector3(8.25,.36,5.4),Color("77756b"))
	for x in range(40):
		var px:=-3.9+x*.2
		var c:=wood.lightened(rng.randf_range(-.09,.12))
		for side in [-1,1]:b.box(Vector3(px,1.76,side*2.60),Vector3(.194,2.80,.14),c)
	for z in range(26):
		for side in [-1,1]:b.box(Vector3(side*4,1.76,-2.5+z*.2),Vector3(.14,2.8,.194),wood.lightened(rng.randf_range(-.10,.10)))
	for side in [-1,1]:
		b.triangle(Vector3(-4,3.14,side*2.6),Vector3(0,4.62,side*2.6),Vector3(4,3.14,side*2.6),wood.darkened(.09))
		for z in range(21):
			var tilt:=Basis(Vector3(0,0,1),-side*.355)
			b.box(Vector3(side*2.06,3.89,-2.95+z*.295),Vector3(4.62,.105,.305),roof.lightened(rng.randf_range(-.11,.16)),tilt)
		b.box(Vector3(side*4.04,1.76,2.69),Vector3(.19,2.8,.19),trim)
		b.box(Vector3(side*4.04,1.76,-2.69),Vector3(.19,2.8,.19),trim)
	b.box(Vector3(0,4.69,0),Vector3(.22,.15,6.12),roof.darkened(.12))
	b.box(Vector3(2.5,4.45,-1.28),Vector3(.58,1.75,.63),Color("7a6252"))
	b.box(Vector3(2.5,5.36,-1.28),Vector3(.66,.16,.71),Color("4b4945"))
	for x in [-2.45,2.45]:
		b.box(Vector3(x,1.86,2.71),Vector3(1.52,1.56,.16),trim)
		b.box(Vector3(x,1.86,2.807),Vector3(1.27,1.3,.06),Color("494945"))
		b.box(Vector3(x,1.86,2.87),Vector3(.09,1.37,.1),trim)
		b.box(Vector3(x,1.86,2.87),Vector3(1.32,.09,.1),trim)
		b.box(Vector3(x,1.08,2.86),Vector3(1.66,.10,.35),trim.darkened(.08))
	b.box(Vector3(0,1.43,2.72),Vector3(1.22,2.18,.19),trim.darkened(.23))
	for j in 6:b.box(Vector3(-.48+j*.192,1.43,2.84),Vector3(.184,2.06,.08),Color("795c43").lightened(rng.randf_range(-.1,.1)))
	b.box(Vector3(.40,1.34,2.94),Vector3(.13,.065,.09),Color("363a38"))
	b.box(Vector3(0,.20,3.2),Vector3(2.65,.4,1.45),trim.darkened(.35))
	for j in 3:b.box(Vector3(0,.06+j*.075,4.0-j*.23),Vector3(2.6,.12+j*.15,.27),trim.darkened(.24))
	for x in [-1.25,1.25]:
		b.box(Vector3(x,1.72,3.64),Vector3(.16,2.64,.18),trim.darkened(.14))
		b.box(Vector3(x,.92,3.33),Vector3(.13,.12,.85),trim)
	b.box(Vector3(0,3.06,3.28),Vector3(3.14,.16,1.65),roof,Basis(Vector3.RIGHT,.12))
	add_mesh(b.finish(),solid_material,Vector3.ZERO,body)
	ShapeKit.hit(body,Vector3(2.65,.40,1.45),Vector3(0,.20,3.2))
	var glass_mat:=StandardMaterial3D.new()
	glass_mat.albedo_color=Color("a78750")
	glass_mat.emission_enabled=true
	glass_mat.emission=Color("e9b367")
	glass_mat.emission_energy_multiplier=.38
	glass_mat.roughness=.35
	var glass:=BoxMesh.new()
	glass.size=Vector3(.55,.55,.045)
	for x in [-2.45,2.45]:
		for xx in [-.31,.31]:
			for yy in [-.31,.31]:add_mesh(glass,glass_mat,Vector3(x+xx,1.86+yy,2.855),body)
	if is_post:
		var sign_mesh:=BoxMesh.new()
		sign_mesh.size=Vector3(2.8,.52,.11)
		var sign_mat:=StandardMaterial3D.new()
		sign_mat.albedo_color=Color("354d59")
		add_mesh(sign_mesh,sign_mat,Vector3(0,3.20,3.72),body)
		var sign_label:=Label3D.new()
		sign_label.text="ПОЧТА"
		sign_label.font_size=60
		sign_label.pixel_size=.007
		sign_label.modulate=Color("ece0c2")
		sign_label.outline_size=0
		body.add_child(sign_label)
		sign_label.position=Vector3(0,3.20,3.783)

func bridge() -> void:
	var b:=MeshBuilder.new()
	for k in 36:
		var z:=-26.0+k*.342
		b.box(Vector3(10,-.065,z),Vector3(6,.17,.337),Color("806c50").lightened(rng.randf_range(-.12,.10)))
	for side in [-1,1]:
		var x:float=10+side*2.88
		b.box(Vector3(x,-.25,-20),Vector3(.32,.43,12.4),Color("534f43"))
		for k in 6:
			var z:=-25.85+k*2.34
			b.box(Vector3(x,.51,z),Vector3(.15,1.02,.16),Color("6e5f49"))
		b.box(Vector3(x,.88,-20),Vector3(.21,.14,12),Color("75664e"))
		b.box(Vector3(x,.43,-20),Vector3(.13,.11,12),Color("675a47"))
		var rail:=StaticBody3D.new()
		add_child(rail)
		rail.position=Vector3(x,.5,-20)
		ShapeKit.hit(rail,Vector3(.21,1.0,12.0))
	add_mesh(b.finish(),solid_material,Vector3.ZERO)

func river_stones() -> void:
	var b:=MeshBuilder.new()
	for side in [-1,1]:
		for k in 110:
			var x:=rng.randf_range(-47,47)
			if absf(x)<4.5 or absf(x-10)<3.3:continue
			var z:float=-20+side*rng.randf_range(5.8,7.15)
			var r:=rng.randf_range(.12,.43)
			var center:=Vector3(x,maxf(0.0,hill_height(x,z))-.015,z)
			b.crown(center,Vector3(r,r*.68,r*rng.randf_range(.7,1.6)),Color("77786d").lightened(rng.randf_range(-.12,.10)),rng)
	add_mesh(b.finish(),solid_material,Vector3.ZERO)

func service_props() -> void:
	var b:=MeshBuilder.new()
	var wood:=Color("765a41")
	var dark:=Color("4b4135")
	var desk:=Vector3(-3,0,2)
	b.box(desk+Vector3.UP*.49,Vector3(1.65,.88,.86),wood.darkened(.13))
	b.box(desk+Vector3.UP*.94,Vector3(1.8,.12,1.0),wood.lightened(.10))
	for side in [-1,1]:
		b.box(desk+Vector3(side*.75,.47,.44),Vector3(.10,.82,.055),dark)
		for row in 2:
			b.box(desk+Vector3(side*.40,.35+row*.34,.445),Vector3(.62,.27,.07),wood.lightened(.08*row))
			b.box(desk+Vector3(side*.40,.35+row*.34,.495),Vector3(.16,.045,.045),Color("414743"))
	var bench:=Vector3(-4,0,7)
	for side in [-1,1]:
		b.box(bench+Vector3(side*.7,.19,0),Vector3(.16,.38,.48),dark)
	for slat in 3:b.box(bench+Vector3(0,.44,-.23+slat*.23),Vector3(2,.08,.20),wood.lightened(.06*slat))
	add_mesh(b.finish(),solid_material,Vector3.ZERO)

func build() -> void:
	water()
	bridge()
	hills()
	river_stones()
	vegetation()
	roadside()
	service_props()
	timber_house(Vector3(-14.5,.04,-4.8),PI/2,true)
	timber_house(Vector3(-11,0,-45),PI/2,false)
	timber_house(Vector3(32,0,-55),-PI/2,false)
