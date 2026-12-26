extends RefCounted
# Additive, skeleton-space motion. Never advance a separate walk cycle or move
# the CharacterBody here. IK resolves ground and hand contacts afterwards.
var rig:Skeleton3D
var weight:=0.0
var crouch:=0.0
var shift:=0.0
var pitch:=0.0
var roll:=0.0
var twist:=0.0
var swing:=Vector3.ZERO
var lag:=Vector3.ZERO
var breath:=0.0
var effort:=0.0
var last_velocity:=Vector3.ZERO
var last_yaw:=0.0
var bones:Dictionary={}

func setup(skeleton:Skeleton3D)->void:
	rig=skeleton
	for id in rig.get_bone_count():bones[rig.get_bone_name(id)]=id

func rotate(name:String,angles:Vector3)->void:
	var id:int=bones[name]
	var pose:=rig.get_bone_global_pose(id)
	pose.basis=Basis.from_euler(angles)*pose.basis
	rig.set_bone_global_pose(id,pose)

func apply(c:Courier,dt:float,phase:float,moving:bool,grip:float,kg:float,enabled:bool)->void:
	var follow:=1.0-exp(-9*dt)
	var accel:=(c.velocity-last_velocity).limit_length(24*dt)/maxf(dt,.0001)
	last_velocity=c.velocity
	var turn_rate:=clampf(wrapf(c.yaw-last_yaw,-PI,PI)/maxf(dt,.0001),-4,4)
	last_yaw=c.yaw
	weight=lerpf(weight,float(enabled),1-exp(-16*dt))
	if weight<.001:return
	var support:=sin(phase*TAU) if moving else 0.0
	var floor_local:=c.basis.inverse()*c.footing
	var load_ratio:=clampf(kg/45.0,0,1.45)
	var high:=maxf(0,c.moment.y-kg)*.007
	var tension:=clampf(load_ratio*.74+absf(c.lean)*.38+c.stumble*.43+c.fatigue*.006,0,1)
	effort=lerpf(effort,tension,follow)
	breath+=dt*(2.8+effort*3.4)
	var respond:=c.basis.inverse()*accel
	var inertia:=Vector3(respond.x*.004,0,respond.z*.003).limit_length(.095)
	swing=swing.lerp(inertia+Vector3(turn_rate*.027,0,0),1-exp(-7*dt))
	lag=lag.lerp(swing,1-exp(-4*dt))
	var strain:=clampf(c.lean,-1,1)
	var catch:=c.stumble*signf(strain)
	var grip_dip:=c.grip_fraction*grip
	var reach:=0.0
	if c.held>=0 and c.motion.depot:
		var object:Parcel=c.motion.depot.boxes[c.held]
		var level:=c.to_local(object.to_global(object.anchor(c.motion.role))).y
		reach=clampf(.87-level,0,.56)*grip
	var manual:=float((c.flags>>3)&1)-float((c.flags>>2)&1)
	# Actor faces -Z, while the GLB's forward direction is +Z.
	shift=lerpf(shift,clampf(-strain*.052+c.moment.x*.0015-support*.022*effort,-.08,.08),follow)
	crouch=lerpf(crouch,minf(.15,effort*.026+grip_dip*.082+c.stumble*.08+high*.04+reach*.26),follow)
	pitch=lerpf(pitch,clampf(c.pitch_load+floor_local.z*.21+reach*.36-swing.z+.012*sin(breath),-.23,.33),follow)
	roll=lerpf(roll,clampf(strain*.32-c.moment.x*.008+manual*.105+floor_local.x*.24+swing.x,-.42,.42),follow)
	twist=lerpf(twist,turn_rate*.035+support*effort*.026,follow)
	var hips:int=bones["Body"]
	var pelvis:=rig.get_bone_global_pose(hips)
	pelvis.origin+=Vector3(shift,-crouch+.004*sin(breath),-.023*grip)*weight
	pelvis.basis=Basis.from_euler(Vector3(pitch*.20,-twist*.46,roll*.22)*weight)*pelvis.basis
	rig.set_bone_global_pose(hips,pelvis)
	rotate("Chest",Vector3(pitch*.8,twist,roll*.78)*weight)
	rotate("Head",Vector3(-pitch*.76,-twist*.55,-roll*.65)*weight)
	# The free arm counters a side load; the occupied arm is solved to its contact.
	var brace:=clampf(absf(strain)*.86+c.stumble*.48+absf(manual)*.24,0,1)
	for side:int in [-1,1]:
		var s:=str(side)
		var spread:=brace*(.76+.34*side*strain)+effort*.09
		rotate("Arm"+s,Vector3(-catch*.18,0,side*spread)*(1-grip)*weight)
		rotate("Ear"+s,Vector3(-.13*effort+lag.z*.6,.04*support*side*effort,lag.x*.58)*weight)
	rotate("Tail",Vector3(-.16*effort,lag.x*1.5-twist*.6,roll*.45)*weight)
	rotate("Brush",Vector3(lag.z,lag.x*1.5,-roll*.26)*weight)

