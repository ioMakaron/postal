class_name Sidecar extends RigidBody3D
const S=preload("res://shape.gd")
const SEATS:=[Vector3(-.39,.5,-.2),Vector3(-.39,.52,.51),Vector3(.62,.35,0)]
const RACK:=[Vector3(.65,.5,-.24),Vector3(.65,.5,.32),Vector3(.65,1.1,.03)]
var bars:Node3D
var cfg:=BikeSpec.new()
var fuel:=9.0
var wheels:Array[Node3D]=[]
var rays:Array[RayCast3D]=[]
var depot:Depot
var last:=Vector3.ZERO
var stuck:=false
var slip:=0.0
var throttle:=0.0
var replica:=false
func setup(d:Depot)->void:
	depot=d
	mass=cfg.dry_mass
	collision_layer=8
	collision_mask=15
	position=Vector3(4,1,4)
	center_of_mass_mode=CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass=Vector3(0,-.22,0)
	angular_damp=1.7
	continuous_cd=true
	S.hit(self,Vector3(.55,.67,1.99),Vector3(-.39,.08,0))
	S.hit(self,Vector3(.92,.51,1.48),Vector3(.62,.02,0))
	var model:Node3D=preload("res://steering.glb").instantiate()
	add_child(model)
	model.rotation.y=PI
	model.position.y=-.64
	bars=model.find_child("Handlebars",true,false)
	for p:Vector3 in [Vector3(-.39,.1,-.88),Vector3(-.39,.1,.88),Vector3(1.13,.1,.24)]:
		var ray:=RayCast3D.new()
		add_child(ray)
		ray.position=p
		ray.collision_mask=1
		ray.target_position=Vector3.DOWN*.94
		rays.append(ray)
		var w:=Node3D.new()
		add_child(w)
		w.position=p-Vector3.UP*.55
		wheels.append(w)
		var mesh:Node3D=model.find_child("Wheel"+str(wheels.size()-1),true,false)
		mesh.reparent(w,false)
		mesh.position=Vector3.ZERO
		mesh.rotation.y=PI
func handle(i:int)->Vector3:
	return bars.to_global(Vector3(i*.355,.044,-.097))
func _process(dt:float)->void:
	for w in wheels:
		var mesh:Node3D=w.get_child(0)
		mesh.rotate_object_local(Vector3.RIGHT,-linear_velocity.dot(basis.z)*dt/.345)
func occupied(s:int)->bool:
	for c in depot.people:
		if c.seat==s:return true
	return false
func exit_seat(c:Courier)->void:
	# Use a horizontal offset even if the sidecar has rolled over.
	var right:=Vector3.UP.cross(basis.z).normalized()
	if right.is_zero_approx():right=Vector3.RIGHT
	var side:=1 if c.seat==2 else -1
	for direction in [side,-side]:
		var at:=position+right*(2.0 if direction==1 else -1.65)
		var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP,at-Vector3.UP*2,1)
		var floor_hit:=get_world_3d().direct_space_state.intersect_ray(ray)
		if not floor_hit.is_empty():
			if floor_hit.normal.y<cos(c.floor_max_angle):continue
			at.y=floor_hit.position.y+.02
		var pose:=Transform3D(Basis(Vector3.UP,c.yaw),at)
		if c.test_move(pose,Vector3.ZERO):continue
		c.stand_at(at)
		c.velocity=linear_velocity
		return
func load_box(i:int,item:Parcel)->void:
	var c:=depot.people[i]
	if c.seat>=0 or c.position.distance_to(position)>3.3 or occupied(2) or item.kind>=8:return
	var held:=c.held>=0 and depot.boxes[c.held]==item
	if item.place!=i and not held:return
	for slot in 3:
		if depot.boxes.any(func(b:Parcel)->bool:return b.place==2 and b.slot==slot):continue
		if held:c.held=-1
		item.locate(2,slot)
		return

func board(c:Courier,seat:int)->void:
	if seat<0 or seat>2 or occupied(seat) or c.held>=0 or c.seat>=0:return
	if c.position.distance_to(position)>3.3:return
	if seat==2 and depot.boxes.any(func(b:Parcel)->bool:return b.place==2):return
	c.seat=seat
	c.collision_layer=0
	c.reset_movement()

func interact(i:int,key:int)->void:
	var c:=depot.people[i]
	if c.seat>=0:
		if key==KEY_V:exit_seat(c)
		return
	if c.position.distance_to(position)>3.3:return
	var cargo:Array[Parcel]=[]
	for b in depot.boxes:
		if b.place==2:cargo.append(b)
	if key==KEY_V and c.held<0:
		for s in ([2,1,0] if c.flags&2 else [0,1,2]):
			if not occupied(s) and (s!=2 or cargo.is_empty()):
				board(c,s)
				return
	if key==KEY_C and not occupied(2):
		if c.held>=0:
			load_box(i,depot.boxes[c.held])
		elif cargo.size():
			var b:Parcel=cargo.back()
			depot.discard(i,b)
	if key==KEY_U and position.distance_to(Vector3(7,0,-8))<5:fuel=cfg.tank
	if key in [KEY_B,KEY_H]:
		var dir:=position-c.position
		dir.y=0
		apply_impulse(dir.normalized()*(220 if key==KEY_B else -210)+Vector3.UP*55,Vector3.UP*.42)
	if key==KEY_Y:
		var other:=depot.people[1-i]
		var both:=other.visible and other.position.distance_to(position)<3.3
		apply_central_impulse(Vector3.UP*(500 if both else 260))
		apply_torque_impulse(basis.z*(190 if both else 95)*(-1 if basis.x.y>0 else 1))
func recover()->void:
	transform=Transform3D(Basis.IDENTITY,Vector3(4,1,4))
	linear_velocity=Vector3.ZERO
	angular_velocity=Vector3.ZERO
	last=Vector3.ZERO
func step(dt:float)->void:
	var driver:Courier
	var total:=cfg.dry_mass
	var moment:=Vector3(0,-.22,0)*total
	for c in depot.people:
		if c.seat<0:continue
		if c.seat==0:driver=c
		c.transform=transform.translated_local(SEATS[c.seat])
		c.velocity=linear_velocity
		var kg:=54+c.load_kg
		total+=kg
		moment+=SEATS[c.seat]*kg
	var shock:=linear_velocity.distance_to(last)
	last=linear_velocity
	for b in depot.boxes:
		if b.place!=2:continue
		b.transform=transform.translated_local(RACK[b.slot])
		if shock>cfg.shock_limit:
			b.locate(-1)
			b.linear_velocity=linear_velocity
			b.condition=maxf(0,b.condition-shock*2)
		else:
			total+=b.mass
			moment+=RACK[b.slot]*b.mass
	if mass!=total:
		mass=total
		center_of_mass=moment/total
	var steer:float=-driver.move.x*.51 if driver else 0.0
	bars.rotation.y=lerp_angle(bars.rotation.y,steer,1-exp(-12*dt))
	throttle=-driver.move.y if driver and fuel>0 else 0.0
	var brake:=not driver or bool(driver.flags&2)
	var grip:=depot.field.grip(position)
	var mud:=depot.field.surface(position)=="Грязь"
	slip=0
	for k in 3:
		var r:=rays[k]
		var w:=wheels[k]
		var depth:=r.global_position.distance_to(r.get_collision_point()) if r.is_colliding() else .94
		w.position=r.position-Vector3.UP*clampf(depth-.345,.1,.58)
		w.rotation.y=steer if k==0 else 0.0
		if not r.is_colliding():continue
		var at:=r.get_collision_point()-position
		var n:=r.get_collision_normal()
		var v:=linear_velocity+angular_velocity.cross(at-center_of_mass)
		var spring:=clampf((.82-depth)*cfg.suspension-v.dot(n)*cfg.damping,0,6000)
		apply_force(n*spring,at)
		var forward:=-w.global_basis.z.slide(n).normalized()
		var side:=forward.cross(n)
		var speed:=v.dot(forward)
		var drive:=throttle*cfg.power if k==1 else 0.0
		var limit:=spring*grip*1.55
		var drag:=speed*(260 if brake else (84 if mud else 9))
		if mud:drag+=clampf(speed*350,-125,125)
		var f:=clampf(drive-drag,-limit,limit)
		if k==1:slip=absf(drive-drag-f)
		apply_force(forward*f-side*clampf(side.dot(v)*540,-limit,limit),at*.56)
	stuck=mud and linear_velocity.length()<.65 and absf(throttle)>.5
	fuel=maxf(0,fuel-dt*absf(throttle)*cfg.fuel_rate)
	linear_velocity=linear_velocity.limit_length(23)
	angular_velocity=angular_velocity.limit_length(6)
	if position.y< -10:recover()
func state()->Array:
	return [transform,linear_velocity,angular_velocity,fuel,stuck,slip]
func apply(s:Array,t:float)->void:
	bars.rotation.y=lerp_angle(bars.rotation.y,clampf(angular_velocity.y*.2,-.51,.51),t)
	transform=transform.interpolate_with(s[0],t)
	linear_velocity=s[1]
	angular_velocity=s[2]
	fuel=s[3]
	stuck=s[4]
	slip=s[5]