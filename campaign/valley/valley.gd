extends Node3D
var story_mode=false
const SIZE=128
const Rural=preload("res://environment/rural_environment.gd")
const Kit=preload("res://shape.gd")
const Ride=preload("res://campaign/valley/ride.gd")
const COVER=preload("res://campaign/valley/land.png")
var data:Image=COVER.get_image()
var network=preload("res://campaign/valley/region.json").data
var landmarks=preload("res://campaign/valley/landmarks.gd").new()
var view_lift=0.
var effects=preload("res://campaign/valley/atmosphere.gd").new()
var tiles:Dictionary={}
var forest=preload("res://campaign/valley/forest.gd").new()
var sites:Dictionary={}
var places:Array[Vector3]=[]
var bridges:Array[Node3D]=[]
var resources:Dictionary={}
var trees=preload("res://campaign/valley/trees.gd").new()
var birches=preload("res://campaign/valley/birches.gd").new()
var library=Rural.new()
var detail=preload("res://campaign/valley/detail.gd").new()
var chart=preload("res://campaign/valley/atlas.gd").new()
var hint=Label.new()
var ride:Ride
var last_safe:Vector3
var focus:Vector3
var heading=0.
var road_pitch=0.
var pitch=-.34
var distance=32.
var last_cell=Vector2i(-100,-100)
@onready var camera:Camera3D=$Camera3D

var heights:Image=preload("res://campaign/valley/elevation.png").get_image()
var fields:Image=preload("res://campaign/valley/fields.png").get_image()

func level(x:int,z:int)->float:
	var c=heights.get_pixel(x,z)
	return (c.r8*256+c.g8)*.01-5.

func elevation(p:Vector3)->float:
	var x=clampi(floori(p.x*.1),0,1199)
	var z=clampi(floori(p.z*.1),0,799)
	var u=clampf(p.x*.1-x,0,1)
	var v=clampf(p.z*.1-z,0,1)
	if u+v<=1:
		return level(x,z)*(1-u-v)+level(x+1,z)*u+level(x,z+1)*v
	return level(x+1,z+1)*(u+v-1)+level(x,z+1)*(1-u)+level(x+1,z)*(1-v)

func surface(p:Vector3)->float:
	for span in bridges:
		if p.distance_squared_to(span.position)>40000:continue
		var q=span.to_local(p)
		if absf(q.x)<24 and absf(q.z)<3.35:return span.position.y
	return elevation(p)

func at_ground(p:Vector3)->Vector3:
	p.y=surface(p)
	return p

func prepare_terrain(world:Node3D,mat:ShaderMaterial):
	var water=ShaderMaterial.new()
	water.shader=preload("res://campaign/valley/water.gdshader")
	water.set_shader_parameter("elevation",preload("res://campaign/valley/elevation.png"))
	add_child(effects)
	effects.setup(self,mat,water)
	mat.set_shader_parameter("fields",preload("res://campaign/valley/fields.png"))
	mat.set_shader_parameter("stone",preload("res://campaign/valley/pixels/rock_patch.png"))
	for tile in world.find_children("*","MeshInstance3D",true,false):
		if tile.name=="Water":
			tile.material_override=water
		else:
			tile.material_override=mat
			if tile.name.begins_with("Ridge_"):
				tile.visibility_range_begin=1050
				tile.visibility_range_end=2800
			else:
				tile.visibility_range_end=1050
		tile.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ground=StaticBody3D.new()
	add_child(ground)
	var collision=CollisionShape3D.new()
	var shape=HeightMapShape3D.new()
	shape.map_width=1201
	shape.map_depth=801
	var values=PackedFloat32Array()
	values.resize(1201*801)
	var pixels=heights.get_data()
	var stride=pixels.size()/values.size()
	for i in values.size():
		values[i]=(pixels[stride*i]*256+pixels[stride*i+1])*.001-.5
	shape.map_data=values
	collision.shape=shape
	collision.scale=Vector3.ONE*10
	collision.position=Vector3(6000,0,4000)
	ground.add_child(collision)

func xyz(pair)->Vector3:
	return at_ground(Vector3(pair[0],0,pair[1]))

# The software occlusion buffer is local to this viewer.
var prior_occlusion=false
var using_occlusion=false
func setup_visibility():
	prior_occlusion=get_viewport().use_occlusion_culling
	using_occlusion=true
	get_viewport().use_occlusion_culling=true
	var grid=preload("res://campaign/valley/occlusion.json").data
	var vertices=PackedVector3Array()
	var indices=PackedInt32Array()
	for z in grid.size():
		for x in grid[z].size():
			vertices.append(Vector3(x*100,grid[z][x],z*100))
			if x>0 and z>0:
				var k=vertices.size()-1
				indices.append_array(PackedInt32Array([k-122,k-1,k-121,k-121,k-1,k]))
	var occluder=ArrayOccluder3D.new()
	occluder.set_arrays(vertices,indices)
	var proxy=OccluderInstance3D.new()
	proxy.occluder=occluder
	add_child(proxy)

func _exit_tree():
	if using_occlusion:get_viewport().use_occlusion_culling=prior_occlusion

func occlude_house(home:MeshInstance3D):
	var proxy=OccluderInstance3D.new()
	var box=BoxOccluder3D.new()
	box.size=Vector3(7.5,2.7,5.6)
	proxy.position.y=1.5
	proxy.occluder=box
	home.add_child(proxy)

func _ready():
	setup_visibility()
	add_child(library)
	var sky:=Environment.new()
	$WorldEnvironment.environment=sky
	library.configure_environment(sky,$Sun)
	sky.fog_density=.00105
	sky.fog_sky_affect=.08
	sky.fog_light_color=Color("acc4d7")
	sky.fog_light_energy=.79
	sky.fog_sun_scatter=.14
	sky.ambient_light_color=Color("b1c6e1")
	sky.adjustment_enabled=true
	sky.adjustment_contrast=1.045
	sky.adjustment_saturation=1.045
	sky.sky.process_mode=Sky.PROCESS_MODE_QUALITY
	sky.sky.sky_material=preload("res://campaign/valley/autumn_sky.tres")
	camera.far=3500
	camera.near=.12
	$Sun.directional_shadow_max_distance=122.
	$Sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	$Sun.directional_shadow_blend_splits=true
	$Sun.shadow_bias=.075
	$Sun.shadow_normal_bias=.85
	$Sun.light_color=Color("ffdda8")
	sky.ambient_light_energy=.58
	$Sun.light_energy=.66
	$Sun.rotation_degrees=Vector3(-29,-38,0)
	$Sun.shadow_enabled=true
	for id in ["home0","home1","home2","post","farm","birch","pine","stones","rushes","brush"]:
		resources[id]=load("res://campaign/valley/"+id+(".tscn" if id in ["post","farm"] else ".glb"))
	for id in ["pine","birch","stones","rushes","brush","home0","home1","home2"]:
		var model=resources[id].instantiate()
		var tree:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
		var foliage:=StandardMaterial3D.new()
		foliage.vertex_color_use_as_albedo=true
		foliage.roughness=1
		tree.mesh.surface_set_material(0,foliage)
		resources[id]=tree.mesh
		model.free()

	birches.setup(resources["birch"])
	add_child(detail)
	detail.setup(self)
	trees.setup(self)
	for p in network.towns: places.append(xyz(p))
	places.append(xyz(network.farm))
	var world=preload("res://campaign/valley/region.glb").instantiate()
	add_child(world)
	world.position=Vector3(6000,0,4000)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://campaign/valley/ground.gdshader")
	mat.set_shader_parameter("coverage",COVER)
	mat.set_shader_parameter("soil",preload("res://campaign/valley/pixels/meadow_patch.png"))
	mat.set_shader_parameter("grit",preload("res://campaign/valley/pixels/gravel_patch.png"))
	mat.set_shader_parameter("clouds",preload("res://campaign/valley/pixels/meadow.png"))
	prepare_terrain(world,mat)
	var wood=StandardMaterial3D.new()
	wood.albedo_texture=preload("res://campaign/valley/pixels/boards.png")
	wood.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	wood.albedo_color=Color("f1e4d7")
	for i in network.bridges.size():
		var body=StaticBody3D.new()
		body.position=xyz(network.bridges[i])
		body.position.y=1.6
		body.rotation.y=-network.angles[i]
		add_child(body)
		bridges.append(body)
		Kit.hit(body,Vector3(48,.26,7),Vector3(0,-.13,0))
		var span=preload("res://campaign/valley/bridge.glb").instantiate()
		body.add_child(span)
		span.find_children("*","MeshInstance3D",true,false)[0].material_override=wood
		for side in [-1,1]:Kit.hit(body,Vector3(48,1.4,.31),Vector3(0,.7,side*3.35))
	add_child(landmarks)
	landmarks.setup(self)
	var hud=CanvasLayer.new()
	add_child(hud)
	hud.add_child(chart)
	chart.target=self
	chart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(hint)
	hint.position=Vector2(12,10)
	hint.add_theme_constant_override("outline_size",6)
	hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var leaves=preload("res://campaign/valley/leaves.gd").new()
	leaves.name="BirchLeaves"
	add_child(leaves)
	leaves.setup(self)
	var trails=preload("res://campaign/valley/wind_trails.gd").new()
	trails.name="WindTrails"
	add_child(trails)
	trails.setup(self)
	forest.setup(self)
	jump(places[0])
	toggle_chart(true)

func toggle_chart(on:bool):
	chart.visible=on
	chart.queue_redraw()
	if on:
		hint.text="Долина   •   Выберите подпись на карте   •   1–9 деревни   •   0 ферма   •   Shift+0 гарь   •   M закрыть карту"
	else:
		hint.text="T  %s   •   M карта   •   Shift+1–9 ориентиры   •   V мотоцикл   •   WASD   •   Ctrl тормоз   •   ПКМ обзор   •   H скрыть"%effects.LABELS[effects.mode]
	hint.text+="   •   Esc главное меню"
	if ride:ride.bike.freeze=on

func jump(to:Vector3):
	if ride:
		ride.queue_free()
		ride=null
	view_lift=0.
	road_pitch=0.
	focus=at_ground(to)
	focus.y=maxf(0,focus.y)+1.6
	pitch=-.36
	heading=-.23
	distance=29
	toggle_chart(false)
	update_tiles(true)
	update_view()

func sample_at(p:Vector3)->Color:
	return data.get_pixel(clampi(int(p.x*.5),0,5999),clampi(int(p.z*.5),0,3999))

# Teleports load immediately. Continuous movement distributes generation over frames.
var pending_tiles:Array[Vector2i]=[]


func stream_one():
	if not pending_tiles.is_empty():
		plant(pending_tiles.pop_back())
	else:forest.stream()

# At a long zoom the foreground can be hundreds of metres behind the orbit target.
func streaming_origin()->Vector3:
	if distance<=50.:return focus
	var look=Basis.from_euler(Vector3(clampf(pitch+road_pitch,-1.569,.08),heading,0))
	return focus+look.z*(distance-50.)

func update_tiles(teleport=false):
	detail.update(focus,teleport)
	var origin=streaming_origin()
	var cell=Vector2i(clampi(floori(origin.x/SIZE),0,93),clampi(floori(origin.z/SIZE),0,62))
	if cell==last_cell:
		if teleport:
			forest.update(cell,true)
			while not pending_tiles.is_empty():stream_one()
		stream_one()
		return
	last_cell=cell
	pending_tiles.clear()
	forest.update(cell,teleport)
	for key in tiles.keys():
		if (absi(key.x-cell.x)>2 or absi(key.y-cell.y)>2):
			tiles[key].queue_free()
			tiles.erase(key)
	for x in range(maxi(0,cell.x-2),mini(94,cell.x+3)):
		for z in range(maxi(0,cell.y-2),mini(63,cell.y+3)):
			var key=Vector2i(x,z)
			if not tiles.has(key):
				if teleport:plant(key)
				else:pending_tiles.append(key)
	pending_tiles.sort_custom(func(a,b):return a.distance_squared_to(cell)>b.distance_squared_to(cell))
	stream_one()
	for i in places.size():
		if places[i].distance_to(focus)<1650:
			if not sites.has(i):build_site(i)
		elif sites.has(i):
			sites[i].queue_free()
			sites.erase(i)

func build_site(i:int):
	var site=Node3D.new()
	site.position=places[i]
	add_child(site)
	sites[i]=site
	if i==0 or i==9:
		var building=resources["post" if i==0 else "farm"].instantiate()
		var paint=StandardMaterial3D.new()
		paint.albedo_texture=preload("res://campaign/valley/pixels/post.png") if i==0 else preload("res://campaign/valley/pixels/farm.png")
		paint.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		paint.roughness=.82
		for part in building.find_children("*","MeshInstance3D",true,false):part.material_override=paint
		site.add_child(building)
		if not story_mode:
			var resident=load("res://characters/chapter00/"+("zina" if i==0 else "borya")+".tscn").instantiate()
			site.add_child(resident)
			resident.position=Vector3(-2,0,-8)
			var courier=Courier.new()
			site.add_child(courier)
			courier.build(false)
			courier.position=Vector3(1,0,-6)
			courier.animate(.016)
	detail.village(site,i)
	if i==9:return
	var body=StaticBody3D.new()
	site.add_child(body)
	var number=0
	for lot in network.lots[i]:
		var home=MeshInstance3D.new()
		var variant=(int(lot[3])+i+number*2)%3+3*((number+i)%2)
		number+=1
		home.mesh=resources["home%d"%variant]
		home.position=xyz(lot)-site.position
		home.rotation.y=lot[2]
		site.add_child(home)
		occlude_house(home)
		Kit.hit(body,Vector3(8,4,6),home.position+Vector3.UP*2).rotation.y=home.rotation.y

func plant(key:Vector2i):
	var tile=Node3D.new()
	add_child(tile)
	tiles[key]=tile
	tile.position=Vector3(key.x*SIZE,0,key.y*SIZE)
	var rng=RandomNumberGenerator.new()
	rng.seed=1234+key.x*100+key.y
	var yards:Array[Vector3]=[]
	for i in 9:
		if places[i].distance_to(tile.position)<370:
			for lot in network.lots[i]:yards.append(Vector3(lot[0],0,lot[1]))
	for c in landmarks.centers:
		if c.distance_to(tile.position)<220:yards.append(c)
	detail.woodland(tile,key,yards)
	var bank=false
	for dx in [0,64,128]:
		for dz in [0,64,128]:
			if elevation(tile.position+Vector3(dx,0,dz))<2.1:bank=true
	var attempts={"pine":260,"birch":115,"rushes":700 if bank else 265,"brush":220 if bank else 75}
	if bank:attempts["stones"]=1200
	for species in attempts:
		var transforms:Array[Transform3D]=[]
		for i in attempts[species]:
			var local=Vector3(rng.randf()*SIZE,0,rng.randf()*SIZE)
			var p=tile.position+local
			if p.x>=12000 or p.z>=8000:continue
			var c=sample_at(p)
			if c.r>.05 or fields.get_pixel(int(p.x/4),int(p.z/4)).r>.15:continue
			var tree=species in ["pine","birch"]
			if tree:
				var weight=c.b*.95+.006
				if not yards.is_empty():weight=maxf(weight,.21 if species=="birch" else .049)
				if rng.randf()>weight or c.g>0:continue
			local.y=elevation(p)
			if tree:
				if local.y<.5:continue
				local.y-=.14
			elif species=="stones":
				if local.y<-.32 or local.y>.78:continue
			elif local.y<.04:continue
			elif bank and local.y>1.3 and rng.randf()>.23:continue
			var skip=false
			for center in yards:
				if p.distance_squared_to(center)<(144 if tree else 113):
					skip=true
					break
			if skip:continue
			for j in [0,9]:
				if absf(p.x-places[j].x)<20 and absf(p.z-places[j].z+5)<37:skip=true
			if skip:continue
			
			var rot=Basis(Vector3.UP,rng.randf()*TAU)
			transforms.append(Transform3D(rot.scaled(Vector3.ONE*rng.randf_range(.72,1.23)),local))
		if transforms.is_empty():continue
		if species=="pine":
			trees.conifers(tile,key,transforms,detail)
			continue
		if species=="birch":
			birches.plant(tile,key,transforms)
			continue
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=resources[species]
		batch.instance_count=transforms.size()
		for i in transforms.size():batch.set_instance_transform(i,transforms[i])
		var group=MultiMeshInstance3D.new()
		group.multimesh=batch
		group.visibility_range_end=405
		if species in ["rushes","brush","stones"]:group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tile.add_child(group)

func update_view():
	forest.track(streaming_origin())
	camera.rotation=Vector3(clampf(pitch+road_pitch,-1.569,.08),heading,0)
	$WorldEnvironment.environment.fog_density=effects.fog/(1.+distance*.002)
	camera.position=focus+camera.basis.z*distance
	camera.position.y=maxf(camera.position.y,elevation(camera.position)+.8)

func dry(p:Vector3)->bool:
	if p.x<1 or p.z<1 or p.x>=11999 or p.z>=7999:return false
	if elevation(p)>.04:return true
	for span in bridges:
		var q=span.to_local(p)
		if absf(q.x)<24 and absf(q.z)<3.35:return true
	return false

func _physics_process(dt):
	if chart.visible:return
	if ride:
		ride.advance(dt)
		var p=ride.get_position_world()
		if not dry(p) or p.y < -2:
			ride.reset_at(last_safe)
			p=last_safe
		elif sample_at(p).g==0 and p.distance_to(last_safe)>6:
			last_safe=p
			last_safe.y=surface(p)
		focus=p+Vector3.UP*.95
		var forward=Vector3.FORWARD.rotated(Vector3.UP,ride.heading())
		var grade=atan2(surface(p+forward*7)-surface(p-forward*3),10.)
		road_pitch=lerpf(road_pitch,clampf(grade,-.19,.15),1-exp(-5*dt))
		heading=lerp_angle(heading,ride.heading(),minf(1,dt*6))
	else:
		var axis:=Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		focus+=axis.rotated(Vector3.UP,heading)*dt*(90 if Input.is_key_pressed(KEY_SHIFT) else 11)
		focus.x=clampf(focus.x,2,11998)
		focus.z=clampf(focus.z,2,7998)
		if axis.length_squared()>0:view_lift=move_toward(view_lift,0.,dt*6)
		focus.y=maxf(0,surface(focus))+1.6+view_lift
	update_tiles()
	update_view()

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		var err:=get_tree().change_scene_to_file("res://TestGround.tscn")
		if err!=OK:
			hint.text="Не удалось открыть главное меню. "+error_string(err)
			hint.show()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var code=event.physical_keycode
		if code==KEY_M:toggle_chart(not chart.visible)
		elif code==KEY_T and not chart.visible:
			effects.select(effects.mode+1)
			toggle_chart(false)
		elif code==KEY_H:hint.visible=not hint.visible
		elif code>=KEY_1 and code<=KEY_9:
			if event.shift_pressed:landmarks.visit(code-KEY_1)
			else:jump(places[code-KEY_1])
		elif code==KEY_0:
			if event.shift_pressed:trees.visit_scar(self)
			else:jump(places[9])
		elif code==KEY_V and not chart.visible:
			if ride:jump(Vector3(focus.x,0,focus.z))
			elif dry(focus):
				last_safe=at_ground(focus)
				ride=Ride.new()
				add_child(ride)
				ride.setup(last_safe)
				heading=ride.heading()
				distance=7
				pitch=-.24
	if chart.visible:return
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		heading-=event.relative.x*.005
		pitch=clampf(pitch-event.relative.y*.005,-1.569,-.03)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:distance=maxf(1,distance*.85)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:distance=minf(340,distance/.85)
