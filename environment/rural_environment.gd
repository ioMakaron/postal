extends Node3D

const MeshBuilder = preload("res://environment/rural_mesh.gd")
const PBRMaterials = preload("res://environment/pbr_materials.gd")
const ForestMesh = preload("res://environment/forest_mesh.gd")
const RiverShader = preload("res://environment/river.gdshader")
const RiverEffects = preload("res://environment/river_effects.gd")
const ShapeKit = preload("res://shape.gd")
var rng := RandomNumberGenerator.new()
var library:=PBRMaterials.new()
var forest=ForestMesh.new(library)
var grass_material := ShaderMaterial.new()
var solid_material:ShaderMaterial
var water_effects:Node3D
var evergreen:Mesh
var evergreen_lod:Mesh
var birch:Mesh
var birch_lod:Mesh
var terrain_noise := FastNoiseLite.new()
var vegetation_batches:Array[MultiMeshInstance3D]=[]

func _init() -> void:
	rng.seed=34109
	terrain_noise.seed=34109
	terrain_noise.frequency=.038
	grass_material.shader=preload("res://environment/foliage.gdshader")
	grass_material.set_shader_parameter("wind_strength",.19)
	solid_material=library.structure("wood")

func ground_material(old_color:String) -> Material:
	return library.terrain(old_color)

func configure_environment(environment:Environment,sun:DirectionalLight3D) -> void:
	var sky:=Sky.new()
	var atmosphere:=PanoramaSkyMaterial.new()
	atmosphere.panorama=preload("res://environment/textures/evening_sky.hdr")
	atmosphere.energy_multiplier=.23
	sky.sky_material=atmosphere
	environment.sky=sky
	environment.background_mode=Environment.BG_SKY
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("b7c1c3")
	environment.ambient_light_energy=.43
	environment.ambient_light_sky_contribution=.25
	environment.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	environment.sky_rotation=Vector3(0,deg_to_rad(38.0),0)
	environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled=true
	environment.fog_light_color=Color("9aa4a2")
	environment.fog_density=.0029
	environment.fog_sky_affect=.11
	sun.light_color=Color("ffd4a4")
	sun.light_energy=.77
	sun.rotation_degrees=Vector3(-25,67,0)
	sun.shadow_bias=.17
	sun.shadow_normal_bias=1.35
	sun.light_angular_distance=.42
	environment.adjustment_enabled=true
	environment.adjustment_contrast=1.06
	environment.adjustment_saturation=.89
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
	var distance:float=[.64,.85,1.0,1.12][quality]
	library.apply_quality(quality)
	if is_instance_valid(water_effects):water_effects.quality=quality
	for batch in vegetation_batches:
		batch.visibility_range_end=float(batch.get_meta("base_range"))*distance
		batch.visibility_range_begin=float(batch.get_meta("base_start"))*distance
		if batch.get_meta("is_grass"):
			batch.multimesh.visible_instance_count=roundi(batch.multimesh.instance_count*[.35,.67,1.0,1.0][quality])
	sun.directional_shadow_max_distance=[38.0,60.0,80.0,105.0][quality]
	for glow:OmniLight3D in find_children("*","OmniLight3D",true,false):
		glow.shadow_enabled=quality>=2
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

func water(level:float) -> void:
	var plane:=PlaneMesh.new()
	plane.size=Vector2(250,12)
	var material:=ShaderMaterial.new()
	material.shader=RiverShader
	material.set_shader_parameter("sky_map",preload("res://environment/textures/evening_sky.hdr"))
	add_mesh(plane,material,Vector3(0,level,-20))
	water_effects=RiverEffects.new()
	add_child(water_effects)
	water_effects.setup(material,level)

func grass_mesh() -> Mesh:
	var b:=MeshBuilder.new()
	for i in 16:
		var a:=rng.randf()*TAU
		var d:=Vector3(cos(a),0,sin(a))
		var side:=Vector3(-d.z,0,d.x)*rng.randf_range(.010,.028)
		var base:=d*rng.randf_range(.015,.14)
		var h:=rng.randf_range(.19,.62)
		var tip:=base+d*h*.42+Vector3.UP*h
		var low:=base+d*h*.045+Vector3.UP*h*.33
		var mid:=base+d*h*.19+Vector3.UP*h*.69
		var c:=Color("666c35").lerp(Color("b29b52"),rng.randf())
		b.quad(base-side*.62,base+side*.62,low+side,low-side,c.darkened(.24))
		b.quad(low-side,low+side,mid+side*.55,mid-side*.55,c)
		b.triangle(mid-side*.55,mid+side*.55,tip,c.lightened(.12))
	return b.finish()

func scatter(mesh:Mesh,transforms:Array[Transform3D],material:Material,range_end:float,shadow:bool,range_start:=0.0,is_grass:=false) -> void:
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
	instance.visibility_range_begin=range_start
	instance.visibility_range_end_margin=3
	instance.visibility_range_begin_margin=3
	if not shadow:instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.set_meta("base_range",range_end)
	instance.set_meta("base_start",range_start)
	instance.set_meta("is_grass",is_grass)
	add_child(instance)
	vegetation_batches.append(instance)

func scatter_trees(mesh:Mesh,lod:Mesh,transforms:Array[Transform3D],range_end:float)->void:
	var split:=minf(43.0,range_end*.5)
	scatter(mesh,transforms,null,split,true)
	scatter(lod,transforms,null,range_end,false,split)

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

func slope_height(x:float,z:float)->float:
	# Three grades remain available for the balance trials. Cross-slope transitions
	# connect their shoulders and the former suspended backs into one embankment.
	var lane:=clampf((x-19.0)/6.0,0.0,2.0)
	var lower:=floori(lane)
	var upper:=mini(lower+1,2)
	var mix_weight:=smoothstep(.40,.60,lane-lower)
	var grade_a:=.18+lower*.21
	var grade_b:=.18+upper*.21
	var rise_a:=sin(grade_a)*5.0-.2+.2/cos(grade_a)-(z+3.0)*tan(grade_a)
	var rise_b:=sin(grade_b)*5.0-.2+.2/cos(grade_b)-(z+3.0)*tan(grade_b)
	var height:=maxf(0.0,lerpf(rise_a,rise_b,mix_weight))
	var cross:=smoothstep(15.1,16.5,x)*(1.0-smoothstep(33.5,35.6,x))
	var back:=smoothstep(-13.8,-7.2,z)
	return height*cross*back

func training_hills() -> void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for xi in range(41):
		for zi in range(40):
			var x:=15.1+xi*.5
			var z:=-13.8+zi*.5
			for p in [Vector2(x,z),Vector2(x+.5,z),Vector2(x,z+.5),Vector2(x+.5,z),Vector2(x+.5,z+.5),Vector2(x,z+.5)]:
				surface.add_vertex(Vector3(p.x,slope_height(p.x,p.y)-.012,p.y))
	surface.generate_normals()
	var instance:=add_mesh(surface.commit(),library.terrain("a98865"),Vector3.ZERO)
	instance.create_trimesh_collision()

func vegetation() -> void:
	evergreen=forest.pine(34109,false)
	evergreen_lod=forest.pine(34109,true)
	birch=forest.birch(34119,false)
	birch_lod=forest.birch(34119,true)
	var grass:=grass_mesh()
	for z0 in range(-95,78,20):
		for x0 in [-74,-54,-34,-14,14,34,54,74]:
			var pines:Array[Transform3D]=[]
			var birches:Array[Transform3D]=[]
			var grasses:Array[Transform3D]=[]
			for i in 18:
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
			scatter_trees(evergreen,evergreen_lod,pines,150)
			scatter_trees(birch,birch_lod,birches,120)
			scatter(grass,grasses,grass_material,46,false,0.0,true)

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
	var grasses:Array[Transform3D]=[]
	var trees:Array[Transform3D]=[]
	var birches:Array[Transform3D]=[]
	for p in [Vector3(-19,0,-12),Vector3(-18,0,9),Vector3(-22,0,-11),Vector3(19,0,-11),Vector3(17,0,-30),Vector3(-7,0,-32),Vector3(-8,0,-55),Vector3(16,0,-52),Vector3(-22,0,-31),Vector3(20,0,-57)]:
		var size:=rng.randf_range(.85,1.14)
		var t:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),p)
		tree_collision(t)
		if rng.randf()<.5:trees.append(t)
		else:birches.append(t)
	scatter_trees(evergreen,evergreen_lod,trees,100)
	scatter_trees(birch,birch_lod,birches,100)
	for z0 in [-56,-36,-8,12,32]:
		grasses.clear()
		for k in 760:
			var z:float=z0+rng.randf_range(-9.8,9.8)
			if absf(z+20)<6.1:continue
			var x:float=[-4.9,4.9,14.4,-12.4][k%4]+rng.randf_range(-1.15,1.15)
			if z>-8 and z<9 and x<0:continue
			var scale:=rng.randf_range(.55,1.35)
			grasses.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale),Vector3(x,.017,z)))
		scatter(grass_mesh(),grasses,grass_material,44,false,0.0,true)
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
	if is_post:
		ShapeKit.hit(body,Vector3(8.15,.36,5.4),Vector3(0,.18,0))
		ShapeKit.hit(body,Vector3(8.0,2.8,.18),Vector3(0,1.76,-2.60))
		for side in [-1,1]:
			ShapeKit.hit(body,Vector3(.18,2.8,5.2),Vector3(side*4,1.76,0))
			ShapeKit.hit(body,Vector3(3.30,2.8,.18),Vector3(side*2.35,1.76,2.60))
		ShapeKit.hit(body,Vector3(1.40,.65,.18),Vector3(0,2.84,2.60))
		ShapeKit.hit(body,Vector3(8.04,.15,5.3),Vector3(0,3.17,0))
	else:ShapeKit.hit(body,Vector3(8.0,3.15,5.2),Vector3(0,1.575,0))
	var siding:=MeshBuilder.new()
	var woodwork:=MeshBuilder.new()
	var roofing:=MeshBuilder.new()
	var foundation:=MeshBuilder.new()
	var wood:=Color("526d67") if is_post else Color("846b4d")
	var trim:=Color("b8aa8a")
	var roof:=Color("866452") if is_post else Color("766655")
	foundation.box(Vector3(0,.18,0),Vector3(8.25,.36,5.4),Color("77756b"))
	for x in range(40):
		var px:=-3.9+x*.2
		var c:=wood.lightened(rng.randf_range(-.10,.10))
		for side in [-1,1]:
			if is_post and side>0 and absf(px)<.70:
				siding.box(Vector3(px,2.91,side*2.60),Vector3(.194,.50,.11),c)
			elif is_post and absf(absf(px)-2.45)<.64:
				siding.box(Vector3(px,.76,side*2.60),Vector3(.194,.80,.11),c)
				siding.box(Vector3(px,2.83,side*2.60),Vector3(.194,.66,.11),c)
			else:siding.box(Vector3(px,1.76,side*2.60),Vector3(.194,2.80,.11),c)
	for z in range(26):
		for side in [-1,1]:siding.box(Vector3(side*4,1.76,-2.5+z*.2),Vector3(.11,2.8,.194),wood.lightened(rng.randf_range(-.08,.12)))
	for side in [-1,1]:
		siding.triangle(Vector3(-4,3.14,side*2.6),Vector3(0,4.62,side*2.6),Vector3(4,3.14,side*2.6),wood.darkened(.07))
		# Roof sheets overlap along the ridge and gutter line.
		for z in range(12):
			var tilt:=Basis(Vector3(0,0,1),-side*.355)
			roofing.box(Vector3(side*2.06,3.89,-2.83+z*.51),Vector3(4.62,.075,.53),roof.lightened(rng.randf_range(-.09,.11)),tilt)
		woodwork.box(Vector3(side*4.04,1.76,2.69),Vector3(.19,2.8,.19),trim)
		woodwork.box(Vector3(side*4.04,1.76,-2.69),Vector3(.19,2.8,.19),trim)
		woodwork.box(Vector3(side*2.07,3.83,2.73),Vector3(4.48,.21,.17),trim.darkened(.20),Basis(Vector3(0,0,1),-side*.355))
		woodwork.box(Vector3(side*2.07,3.83,-2.73),Vector3(4.48,.18,.17),trim.darkened(.22),Basis(Vector3(0,0,1),-side*.355))
		woodwork.box(Vector3(side*4.07,3.22,0),Vector3(.16,.18,5.7),trim.darkened(.25))
		woodwork.box(Vector3(side*4.02,.37,0),Vector3(.15,.16,5.35),trim.darkened(.32))
		roofing.box(Vector3(side*4.23,3.19,0),Vector3(.17,.14,6.12),roof.darkened(.12))
		roofing.tapered(Vector3(side*4.13,3.12,-2.65),Vector3(side*4.13,.46,-2.65),.058,.061,roof,9)
	roofing.box(Vector3(0,4.69,0),Vector3(.22,.15,6.12),roof.darkened(.12))
	foundation.box(Vector3(2.5,4.45,-1.28),Vector3(.58,1.75,.63),Color("7a6252"))
	roofing.box(Vector3(2.5,5.36,-1.28),Vector3(.66,.16,.71),Color("4b4945"))
	for side in [-1,1]:
		for x in [-2.45,2.45]:
			if is_post:
				for border in [-1,1]:
					woodwork.box(Vector3(x+border*.715,1.86,side*2.72),Vector3(.13,1.58,.18),trim)
					woodwork.box(Vector3(x,1.86+border*.715,side*2.72),Vector3(1.56,.13,.18),trim)
			else:
				woodwork.box(Vector3(x,1.86,side*2.72),Vector3(1.56,1.58,.15),trim)
				woodwork.box(Vector3(x,1.86,side*2.807),Vector3(1.27,1.30,.07),Color("494945"))
			woodwork.box(Vector3(x,1.86,side*2.90),Vector3(.085,1.35,.105),trim)
			woodwork.box(Vector3(x,1.86,side*2.90),Vector3(1.31,.085,.105),trim)
			woodwork.box(Vector3(x,1.06,side*2.89),Vector3(1.72,.11,.33),trim.darkened(.09))
			woodwork.box(Vector3(x,2.67,side*2.82),Vector3(1.72,.13,.22),trim.lightened(.11))
			woodwork.triangle(Vector3(x-.8,2.69,side*2.82),Vector3(x,2.93,side*2.82),Vector3(x+.8,2.69,side*2.82),trim)
	if is_post:
		for side in [-1,1]:
			woodwork.box(Vector3(side*.72,1.45,2.72),Vector3(.15,2.20,.20),trim.darkened(.13))
			var yaw:float=side*deg_to_rad(83.0)
			var rotation:=Basis(Vector3.UP,yaw)
			var hinge:=Vector3(side*.67,1.45,2.78)
			var door_center:=hinge+rotation*Vector3(-side*.31,0,0)
			woodwork.box(door_center,Vector3(.62,2.12,.10),Color("795c43"),rotation)
			for board in 3:woodwork.box(door_center+rotation*Vector3(-.2+board*.2,0,.057),Vector3(.19,2.02,.024),Color("806146"),rotation)
			for y in [-.67,.67]:woodwork.box(door_center+rotation*Vector3(0,y,.077),Vector3(.57,.09,.04),trim.darkened(.30),rotation)
			roofing.box(door_center+rotation*Vector3(-side*.21,-.08,.094),Vector3(.095,.06,.065),Color("393d3b"),rotation)
			var door_shape:=CollisionShape3D.new()
			var door_box:=BoxShape3D.new()
			door_box.size=Vector3(.62,2.12,.10)
			door_shape.shape=door_box
			body.add_child(door_shape)
			door_shape.transform=Transform3D(rotation,door_center)
		woodwork.box(Vector3(0,2.58,2.72),Vector3(1.56,.16,.20),trim)
	else:
		woodwork.box(Vector3(0,1.43,2.72),Vector3(1.29,2.19,.18),trim.darkened(.15))
		for j in 6:woodwork.box(Vector3(-.48+j*.192,1.43,2.84),Vector3(.184,2.06,.08),Color("795c43").lightened(rng.randf_range(-.1,.1)))
		for y in [.83,1.99]:woodwork.box(Vector3(0,y,2.90),Vector3(1.12,.10,.08),Color("72563e"))
		roofing.box(Vector3(.40,1.34,2.96),Vector3(.14,.07,.095),Color("363a38"))
	woodwork.box(Vector3(0,.20,3.2),Vector3(2.65,.4,1.45),trim.darkened(.35))
	for j in 4:
		var step_center:=Vector3(0,.047+j*.047,4.16-j*.20)
		var step_size:=Vector3(2.68,.094+j*.094,.24)
		woodwork.box(step_center,step_size,trim.darkened(.25))
		ShapeKit.hit(body,step_size,step_center)
	for x in [-1.25,1.25]:
		woodwork.box(Vector3(x,1.72,3.64),Vector3(.19,2.64,.19),trim.darkened(.12))
		woodwork.box(Vector3(x,.99,3.36),Vector3(.14,.12,.87),trim)
		for j in 4:woodwork.box(Vector3(x,.68,2.99+j*.19),Vector3(.055,.52,.06),trim.darkened(.07))
		woodwork.box(Vector3(x,2.78,3.59),Vector3(.13,.74,.15),trim.darkened(.12),Basis(Vector3(0,0,1),-signf(x)*.68))
		woodwork.box(Vector3(x,1.07,4.03),Vector3(.12,.15,.86),trim,Basis(Vector3.RIGHT,.32))
	# Shallow gabled porch with a visible timber beam under the sign.
	for side in [-1,1]:
		roofing.box(Vector3(side*.82,3.26,3.28),Vector3(1.85,.10,1.90),roof,Basis(Vector3(0,0,1),-side*.30))
		woodwork.box(Vector3(side*.82,3.20,4.22),Vector3(1.82,.16,.18),trim.darkened(.16),Basis(Vector3(0,0,1),-side*.30))
		woodwork.triangle(Vector3(0,3.53,4.11),Vector3(side*1.65,3.04,4.11),Vector3(0,3.04,4.11),wood.darkened(.13))
	woodwork.box(Vector3(0,3.01,4.08),Vector3(3.30,.13,.19),trim.darkened(.18))
	roofing.box(Vector3(0,3.59,3.31),Vector3(.14,.12,1.95),roof.darkened(.1))
	add_mesh(siding.finish(),library.structure("painted_wood"),Vector3.ZERO,body)
	add_mesh(woodwork.finish(),library.structure("wood"),Vector3.ZERO,body)
	add_mesh(roofing.finish(),library.structure("roof"),Vector3.ZERO,body)
	add_mesh(foundation.finish(),library.structure("concrete"),Vector3.ZERO,body)
	ShapeKit.hit(body,Vector3(2.65,.40,1.45),Vector3(0,.20,3.2))
	var glass_mat:=StandardMaterial3D.new()
	glass_mat.albedo_color=Color("b38c54")
	glass_mat.emission_enabled=true
	glass_mat.emission=Color("e9b367")
	glass_mat.emission_energy_multiplier=.46 if is_post else .25
	glass_mat.roughness=.29
	glass_mat.metallic=.08
	if is_post:
		glass_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glass_mat.albedo_color=Color(.62,.73,.77,.24)
		glass_mat.emission_enabled=false
		glass_mat.roughness=.18
	var glass:=BoxMesh.new()
	glass.size=Vector3(.55,.55,.045)
	for side in [-1,1]:
		for x in [-2.45,2.45]:
			for xx in [-.31,.31]:
				for yy in [-.31,.31]:add_mesh(glass,glass_mat,Vector3(x+xx,1.86+yy,side*2.86),body)
	if is_post:
		post_interior(body)
		var sign_mesh:=BoxMesh.new()
		sign_mesh.size=Vector3(2.72,.50,.12)
		var sign_mat:=StandardMaterial3D.new()
		sign_mat.albedo_color=Color("2e4b59")
		sign_mat.roughness=.76
		add_mesh(sign_mesh,sign_mat,Vector3(0,3.93,2.77),body)
		var sign_label:=Label3D.new()
		sign_label.text="✉  ПОЧТА"
		sign_label.font_size=60
		sign_label.pixel_size=.007
		sign_label.modulate=Color("ece0c2")
		sign_label.outline_size=0
		body.add_child(sign_label)
		sign_label.position=Vector3(0,3.93,2.837)
		var mailbox:=BoxMesh.new()
		mailbox.size=Vector3(.48,.62,.18)
		var blue:=StandardMaterial3D.new()
		blue.albedo_color=Color("344f62")
		blue.metallic=.22
		blue.roughness=.65
		add_mesh(mailbox,blue,Vector3(-1.03,1.43,2.84),body)
		var slot:=BoxMesh.new()
		slot.size=Vector3(.35,.05,.025)
		var iron:=StandardMaterial3D.new()
		iron.albedo_color=Color("262f34")
		add_mesh(slot,iron,Vector3(-1.03,1.55,2.945),body)
		var porch_light:=OmniLight3D.new()
		porch_light.light_color=Color("ffba6f")
		porch_light.light_energy=.77
		porch_light.omni_range=3.0
		body.add_child(porch_light)
		porch_light.position=Vector3(0,2.73,3.68)
		var bulb:=SphereMesh.new()
		bulb.radius=.075
		bulb.height=.15
		var bulb_mat:=StandardMaterial3D.new()
		bulb_mat.albedo_color=Color("ffe0a6")
		bulb_mat.emission_enabled=true
		bulb_mat.emission=Color("ffcb80")
		bulb_mat.emission_energy_multiplier=1.1
		add_mesh(bulb,bulb_mat,Vector3(0,2.78,3.68),body)

func post_interior(body:StaticBody3D)->void:
	preload("res://environment/post_detail.gd").build(body)
	# Model a usable room behind the exterior. Existing cargo is collected on the loading apron.
	var timber:=MeshBuilder.new()
	var paint:=MeshBuilder.new()
	var metal:=MeshBuilder.new()
	var papers:=MeshBuilder.new()
	var cushion:=MeshBuilder.new()
	var wood:=Color("806449")
	var blue:=Color("496660")
	for k in 38:
		var x:=-3.90+k*.205
		timber.box(Vector3(x,.365,0),Vector3(.202,.026,5.13),wood.lightened(rng.randf_range(-.1,.12)))
		timber.box(Vector3(x,3.09,0),Vector3(.202,.12,5.13),wood.darkened(.18))
	for z in [-2.27,-1.12,0.0,1.12,2.27]:timber.box(Vector3(0,2.94,z),Vector3(7.85,.22,.20),wood.darkened(.14))
	# Left counter with drawers and sorting shelves, right bench and reading table.
	paint.box(Vector3(-2.51,.94,.33),Vector3(1.11,1.15,2.60),blue)
	timber.box(Vector3(-2.51,1.56,.33),Vector3(1.25,.12,2.77),wood.lightened(.11))
	for z in [-.72,.05,.80,1.43]:
		timber.box(Vector3(-1.91,.94,z),Vector3(.075,.95,.10),wood.darkened(.32))
		for y in [.64,1.04]:metal.box(Vector3(-1.86,y,z+.13),Vector3(.045,.065,.17),Color("575647"))
	ShapeKit.hit(body,Vector3(1.26,1.24,2.76),Vector3(-2.51,.96,.33))
	var shelf_pos:=Vector3(-2.50,1.69,-2.26)
	timber.box(shelf_pos,Vector3(2.61,2.53,.16),wood.darkened(.37))
	for y in [.48,1.01,1.54,2.07,2.60]:timber.box(Vector3(-2.50,y,-1.99),Vector3(2.65,.07,.66),wood)
	for x in [-3.80,-3.15,-2.50,-1.85,-1.20]:timber.box(Vector3(x,1.54,-1.99),Vector3(.075,2.18,.66),wood.darkened(.06))
	for k in 14:
		var x:=-3.48+float(k%4)*.64
		var y:=.57+floorf(k/4.0)*.53
		papers.box(Vector3(x,y,-1.83),Vector3(.43,.11,.32),Color("d4c3a1").lightened(rng.randf_range(-.1,.12)))
		papers.box(Vector3(x+.06,y+.09,-1.80),Vector3(.35,.05,.24),Color("b89a75"),Basis(Vector3.UP,rng.randf_range(-.18,.18)))
	ShapeKit.hit(body,Vector3(2.67,2.3,.75),Vector3(-2.50,1.54,-1.99))
	var table:=Vector3(2.28,1.08,-1.0)
	timber.box(table,Vector3(1.49,.12,.87),wood.lightened(.06))
	for x in [-.62,.62]:
		for z in [-.30,.30]:timber.box(table+Vector3(x,-.37,z),Vector3(.10,.74,.10),wood.darkened(.16))
	ShapeKit.hit(body,Vector3(1.49,.79,.87),table-Vector3.UP*.37)
	papers.box(table+Vector3(.10,.075,-.12),Vector3(.35,.035,.23),Color("e5d7b6"))
	papers.box(table+Vector3(-.26,.08,.04),Vector3(.24,.065,.17),Color("947c55"))
	var sofa:=Vector3(2.79,.58,1.13)
	cushion.rounded_box(sofa+Vector3(0,.04,0),Vector3(.90,.47,1.89),.12,Color("666744"))
	cushion.rounded_box(sofa+Vector3(.39,.49,0),Vector3(.27,.91,1.89),.11,Color("565b3b"))
	for z in [-.87,.87]:cushion.rounded_box(sofa+Vector3(0,.32,z),Vector3(.89,.41,.23),.10,Color("606645"))
	for z in [-.43,.43]:cushion.rounded_box(sofa+Vector3(-.07,.31,z),Vector3(.73,.22,.73),.10,Color("777951"))
	for z in [-.40,.41]:cushion.rounded_box(sofa+Vector3(.26,.64,z),Vector3(.20,.42,.71),.09,Color("74754e"))
	cushion.rounded_box(sofa+Vector3(.11,.63,.54),Vector3(.20,.42,.37),.085,Color("a4866d"))
	ShapeKit.hit(body,Vector3(.90,1.13,1.89),sofa+Vector3.UP*.23)
	# Wall notice, paper bunch and a wire shade add the reference's everyday details.
	timber.box(Vector3(0,1.90,-2.48),Vector3(1.42,.84,.12),Color("6d513b"))
	papers.box(Vector3(0,1.90,-2.405),Vector3(1.25,.68,.018),Color("c4ad83"))
	for k in 5:papers.box(Vector3(-.44+k*.21,1.98+sin(k*1.6)*.13,-2.385),Vector3(.18,.26,.012),Color("e3d6b7"),Basis(Vector3.FORWARD,rng.randf_range(-.12,.12)))
	for y in [1.71,2.13]:timber.box(Vector3(3.76,y,-1.89),Vector3(.28,.11,1.15),wood)
	metal.tapered(Vector3(0,2.95,0),Vector3(0,2.67,0),.021,.021,Color("4a453d"),8)
	metal.tapered(Vector3(0,2.47,0),Vector3(0,2.65,0),.38,.14,Color("6c6455"),20)
	add_mesh(timber.finish(),library.structure("wood"),Vector3.ZERO,body)
	add_mesh(paint.finish(),library.structure("painted_wood"),Vector3.ZERO,body)
	add_mesh(metal.finish(),library.structure("roof"),Vector3.ZERO,body)
	var flat:=StandardMaterial3D.new()
	flat.vertex_color_use_as_albedo=true
	flat.roughness=.94
	add_mesh(papers.finish(),flat,Vector3.ZERO,body)
	var fabric:=ShaderMaterial.new()
	fabric.shader=preload("res://environment/fabric.gdshader")
	add_mesh(cushion.finish(),fabric,Vector3.ZERO,body)
	var rug_mesh:=QuadMesh.new()
	rug_mesh.size=Vector2(1.38,1.60)
	var rug:=ShaderMaterial.new()
	rug.shader=preload("res://environment/wall_textile.gdshader")
	var hanging:=add_mesh(rug_mesh,rug,Vector3(3.88,1.96,.97),body)
	hanging.rotation.y=-PI/2
	var lamp:=OmniLight3D.new()
	lamp.light_color=Color("ffc681")
	lamp.light_energy=2.3
	lamp.omni_range=6.6
	lamp.omni_attenuation=1.0
	body.add_child(lamp)
	lamp.position=Vector3(0,2.40,0)
	var bulb:=SphereMesh.new()
	bulb.radius=.10
	bulb.height=.20
	var bulb_material:=StandardMaterial3D.new()
	bulb_material.albedo_color=Color("ffdb94")
	bulb_material.emission_enabled=true
	bulb_material.emission=Color("ffbd74")
	bulb_material.emission_energy_multiplier=1.6
	add_mesh(bulb,bulb_material,Vector3(0,2.43,0),body)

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

func banks() -> void:
	# Uneven shallow banks stay outside the original ford and the bridge approaches.
	for side in [-1,1]:
		for span in [Vector2(-65,-4.55),Vector2(4.55,6.65),Vector2(13.45,65)]:
			var points:=SurfaceTool.new()
			points.begin(Mesh.PRIMITIVE_TRIANGLES)
			var steps:=ceili((span.y-span.x)/.8)
			for index in steps:
				var a:=lerpf(span.x,span.y,float(index)/steps)
				var b:=lerpf(span.x,span.y,float(index+1)/steps)
				var ra:=.54+terrain_noise.get_noise_2d(a*4.4,side*20)*.77
				var rb:=.54+terrain_noise.get_noise_2d(b*4.4,side*20)*.77
				var land_a:=Vector3(a,.035,-20+side*6.38)
				var land_b:=Vector3(b,.035,-20+side*6.38)
				var shore_a:=Vector3(a,-.08,-20+side*(6.0-ra*.4))
				var shore_b:=Vector3(b,-.08,-20+side*(6.0-rb*.4))
				var bottom_a:=Vector3(a,-.54,-20+side*(6.0-ra))
				var bottom_b:=Vector3(b,-.54,-20+side*(6.0-rb))
				for triangle in [[land_a,land_b,shore_a],[land_b,shore_b,shore_a],[shore_a,shore_b,bottom_a],[shore_b,bottom_b,bottom_a]]:
					if side>0:triangle.reverse()
					for vertex in triangle:points.add_vertex(vertex)
			points.generate_normals()
			var bank_mesh:=add_mesh(points.commit(),library.terrain("746b4f"),Vector3.ZERO)
			bank_mesh.create_trimesh_collision()

func prop_fence() -> void:
	var b:=MeshBuilder.new()
	var wood:=Color("8c8063")
	for line in [[Vector3(-19.1,0,-10.7),Vector3(-19.1,0,3.8)],[Vector3(-19.1,0,-10.7),Vector3(-11.0,0,-10.7)],[Vector3(-15,0,-50),Vector3(-8.1,0,-50)]]:
		var from:Vector3=line[0]
		var to:Vector3=line[1]
		var direction:=(to-from).normalized()
		var length:=from.distance_to(to)
		var sections:=ceili(length/2.0)
		for k in range(sections+1):
			var p:=from.lerp(to,float(k)/sections)
			b.box(p+Vector3.UP*.69,Vector3(.16,1.38,.16),wood.lightened(rng.randf_range(-.10,.10)),Basis(Vector3.FORWARD,rng.randf_range(-.06,.06)))
			var body:=StaticBody3D.new()
			add_child(body)
			body.position=p
			ShapeKit.hit(body,Vector3(.18,1.4,.18),Vector3.UP*.70)
		for k in sections:
			var p:=from.lerp(to,float(k+.5)/sections)
			var basis:=Basis(Vector3.UP,atan2(direction.x,direction.z))
			for level in [.49,1.02]:b.box(p+Vector3.UP*level,Vector3(.105,.18,length/sections),wood.darkened(.16),basis)
		var rail:=StaticBody3D.new()
		add_child(rail)
		rail.position=from.lerp(to,.5)
		rail.rotation.y=atan2(direction.x,direction.z)
		ShapeKit.hit(rail,Vector3(.16,1.13,length),Vector3.UP*.57)
	add_mesh(b.finish(),library.structure("wood"),Vector3.ZERO)

func low_vegetation() -> void:
	var shrub:=forest.shrub(60822)
	var shrubs:Array[Transform3D]=[]
	for p in [Vector3(-12.2,0,-9.6),Vector3(-10.2,0,-9.2),Vector3(-17.7,0,-9.3),Vector3(-12.0,0,1.1),Vector3(-16.8,0,1.4),Vector3(-8.5,0,-47.8),Vector3(-10,0,-50.2),Vector3(26.9,0,-53.4)]:
		var scale:=rng.randf_range(.8,1.25)
		shrubs.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale),p))
	scatter(shrub,shrubs,null,48,true)
	var grass:=grass_mesh()
	for side in [-1,1]:
		for zone in [-39,-20,-7,19,39]:
			var reed_patches:Array[Transform3D]=[]
			for k in 62:
				var x:float=zone+rng.randf_range(-4.7,4.7)
				if absf(x)<4.4 or absf(x-10)<3.3:continue
				var z:float=-20+side*rng.randf_range(6.14,7.27)
				var scale:=Vector3(rng.randf_range(.72,1.08),rng.randf_range(1.05,1.8),rng.randf_range(.72,1.08))
				reed_patches.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(scale),Vector3(x,maxf(0,hill_height(x,z))+.035,z)))
			scatter(grass,reed_patches,grass_material,47,false,0.0,true)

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
	add_mesh(b.finish(),library.structure("stone"),Vector3.ZERO)

func scanned_boulders()->void:
	# Six original photogrammetry meshes from the CC0 Poly Haven set.
	var asset:PackedScene=load("res://environment/models/rock_moss_set_01/rock_moss_set_01_1k.gltf")
	var collection:=asset.instantiate()
	var variants:Array[Mesh]=[]
	var shapes:Array[ConvexPolygonShape3D]=[]
	for node in collection.find_children("*","MeshInstance3D",true,false):
		var instance:MeshInstance3D=node
		variants.append(instance.mesh)
		shapes.append(instance.mesh.create_convex_shape(true,true))
	collection.free()
	if variants.is_empty():return
	var placements:=[
		[Vector3(-6.4,-.08,-13.9),1.16],[Vector3(-9.0,-.04,-26.2),1.15],
		[Vector3(5.55,-.06,-14.0),.82],[Vector3(14.82,-.05,-26.0),1.30],
		[Vector3(16.6,-.04,-13.9),1.43],[Vector3(-12.2,-.05,-14.1),1.02],
		[Vector3(-18.2,-.06,-26.1),1.58],[Vector3(25.1,-.11,-25.97),1.52],
		[Vector3(-30.8,-.06,-14.0),1.38],[Vector3(31.3,-.08,-14.0),1.45],
		[Vector3(-5.3,-.10,-26.0),.70],[Vector3(15.7,-.09,-26.54),.76],
		[Vector3(-7.4,-.08,-14.26),.65],[Vector3(21.3,-.08,-26.15),1.0],
		[Vector3(-20.1,-.08,-14.24),1.23],[Vector3(29.8,-.04,-26.27),1.16]
	]
	for i in placements.size():
		var index:=i%variants.size()
		var mesh:=variants[index]
		var bounds:=mesh.get_aabb()
		var size:float=float(placements[i][1])/maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
		var basis:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size)
		var pivot:=Vector3(bounds.get_center().x,bounds.position.y+bounds.size.y*.08,bounds.get_center().z)
		var target:Vector3=placements[i][0]
		var body:=StaticBody3D.new()
		add_child(body)
		body.transform=Transform3D(basis,target-basis*pivot)
		add_mesh(mesh,null,Vector3.ZERO,body)
		var collision:=CollisionShape3D.new()
		collision.shape=shapes[index]
		body.add_child(collision)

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

func build(water_level:float) -> void:
	water(water_level)
	bridge()
	hills()
	training_hills()
	banks()
	river_stones()
	scanned_boulders()
	vegetation()
	roadside()
	low_vegetation()
	prop_fence()
	service_props()
	timber_house(Vector3(-14.5,.04,-4.8),PI/2,true)
	timber_house(Vector3(-11,0,-45),PI/2,false)
	timber_house(Vector3(32,0,-55),-PI/2,false)
