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
var old_helper:=-1
var lift_offset:=Vector3.ZERO
const LIFT_DURATION:=.28
var lift_time:=0.0
var event:=""
var remaining:=0.0
var grip:=0.0
var reach_shift:=Vector3.ZERO
var grips:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var anticipation:=0.0
var angle:=0.0
var load_pose=preload("res://load_pose.gd").new()
var action_node:=AnimationNodeAnimation.new()
var upper_weight:=0.0
var support_mix:=[0.0,0.0]
var support_points:=[Vector3.ZERO,Vector3.ZERO]
var last_box:Parcel
var palm_offsets:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var grip_ready:=false
var last_clock:=""
var fade:=0.0
var last_time:=0.0
var initialized:=false
var visual_start:=Transform3D.IDENTITY
var last_visual:=Transform3D.IDENTITY
var seat_mix:=0.0
var latest_speed:=0.0
var role:=0
const LOOP:=["Idle","Burden","Hold","Ride","Passenger","Sidecar","Rescue"]
var clips:Dictionary={}
const STRIDE:={"Walk":1.06666667,"Haul":.92,"Run":1.62,"Sprint":2.16,"Carry":1.18,"Together":.88}
const DUTY:={"Walk":.51,"Haul":.545,"Run":.314,"Sprint":.24,"Carry":.415,"Together":.555}
func setup(c:Courier,model:Node3D,skeleton:Skeleton3D)->void:
	actor=c
	rig=skeleton
	load_pose.setup(rig)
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
	# Only the shoulders, head and arms take the pickup/place/throw clip.
	# The stride clock and leg tracks keep running through the interaction.
	var upper:=AnimationNodeBlend2.new()
	upper.filter_enabled=true
	var path:=str(tree.get_node(tree.root_node).get_path_to(rig))
	for name in ["Chest","Head","Arm1","Arm-1","Forearm1","Forearm-1","Hand1","Hand-1"]:
		upper.set_filter_path(NodePath(path+":"+name),true)
	action_node.animation="Take"
	graph.add_node("Gesture",action_node,Vector2(570,-230))
	graph.add_node("GestureTime",AnimationNodeTimeSeek.new(),Vector2(800,-230))
	graph.add_node("Upper",upper,Vector2(1020,50))
	graph.connect_node("GestureTime",0,"Gesture")
	graph.connect_node("Upper",0,"Pose")
	graph.connect_node("Upper",1,"GestureTime")
	graph.connect_node("output",0,"Upper")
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
	if action in ["Take","Place","Toss"]:action_node.animation=action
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
	var blending:=remaining>0 and event in ["Take","Place","Toss"] and key not in ["Air","Tumble","Rescue"]
	var portion:=0.0
	if blending:
		var t:=float(clips[event])-remaining
		tree.set("parameters/GestureTime/seek_request",t)
		portion=smoothstep(0,.12,t)*smoothstep(0,.17,remaining)
	upper_weight=move_toward(upper_weight,portion,dt*12)
	tree.set("parameters/Upper/blend_amount",upper_weight)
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
		air=false
		signal_pose("Exit" if actor.seat<0 else "Mount")
		visual_start=last_visual
		seat_mix=1
		old_seat=actor.seat
	if old_held!=actor.held:
		if actor.held>=0:signal_pose("Take")
		elif event!="Toss" or remaining<=0:signal_pose("Place")
		old_held=actor.held
	if actor.carried_by>=0:
		air=false
		remaining=0
		return "Rescue"
	if actor.down>0:
		remaining=0
		air=false
		return "Tumble"
	if remaining>0 and event in ["Mount","Exit"]:return event
	if actor.seat>=0:return ["Ride","Passenger","Sidecar"][actor.seat]
	var grounded:=actor.is_on_floor() if actor.multiplayer.is_server() else actor.remote_floor
	if not grounded and (absf(actor.velocity.y)>.9 or air):
		air=true
		return "Air"
	if air:
		air=false
		signal_pose("Land")
	if remaining>0 and event=="Land":return event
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
	if actor.held>=0 and not actor.hold_facing.is_zero_approx():
		var forward:=actor.basis.inverse()*actor.hold_facing
		target_angle=atan2(-forward.x,-forward.z)
	angle=lerp_angle(angle,target_angle,1-exp(-16*dt))
	var pose_node:=actor.skin
	pose_node.transform=Transform3D(Basis(Vector3.UP,angle),Vector3.ZERO)
	# Blend the pickup relative to the helper so walking never pulls the
	# passenger back towards a fixed point in the world.
	if old_helper!=actor.carried_by:
		old_helper=actor.carried_by
		lift_time=0
		if old_helper>=0:
			lift_offset=actor.to_local(last_visual.origin).limit_length(3.5)
			seat_mix=0
	if lift_time<LIFT_DURATION and old_helper>=0:
		lift_time+=dt
		pose_node.position=lift_offset*(1.0-smoothstep(0,LIFT_DURATION,lift_time))
	if seat_mix>0:
		seat_mix=maxf(0,seat_mix-dt/.43)
		pose_node.global_transform=actor.global_transform.interpolate_with(visual_start,smoothstep(0,1,seat_mix))
	last_visual=pose_node.global_transform
	var desired:=1.0 if actor.held>=0 and actor.seat<0 and actor.down<=0 else 0.0
	if event=="Take" and remaining>0:desired*=smoothstep(.01,.19,float(clips[event])-remaining)
	grip=move_toward(grip,desired,dt*8)
	play(key,dt)
	var grounded:=key in STRIDE or key in ["Idle","Burden","Hold","Land"]
	load_pose.apply(actor,dt,phase,key in STRIDE,grip,kg,grounded)
	if actor.held>=0 and depot and grip>0:
		fit_grip(depot.boxes[actor.held],dt)
	else:
		reach_shift=reach_shift.lerp(Vector3.ZERO,1-exp(-dt*18))
		pose_node.position+=reach_shift
	if grounded:feet(key)
	else:locks.clear()
	if grip>0 and grip_ready and actor.seat<0:
		var inv:=rig.global_transform.affine_inverse()
		for i in [-1,1]:ik.hand(str(i),inv*grips[(i+1)>>1],grip)
	elif actor.held<0:
		last_box=null
		grip_ready=false
	if grounded and depot:support_straps(dt)
	else:support_mix.fill(0.0)
	if key=="Tumble":brace_ground()
	if actor.seat>=0 and bike:mount()
	expression.update(dt,key,elapsed,kg,actor.stamina,actor.move.x,load_pose.effort,actor.lean)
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
		var q:=PhysicsRayQueryParameters3D.create(ankle+Vector3.UP*.24,ankle-Vector3.UP*.65,1|4|8)
		var hit:=actor.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit:
			locks.erase(s)
			continue
		var goal:Vector3=hit.position+hit.normal*h
		if not locks.has(s) or goal.distance_to(locks[s])>.123 or not moving:locks[s]=goal
		# Soften heel strike and toe-off across gait transitions. A corrective
		# step reaches under the tipping side, with the other sole still planted.
		var contact:=smoothstep(.14,.24,u)*(1-smoothstep(.67,.80,u)) if moving else 1.0
		var catch:=actor.stumble if i*actor.lean>0 else 0.0
		var correction:=actor.basis.x*float(i)*catch*.11+Vector3.UP*sin(catch*PI)*.045
		var plant:Vector3=locks[s]+correction
		ik.foot(s,to_rig*plant,(to_rig.basis*hit.normal).normalized(),contact*smoothstep(.0,.105,elapsed))
func fit_grip(box:Parcel,dt:float)->void:
	var half:=box.spec.size*.5
	if last_box!=box:
		last_box=box
		var face:=box.anchor(role)
		if box.kind<8:
			var local:=box.to_local(actor.global_position)
			face=Vector3(0,-minf(half.y*.5,.15),signf(local.z+.001)*half.z)
			if absf(local.x)>absf(local.z):face=Vector3(signf(local.x)*half.x,face.y,0)
		var across:=Vector3.LEFT*signf(face.z)*minf(.205,half.x*.85)
		if absf(face.x)>absf(face.z):
			across=Vector3.BACK*signf(face.x)*minf(.19,half.z*.85)
		for i in [-1,1]:palm_offsets[(i+1)>>1]=face+across*i
		grip_ready=true
	# Keep a common surface point on each side, independent of camera yaw.
	var shift:=0.0
	for i in [-1,1]:
		var contact:=palm_offsets[(i+1)>>1]
		if box.kind>=8:contact.y=box.anchor(role).y
		var palm:=box.to_global(contact)
		grips[(i+1)>>1]=palm
		var shoulder:=rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Arm"+str(i))).origin
		var d:=actor.skin.global_basis.inverse()*(palm-shoulder)
		var available:=sqrt(maxf(.005,.411*.411-d.y*d.y-d.x*d.x))
		shift=maxf(shift,-d.z-available)
	# The feet stay under the capsule. Bend for a low hold instead of
	# sliding the entire skeleton into the cargo.
	var wanted:=actor.skin.basis*Vector3(0,0,-clampf(shift,0,.20))*grip
	reach_shift=reach_shift.lerp(wanted,1-exp(-dt*24))
	actor.skin.position+=reach_shift
	# Keep the large snout away from the near face while looking over a parcel.
	var j:=rig.find_bone("Head")
	var head:=rig.get_bone_global_pose(j)
	var lift:=.18 if box.kind<8 else .07
	head.basis=Basis(Vector3.RIGHT,-lift*grip)*head.basis
	head.origin.z-=grip*(.047 if box.kind<8 else .073)
	rig.set_bone_global_pose(j,head)
func support_straps(dt:float)->void:
	# A free hand bears against the inside edge of a large side parcel.
	# The other arm is still driven by the gait and counterbalance pass.
	var carrying:=[false,false]
	if actor.held<0:
		for b in depot.boxes:
			if b.place!=role or b.slot not in [3,4,9,10]:continue
			var side:=1 if b.slot in [4,10] else -1
			var index:=(side+1)>>1
			var size:=b.spec.size
			var frame:=pack_pose(Depot.OFF[b.slot],size.z*.5)
			support_points[index]=actor.to_local(frame*Vector3(-side*size.x*.44,-size.y*.5,.025))
			carrying[index]=true
	for j in 2:
		support_mix[j]=move_toward(support_mix[j],float(carrying[j]),dt*5)
		if support_mix[j]<.001:continue
		var palm:Vector3=actor.to_global(support_points[j])
		ik.hand("1" if j==0 else "-1",rig.to_local(palm),support_mix[j]*(1-grip))

func brace_ground()->void:
	# Use actual ground contact during the catch and push-off. Seat and rescue
	# poses own the hands when those states take over.
	var t:=clampf(1-actor.down/1.55,0,1)
	var w:=smoothstep(.12,.31,t)*(1-smoothstep(.69,.87,t))
	if w<=0 or actor.carried_by>=0 or actor.seat>=0:return
	for side in [-1,1]:
		var hand_id:=rig.find_bone("Hand"+str(side))
		var wrist:=rig.global_transform*rig.get_bone_global_pose(hand_id).origin
		var ray:=PhysicsRayQueryParameters3D.create(wrist+Vector3.UP*.38,wrist-Vector3.UP*.66,1|4)
		var hit:=actor.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit:
			var palm:Vector3=hit.position+hit.normal*.028
			ik.hand(str(side),rig.to_local(palm),w)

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