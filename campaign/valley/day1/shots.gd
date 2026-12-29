extends Node3D
## Day one. Only the story controller advances this clock, including during skip.
const Bus = preload("res://campaign/arrival/bus.glb")
const Shelter = preload("res://campaign/arrival/shelter.gd")
const LENGTH := {"bus":14.0, "post":4.6, "bike":4.4, "evening":6.2}
const CRUISE := 12.0
const BRAKE := 4.0
const PARKED := 0.6

var valley
var camera: Camera3D
var bus: Node3D
var wheels: Array[Node3D] = []
var road := Curve3D.new()
var stop_point: Vector3
var post_point: Vector3
var bike_point: Vector3
var home_point: Vector3
var home_angle := 0.0
var playing := ""
var elapsed := 0.0
var saved_pose: Transform3D
var saved_fov: float

func setup(v,stop:Vector3,post:Vector3,garage:Vector3,home:Vector3) -> void:
	valley=v
	camera=v.camera
	stop_point=v.at_ground(stop)
	post_point=v.at_ground(post)
	bike_point=v.at_ground(garage)
	home_point=v.at_ground(home)
	for lot in v.network.lots[0]:
		if Vector2(lot[0]-home.x,lot[1]-home.z).length_squared()<1.0:
			home_angle=lot[2]
			break
	# Route 0 runs from the post office to the farm. Sample it backwards.
	# Driver faces local -Z. The door is at +X, 3.3 m ahead of the origin.
	var path:Array=v.network.roads[0]
	var closest:=1
	var best:=INF
	for i in range(1,path.size()-1):
		var d:=Vector2(path[i][0]-stop.x,path[i][1]-stop.z).length_squared()
		if d<best:
			closest=i
			best=d
	var forward:Vector3=(v.xyz(path[closest-1])-v.xyz(path[closest+1])).slide(Vector3.UP).normalized()
	var side:=forward.cross(Vector3.UP)
	var end_point:Vector3=v.at_ground(stop-forward*3.2-side*3.5)
	road.add_point(end_point)
	for i in range(closest+1,path.size()):
		var point:Vector3=v.xyz(path[i])
		if (point-end_point).dot(-forward)<2.:continue
		road.add_point(point)
		if end_point.distance_to(point)>160.:break
	var shelter:=Shelter.new()
	shelter.name="WestTerminal"
	add_child(shelter)
	shelter.global_position=v.at_ground(stop+side*2.75)
	shelter.rotation.y=atan2(-side.x,-side.z)
	bus=Bus.instantiate()
	bus.visible=false
	add_child(bus)
	split_steps()
	for w in bus.find_children("Wheel*", "MeshInstance3D", true, false):
		wheels.append(w)

func start(key:String) -> void:
	finish()
	if not LENGTH.has(key):return
	saved_pose=camera.global_transform
	saved_fov=camera.fov
	playing=key
	elapsed=0.
	bus.visible=key=="bus"
	advance(0.)

func finish() -> void:
	if playing.is_empty():return
	playing=""
	bus.visible=false
	camera.global_transform=saved_pose
	camera.fov=saved_fov
	camera.reset_physics_interpolation()

func advance(dt:float) -> bool:
	if playing.is_empty():return true
	elapsed+=maxf(0.,dt)
	var duration:float=LENGTH[playing]
	if elapsed>=duration:
		finish()
		return true
	var u:=smoothstep(0.,duration,elapsed)
	match playing:
		"bus":_arrival()
		"post":
			# Drift across the yard towards the blue sign, just above the counter.
			var porch:=post_point+Vector3(-2.1,2.65,-5.7)
			var offset:=Vector3(10.,5.2,8.5).lerp(Vector3(1.,1.84,4.15),u)
			_frame(post_point+offset,porch+Vector3(1.3*(1.-u),0.,0.),45.)
		"bike":
			var angle:=lerpf(.72,-.32,u)
			var offset:=Vector3(sin(angle)*3.8,lerpf(.72,1.54,u),cos(angle)*3.8)
			_frame(bike_point+offset,bike_point+Vector3.UP*.68,40.)
		"evening":
			# Pull up from the cottage so the western fields and sky enter the frame.
			var offset:=Vector3(-1.,2.6,12.).rotated(Vector3.UP,home_angle)
			offset=offset.lerp(Vector3(13.,13.,10.),u)
			_frame(home_point+offset,home_point+Vector3(-4.*u,2.+8.*u,0.),lerpf(42.,55.,u))
	return false

func park() -> void:
	elapsed=LENGTH.bus
	bus.show()
	_arrival()

func _arrival() -> void:
	# Integral of a constant speed followed by uniform deceleration.
	stairs.visible=elapsed>13.25
	stairs.position.x=-.82*(1.-smoothstep(13.25,13.68,elapsed))
	var remaining:=maxf(0.,float(LENGTH.bus)-PARKED-elapsed)
	var metres:=CRUISE*(remaining-BRAKE*.5) if remaining>BRAKE else .5*CRUISE*remaining*remaining/BRAKE
	var point:=road.sample_baked(metres)
	var ahead:=road.sample_baked(maxf(0.,metres-2.64))
	var behind:=road.sample_baked(metres+2.56)
	var direction:=(ahead-behind).slide(Vector3.UP).normalized()
	var front:Vector3=valley.at_ground(point+direction*2.64)
	var rear:Vector3=valley.at_ground(point-direction*2.56)
	point.y=lerpf(rear.y,front.y,2.56/5.2)+.024
	bus.global_transform=Transform3D(Basis.looking_at(front-rear,Vector3.UP),point)
	for wheel in wheels:wheel.rotation.x=metres/.5
	var side:=direction.cross(Vector3.UP)
	if elapsed<4.8:
		var a:=elapsed/4.8
		_frame(point-side*(24.-6.*a)-direction*(12.-4.*a)+Vector3.UP*(14.-6.*a),
			point+direction*5.+Vector3.UP*2.,46.)
	elif elapsed<12.1:
		var a:=(elapsed-4.8)/7.3
		_frame(point+direction*(11.-3.*a)+side*5.+Vector3.UP*(2.35-.86*a),
			point+direction*1.5+Vector3.UP*1.6,47.)
	else:
		var a:=smoothstep(12.1,13.8,elapsed)
		var eye:=stop_point+direction*(10.-2.*a)+side*1.5+Vector3.UP*(2.6-.8*a)
		_frame(eye,point.lerp(stop_point,.18+.44*a)+Vector3.UP*1.37,41.+4.*a)

func _frame(eye:Vector3,target:Vector3,fov:float) -> void:
	eye.y=maxf(eye.y,valley.elevation(eye)+.42)
	camera.fov=fov
	camera.look_at_from_position(eye,target,Vector3.UP)


# The parked bus includes three extended treads. Isolate those existing
# triangles on the local instance so they slide under the floor in transit.
var stairs:=Node3D.new()
func split_steps() -> void:
	bus.add_child(stairs)
	for part in ["BusCabin","BusHardware"]:
		var source:MeshInstance3D=bus.find_child(part,true,false)
		if not source:continue
		var original:=source.mesh
		var body:=ArrayMesh.new()
		for surface in original.get_surface_count():
			var arrays:=original.surface_get_arrays(surface)
			var material:=original.surface_get_material(surface)
			if surface==1:
				var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
				var fixed:=PackedInt32Array()
				var sliding:=PackedInt32Array()
				for i in range(0,indices.size(),3):
					var p:=verts[indices[i]]
					var step:=p.x>1.23 and p.y<.75 and p.z< -2.9 and p.z> -3.82
					for j in 3:
						if step:sliding.append(indices[i+j])
						else:fixed.append(indices[i+j])
				if not sliding.is_empty():
					var tread:=MeshInstance3D.new()
					var mesh:=ArrayMesh.new()
					arrays[Mesh.ARRAY_INDEX]=sliding
					mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
					tread.mesh=mesh
					tread.material_override=material
					stairs.add_child(tread)
					tread.transform=source.transform
					arrays[Mesh.ARRAY_INDEX]=fixed
			body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			body.surface_set_material(surface,material)
		source.mesh=body
