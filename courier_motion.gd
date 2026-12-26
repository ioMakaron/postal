extends RefCounted
# Clocked from actual travel, independent of the host's simulation rate.
var tree:AnimationTree
var player:AnimationPlayer
var phase:=0.0
var current:=""
var elapsed:=0.0
var previous:Vector3
var rig:Skeleton3D
var actor:Courier
var expression=preload("res://courier_face.gd").new()
var ik=preload("res://limb_ik.gd").new()
var depot:Depot
var bike:Sidecar
var locks:Dictionary={}
var air:=false
var old_held:=-1
var old_seat:=-1
var event:=""
var remaining:=0.0
var grip:=0.0
var reach_shift:=Vector3.ZERO
var grips:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var anticipation:=0.0
var angle:=0.0
var lateral:=0.0
var last_clock:=""
var fade:=0.0
var last_time:=0.0
var initialized:=false
var visual_start:=Transform3D.IDENTITY
var last_visual:=Transform3D.IDENTITY
var seat_mix:=0.0
var mass_mix:=0.0
var latest_speed:=0.0
var role:=0
const LOOP:=["Idle","Burden","Hold","Ride","Passenger","Sidecar","Rescue"]
var clips:Dictionary={}
const STRIDE:={"Walk":1.06666667,"Haul":.92,"Run":1.62,"Sprint":2.16,"Carry":1.18,"Together":.88}
const DUTY:={"Walk":.51,"Haul":.545,"Run":.314,"Sprint":.24,"Carry":.415,"Together":.555}
func setup(c:Courier,model:Node3D,skeleton:Skeleton3D)->void:
	actor=c
	rig=skeleton
	ik.rig=rig
	expression.setup(model)
	previous=c.position
	player=model.find_children("*","AnimationPlayer",true,false)[0]
	tree=AnimationTree.new()
	model.add_child(tree)
	tree.name="PostalMotion"
	tree.anim_player=tree.get_path_to(player)
	tree.root_node=tree.get_path_to(player.get_node(player.root_node))
	tree.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var graph:=AnimationNodeBlendTree.new()
	var state:=AnimationNodeTransition.new()
	state.xfade_time=.135
	graph.add_node("Pose",state,Vector2(570,50))
	graph.connect_node("output",0,"Pose")
	for key in player.get_animation_list():
		if key=="RESET":continue
		var a:=player.get_animation(key)
		clips[key]=a.length
		var node:=AnimationNodeAnimation.new()
		node.animation=key
		var seek:=AnimationNodeTimeSeek.new()
		var idx:=state.get_input_count()
		state.set_input_count(idx+1)
		state.set_input_name(idx,key)
		graph.add_node(key,node,Vector2(0,idx*135))
		graph.add_node(key+"Clock",seek,Vector2(260,idx*135))
		graph.connect_node(key+"Clock",0,key)
		graph.connect_node("Pose",idx,key+"Clock")
	tree.tree_root=graph
	tree.active=true
	assert(clips.has("Walk") and clips.has("Ride"))
func signal_pose(action:String)->void:
	event=action
	remaining=clips[action]
func play(key:String,dt:float)->void:
	if current!=key:
		last_clock=current
		last_time=elapsed
		fade=.135
		current=key
		elapsed=0
		tree.set("parameters/Pose/transition_request",key)
	var time:=elapsed
	if key=="Tumble":time=1.55-actor.down
	if key=="Air":time=clampf((6-actor.velocity.y)/12.0,0,1)*float(clips[key])
	seek_clip(key,time)
	if fade>0 and last_clock!="":
		seek_clip(last_clock,last_time)
		last_time+=dt
		fade-=dt
	# Constant local offsets may be omitted by the GLB importer.
	# Undo the previous procedural pass before blending a fresh pose.
	rig.reset_bone_poses()
	tree.advance(dt)
	elapsed+=dt
func seek_clip(key:String,time:float)->void:
	if key in STRIDE:time=phase*float(clips[key])
	elif key in LOOP:time=fposmod(time,float(clips[key]))
	else:time=clampf(time,0,float(clips[key]))
	tree.set("parameters/"+key+"Clock/seek_request",time)
func select_pose(speed:float,dt:float)->String:
	remaining=maxf(0,remaining-dt)
	if old_seat!=actor.seat:
		signal_pose("Exit" if actor.seat<0 else "Mount")
		visual_start=last_visual
		seat_mix=1
		old_seat=actor.seat
	if old_held!=actor.held:
		if actor.held>=0:signal_pose("Take")
		elif event!="Toss" or remaining<=0:signal_pose("Place")
		old_held=actor.held
	if actor.down>0:
		remaining=0
		air=false
		return "Tumble"
	if actor.carried_by>=0:return "Rescue"
	if remaining>0 and event in ["Mount","Exit"]:return event
	if actor.seat>=0:return ["Ride","Passenger","Sidecar"][actor.seat]
	if (not actor.is_on_floor() and absf(actor.velocity.y)>.9) or (air and not actor.is_on_floor() and actor.multiplayer.is_server()):
		air=true
		return "Air"
	if air:
		air=false
		signal_pose("Land")
	if remaining>0:return event
	if absf(actor.lean)>(.41 if current.begins_with("Brace") else .58):
		return "BraceL" if actor.lean>0 else "BraceR"
	if actor.held>=0:
		if speed<.13:return "Hold"
		return "Together" if depot and depot.boxes[actor.held].kind>=8 else "Carry"
	if speed<.13:return "Burden" if actor.load_kg>=10 else "Idle"
	if speed>(5.04 if current=="Sprint" else 5.65):return "Sprint"
	if speed>(2.43 if current=="Run" else 2.75):return "Run"
	return "Haul" if actor.load_kg>=10 else "Walk"
func update(dt:float,kg:float)->void:
	var delta:=actor.global_position-previous
	previous=actor.global_position
	var distance:=Vector2(delta.x,delta.z).length()
	if not initialized or distance>1.0:
		locks.clear()
		distance=0
		if not initialized:last_visual=actor.global_transform
		initialized=true
	latest_speed=distance/dt
	var key:=select_pose(latest_speed,dt)
	var relative:=actor.global_basis.inverse()*delta
	var backwards:=relative.z>absf(relative.x)*.85
	if key in STRIDE:
		phase=fposmod(phase+distance/float(STRIDE[key])*(-1 if backwards else 1),1)
	var target_angle:=0.0
	if distance>.001 and key in STRIDE and actor.held<0:
		target_angle=atan2(-relative.x,-relative.z)
		if backwards:target_angle=wrapf(target_angle+PI,-PI,PI)
	angle=lerp_angle(angle,target_angle,1-exp(-16*dt))
	var pose_node:=actor.skin
	pose_node.transform=Transform3D(Basis(Vector3.UP,angle),Vector3.ZERO)
	if seat_mix>0:
		seat_mix=maxf(0,seat_mix-dt/.43)
		pose_node.global_transform=actor.global_transform.interpolate_with(visual_start,smoothstep(0,1,seat_mix))
	last_visual=pose_node.global_transform
	mass_mix=lerpf(mass_mix,clampf(kg/45,0,1),1-exp(-7*dt))
	var desired:=1.0 if actor.held>=0 and actor.seat<0 and actor.down<=0 else 0.0
	if key=="Take":desired*=smoothstep(.01,.19,elapsed)
	grip=move_toward(grip,desired,dt*8)
	play(key,dt)
	if actor.held<0:
		reach_shift=reach_shift.lerp(Vector3.ZERO,1-exp(-dt*13))
		pose_node.position+=reach_shift
	if key in STRIDE or key in ["Idle","Burden","Hold","Land","Place","Take"]:
		balance(dt)
	if actor.held>=0 and depot and grip>0:fit_grip(depot.boxes[actor.held],dt)
	if key in STRIDE or key in ["Idle","Burden","Hold","Land","Place","Take"]:
		feet(key)
	else:locks.clear()
	if grip>0 and actor.held>=0 and depot:hands(depot.boxes[actor.held])
	if actor.seat>=0 and bike:mount()
	expression.update(dt,key,elapsed,kg,actor.stamina,actor.move.x)
func balance(dt:float)->void:
	lateral=lerpf(lateral,clampf(-actor.lean*.35-actor.moment.x*.009,-.31,.31),1-exp(-12*dt))
	var id:=rig.find_bone("Chest")
	var pose:=rig.get_bone_global_pose(id)
	pose.basis=Basis(Vector3.BACK,lateral)*Basis(Vector3.RIGHT,mass_mix*.105)*pose.basis
	rig.set_bone_global_pose(id,pose)
func feet(key:String)->void:
	var to_rig:=rig.global_transform.affine_inverse()
	for i in [-1,1]:
		var s:=str(i)
		var t:=fposmod(phase+(.5 if i<0 else 0.0),1)
		var u:=t/float(DUTY.get(key,1))
		var moving:=key in STRIDE
		if moving and (u<.14 or u>.8):
			locks.erase(s)
			continue
		var idx:=rig.find_bone("Boot"+s)
		var ankle:=rig.global_transform*rig.get_bone_global_pose(idx).origin
		var h:=rig.get_bone_global_rest(idx).origin.y
		var q:=PhysicsRayQueryParameters3D.create(ankle+Vector3.UP*.22,ankle-Vector3.UP*.65,1)
		var hit:=actor.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit:
			locks.erase(s)
			continue
		var goal:Vector3=hit.position+hit.normal*h
		if not locks.has(s) or goal.distance_to(locks[s])>.123 or not moving:locks[s]=goal
		ik.foot(s,to_rig*locks[s],(to_rig.basis*hit.normal).normalized(),smoothstep(.0,.105,elapsed))
func fit_grip(box:Parcel,dt:float)->void:
	var local:=box.to_local(actor.global_position)
	var half:=box.spec.size*.5
	var along_z:=absf(local.z)>=absf(local.x)
	var center:=Vector3(0,-minf(half.y*.60,.22),signf(local.z)*half.z)
	var across:=Vector3.LEFT*signf(local.z)*minf(.205,half.x*.85)
	if not along_z:
		center=Vector3(signf(local.x)*half.x,center.y,0)
		across=Vector3.BACK*signf(local.x)*minf(.19,half.z*.85)
	# Keep a common surface point on each side, independent of camera yaw.
	var shift:=0.0
	for i in [-1,1]:
		var palm:=box.to_global(center+across*i)
		grips[(i+1)>>1]=palm
		var shoulder:=rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Arm"+str(i))).origin
		var d:=actor.global_basis.inverse()*(palm-shoulder)
		var available:=sqrt(maxf(.045,.417*.417-d.y*d.y-d.x*d.x))
		shift=maxf(shift,-d.z-available)
	var wanted:=Vector3(0,0,-clampf(shift,0,.735))*grip
	reach_shift=reach_shift.lerp(wanted,1-exp(-dt*29))
	actor.skin.position+=reach_shift
	# Keep the large snout away from the near face while looking over a parcel.
	var j:=rig.find_bone("Head")
	var head:=rig.get_bone_global_pose(j)
	var lift:=.18 if box.kind<8 else .07
	head.basis=Basis(Vector3.RIGHT,-lift*grip)*head.basis
	head.origin.z-=grip*(.047 if box.kind<8 else .073)
	rig.set_bone_global_pose(j,head)
func hands(_box:Parcel)->void:
	var inv:=rig.global_transform.affine_inverse()
	for i in [-1,1]:ik.hand(str(i),inv*grips[(i+1)>>1],grip)
func mount()->void:
	var mix:=smoothstep(.22,.53,elapsed) if current=="Mount" else 1.0
	var inv:=rig.global_transform.affine_inverse()
	if actor.seat==0:
		var body:=rig.find_bone("Chest")
		var p:=rig.get_bone_global_pose(body)
		var steer:=bike.bars.rotation.y*mix
		p.basis=Basis(Vector3.UP,steer*.83)*Basis(Vector3.BACK,-steer*.17)*p.basis
		rig.set_bone_global_pose(body,p)
	for i in [-1,1]:
		if actor.seat==0:ik.hand(str(i),inv*bike.handle(i),mix)
		elif actor.seat==1:ik.hand(str(i),inv*bike.to_global(Vector3(-.39-i*.20,.68,.05)),mix)
		else:ik.hand(str(i),inv*bike.to_global(Vector3(.62-i*.398,.38,-.19)),mix)
		var shoe:=Vector3(-.39-i*.251,.098,-.29 if actor.seat==0 else .36)
		if actor.seat==2:shoe=Vector3(.62-i*.165,.041,-.35)
		ik.foot(str(i),inv*bike.to_global(shoe),Vector3.UP,mix)
func pack_pose(socket:Vector3,half_depth:=0.0)->Transform3D:
	var id:=rig.find_bone("Chest")
	var delta:=rig.get_bone_global_pose(id)*rig.get_bone_global_rest(id).affine_inverse()
	# The first back socket rests against the new frame. The visual-only
	# adjustment keeps thin and thick parcels from floating or cutting into it.
	if socket.z>.5 and socket.y<1.1 and half_depth>0:socket.z=.316+half_depth
	var frame:=rig.global_transform*delta*rig.global_transform.affine_inverse()
	return frame*actor.skin.global_transform.translated_local(socket)