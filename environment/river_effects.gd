extends Node3D

const CAPACITY:=12
const WIDTH:=128
const HEIGHT:=24
const RIVER_MIN:=Vector2(-125.0,-26.0)
const RIVER_EXTENT:=Vector2(250.0,12.0)
const DEPTH_RANGE:=4.0
var water_level:float
var material:ShaderMaterial
var depth_image:Image
var ripple_sources:=PackedVector4Array()
var cursor:=0
var elapsed:=0.0
var ready_at:Dictionary={}
var emitters:Array[CPUParticles3D]=[]
var splash_cursor:=0
var quality:=1

func setup(surface_material:ShaderMaterial,level:float)->void:
	material=surface_material
	water_level=level
	ripple_sources.resize(CAPACITY)
	for i in CAPACITY:ripple_sources[i]=Vector4(0,0,2.0,0)
	material.set_shader_parameter("ripple_sources",ripple_sources)
	build_splash_pool()
	capture_depth.call_deferred()

func build_splash_pool()->void:
	var droplet:=SphereMesh.new()
	droplet.radius=.024
	droplet.height=.048
	droplet.radial_segments=6
	droplet.rings=3
	var wet:=StandardMaterial3D.new()
	wet.albedo_color=Color(.63,.77,.78,.72)
	wet.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness=.23
	wet.metallic=.06
	for i in 6:
		var emitter:=CPUParticles3D.new()
		emitter.name="RiverSplash%d"%i
		emitter.emitting=false
		emitter.amount=16
		emitter.lifetime=.48
		emitter.one_shot=true
		emitter.explosiveness=.91
		emitter.local_coords=false
		emitter.direction=Vector3.UP
		emitter.spread=57.0
		emitter.gravity=Vector3(0,-8.4,0)
		emitter.initial_velocity_min=.85
		emitter.initial_velocity_max=2.3
		emitter.scale_amount_min=.5
		emitter.scale_amount_max=1.25
		emitter.mesh=droplet
		emitter.material_override=wet
		emitter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(emitter)
		emitters.append(emitter)

func capture_depth()->void:
	if not is_inside_tree():return
	# Wait for the static collision bodies. One small map is shared by all
	# fragments, including freely flowing water and the shallow ford.
	await get_tree().physics_frame
	if not is_inside_tree():return
	await get_tree().physics_frame
	if not is_inside_tree():return
	depth_image=Image.create_empty(WIDTH,HEIGHT,false,Image.FORMAT_RF)
	var space:=get_world_3d().direct_space_state
	for z in HEIGHT:
		for x in WIDTH:
			var sample:=RIVER_MIN+Vector2((x+.5)/WIDTH,(z+.5)/HEIGHT)*RIVER_EXTENT
			var ray:=PhysicsRayQueryParameters3D.create(Vector3(sample.x,water_level+.18,sample.y),Vector3(sample.x,water_level-DEPTH_RANGE,sample.y),1)
			var hit:=space.intersect_ray(ray)
			var depth:=DEPTH_RANGE if hit.is_empty() else clampf(water_level-hit.position.y,0.0,DEPTH_RANGE)
			depth_image.set_pixel(x,z,Color(depth/DEPTH_RANGE,0,0,1))
	material.set_shader_parameter("depth_map",ImageTexture.create_from_image(depth_image))
	material.set_shader_parameter("depth_ready",true)

func sampled_depth(p:Vector2)->float:
	if depth_image==null:return -1.0
	var uv:=(p-RIVER_MIN)/RIVER_EXTENT
	var x:=clampi(floori(uv.x*WIDTH),0,WIDTH-1)
	var y:=clampi(floori(uv.y*HEIGHT),0,HEIGHT-1)
	return depth_image.get_pixel(x,y).r*DEPTH_RANGE

func active_count()->int:
	var total:=0
	for entry in ripple_sources:
		if entry.w>0:total+=1
	return total

func on_water(p:Vector3)->bool:
	return absf(p.z+20.0)<5.96 and absf(p.x)<125.0

func disturb(id:int,p:Vector3,velocity:Vector3,strength:float)->void:
	if elapsed<float(ready_at.get(id,0.0)):return
	var speed:=velocity.length()
	if speed<.24:return
	var interval:=.33 if quality==0 else .19
	ready_at[id]=elapsed+interval
	var p2:=Vector2(p.x,p.z)
	ripple_sources[cursor]=Vector4(p2.x,p2.y,0.0,clampf(strength+speed*.12,.16,1.0))
	cursor=(cursor+1)%CAPACITY
	if quality>0 and speed>.9 and not emitters.is_empty():
		var splash:=emitters[splash_cursor]
		splash_cursor=(splash_cursor+1)%emitters.size()
		splash.position=Vector3(p.x,water_level+.025,p.z)
		splash.amount=10 if quality==1 else 18
		splash.initial_velocity_max=clampf(1.0+speed*.42,1.4,3.8)
		splash.restart()
		splash.emitting=true

func advance(dt:float,players:Array,parcels:Array,vehicle:Node3D,flow:float)->void:
	elapsed+=dt
	for i in CAPACITY:
		var ripple:=ripple_sources[i]
		if ripple.w<=0:continue
		ripple.z+=dt
		if ripple.z>1.85:ripple.w=0
		ripple_sources[i]=ripple
	for actor in players:
		if not is_instance_valid(actor) or not actor.visible or actor.seat>=0:continue
		var p:Vector3=actor.position
		if on_water(p) and p.y<water_level-.035:
			disturb(actor.get_instance_id(),p,actor.velocity,.34)
	for parcel in parcels:
		if not is_instance_valid(parcel) or parcel.place!=-1 or not parcel.visible:continue
		var p:Vector3=parcel.position
		if on_water(p) and p.y-parcel.spec.size.y*.5<water_level:
			disturb(parcel.get_instance_id(),p,parcel.linear_velocity,.28+minf(parcel.mass*.009,.36))
	if is_instance_valid(vehicle) and on_water(vehicle.position) and vehicle.position.y<water_level+.24:
		disturb(vehicle.get_instance_id(),vehicle.position,vehicle.linear_velocity,.68)
	material.set_shader_parameter("ripple_sources",ripple_sources)
	material.set_shader_parameter("flow_speed",flow)
