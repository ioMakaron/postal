class_name Parcel extends RigidBody3D
# The courier sweeps against cargo. Jolt must not also push it out of
# the kinematic capsule at the courier's full walking speed.
const FREE_MASK:=1|4|8
const S=preload("res://shape.gd")
const CARGO_SHADER=preload("res://environment/cargo_material.gdshader")
const Harness=preload("res://characters/parcel_harness.gd")
var visual:=Node3D.new()
var harness_root:Node3D
var spec:ParcelSpec
var kind:int
var place:=-1
var slot:=-1
var order:=-1
var condition:=100.0
var age:=0.0
var previous:=Vector3.ZERO
var replica:=false
var grips:Dictionary={}
var grip_depth:=[0.0,0.0]
var shock:=0.0
func build(k:int)->void:
	kind=k
	spec=ParcelSpec.make(k)
	mass=spec.kg
	var d:=spec.size
	S.hit(self,d)
	add_child(visual)
	var paint:Color=Color(["c18c50","cb9351","b67c43","eed19a","60737a","973933","dddebb","c68b46","a96637","cec5af"][k])
	var body_material:=ShaderMaterial.new()
	body_material.shader=CARGO_SHADER
	body_material.set_shader_parameter("base_color",paint)
	body_material.set_shader_parameter("enamel",k in [4,5,9])
	var body:=S.piece(visual,Vector3.ZERO,d,paint.to_html())
	body.material_override=body_material
	if k==9:
		# Worn enamel doors, gasket, handles and ventilated toe plate retain the cargo envelope.
		S.piece(visual,Vector3(0,.38,.438),Vector3(.90,.035,.025),"4e514a")
		for pair in [[.65,.53],[-.29,1.25]]:
			var door:=S.piece(visual,Vector3(0,pair[0],.435),Vector3(.885,pair[1],.035),"d6cfba")
			door.material_override=body_material
		S.piece(visual,Vector3(-.35,.63,.464),Vector3(.045,.23,.055),"535c55")
		S.piece(visual,Vector3(-.35,-.10,.464),Vector3(.045,.43,.055),"535c55")
		S.piece(visual,Vector3(0,-.865,.437),Vector3(.86,.115,.025),"555c57")
		for slot in 9:S.piece(visual,Vector3(-.34+slot*.085,-.865,.453),Vector3(.047,.072,.012),"373c38")
	elif k!=8:
		S.piece(visual,Vector3.ZERO,Vector3(.055,d.y+.007,d.z+.007),"704635")
		S.piece(visual,Vector3.ZERO,Vector3(d.x+.009,.05,d.z+.009),"f4cb79")
		S.piece(visual,Vector3(d.x*.22,d.y*.19,d.z*.5),Vector3(.125,.085,.014),"a62e22" if spec.fragile else "fff0dd")
	if k<8:
		harness_root=Harness.new().build(d)
		visual.add_child(harness_root)
		harness_root.visible=false
	continuous_cd=true
	contact_monitor=true
	max_contacts_reported=4
	angular_damp=2.8
	collision_layer=4
	collision_mask=FREE_MASK

func nudge(direction:Vector3,impulse:float)->void:
	if place!=-1 or replica or not grips.is_empty():return
	# Repeated commands must not stack into a launch.
	var max_speed:=minf(4.0,18.0/mass)
	var room:=maxf(0.0,max_speed-linear_velocity.dot(direction))
	if room>0:apply_central_impulse(direction*minf(impulse,room*mass))

func locate(who:int,where:=-1)->void:
	visual.transform=Transform3D.IDENTITY
	place=who
	slot=where
	if is_instance_valid(harness_root):harness_root.visible=who in [0,1] and where>=0 and where<3
	visible=who!=-2
	freeze=replica or who!=-1
	collision_layer=4 if who==-1 and not replica else 0
	collision_mask=FREE_MASK if collision_layer else 0
	if who!=-1:
		grips.clear()
		linear_velocity=Vector3.ZERO
		angular_velocity=Vector3.ZERO
	previous=Vector3.ZERO
	sleeping=false
func step(dt:float,field:RangeMap)->void:
	if place==-2:return
	age+=dt
	var hit:=0.0
	if place==-1:
		# Avoid overwriting impulses queued earlier in this physics tick.
		if linear_velocity.length_squared()>25*25:linear_velocity=linear_velocity.limit_length(25)
		if angular_velocity.length_squared()>9*9:angular_velocity=angular_velocity.limit_length(9)
		if get_contact_count()>0:hit=maxf(0,previous.distance_to(linear_velocity)-4.4)
		previous=linear_velocity
		if absf(position.z+20)<6 and position.y<spec.size.y*.5:
			var submerged:=clampf((spec.size.y*.5-position.y+RangeMap.WATER_LEVEL)/spec.size.y,0,1)
			if submerged>0:
				var buoy:=5.0 if kind in [4,9] else 17.0
				apply_central_force(mass*submerged*(Vector3(field.flow*2,buoy,0)-linear_velocity*2))
	if absf(position.z+20)<6 and position.y<spec.size.y*.5+RangeMap.WATER_LEVEL:condition-=dt*2
	if spec.upright and basis.y.y<.75:condition-=dt*3
	if spec.expiry and age>spec.expiry:condition-=dt*.55
	condition=clampf(condition-hit*(5 if spec.fragile else 2),0,100)

# Grips are in object space. The force solver and both hand IK targets
# use the same contacts, even when the box tips or a camera turns.
func anchor(i:int)->Vector3:
	var point:Vector3=grips.get(i,Vector3.ZERO)
	if kind==9:point.y=lerpf(-.18,-.35,grip_depth[i])
	return point

func share(i:int)->float:
	if grips.size()<2:return mass
	var a:=anchor(i)
	var b:=anchor(1-i)
	var span:=(basis*(b-a)).slide(Vector3.UP)
	# Project the centre of mass between the two supports.
	var arm:=(basis*b).slide(Vector3.UP)
	var ratio:=arm.dot(span)/maxf(.001,span.length_squared())
	return mass*clampf(ratio,.18,.82)

func pull(i:int,c:Courier,dt:float)->bool:
	var point:=anchor(i)
	var offset:=basis*point
	var height:=lerpf(.98,.65,grip_depth[i]) if kind>=8 else .90
	var distance:=.565 if kind>=8 else .48+spec.size.z*.5
	var forward:=-c.basis.z if c.hold_facing.is_zero_approx() else c.hold_facing
	var goal:=c.position+Vector3.UP*height+forward*distance
	var delta:=goal-position-offset
	if delta.length()>2.9:return false
	c.reach_error=(position+offset-goal).slide(Vector3.UP)
	c.grip_fraction=grip_depth[i]
	var v:=linear_velocity+angular_velocity.cross(offset)
	var kg:=share(i)
	var strength:=minf(kg,34.0)
	var acceleration:=delta*84+(c.velocity-v)*15+Vector3.UP*9.8
	# Limit horizontal and lifting forces separately so two couriers at
	# slightly different distances do not lose their vertical support.
	var support:=(acceleration*strength).slide(Vector3.UP).limit_length(260)
	support.y=clampf(acceleration.y*strength,-350,520)
	if kind==9 and grips.size()==1:
		# One person can brace the near edge, but cannot lift the entire fridge.
		support.y=minf(support.y,mass*4.9)
	apply_force(support,offset)
	if kind<8:
		var error:Basis=(c.basis*Basis(Vector3.UP,c.turn))*basis.inverse()
		var q:=error.get_rotation_quaternion()
		apply_torque((q.get_axis()*sin(q.get_angle()*.5)*5-angular_velocity*.6).limit_length(6)*mass)
	elif grips.size()==2:
		apply_torque((basis.y.cross(Vector3.UP)*9-angular_velocity*.9)*mass)
	c.lean+=dt*delta.dot(c.basis.x)*strength*.025
	return true
func data()->Array:
	return [transform,place,slot,order,condition,age,linear_velocity,angular_velocity]
func restore(a:Array,blend:float)->void:
	var changed:bool=place!=a[1] or slot!=a[2]
	if changed:locate(a[1],a[2])
	transform=transform.interpolate_with(a[0],1 if changed else blend)
	order=a[3]
	condition=a[4]
	age=a[5]
	if not replica:
		linear_velocity=a[6]
		angular_velocity=a[7]