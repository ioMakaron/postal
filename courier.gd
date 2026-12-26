class_name Courier extends CharacterBody3D
var avatar:Node3D
var skin:=Node3D.new()
var rig:Skeleton3D
var move:=Vector2.ZERO
var yaw:=0.0
var flags:=0
var motion:RefCounted=preload("res://courier_motion.gd").new()
var stamina:=100.0
var fatigue:=0.0
var lean:=0.0
var load_kg:=0.0
var moment:=Vector3.ZERO
var down:=0.0
var force:=Vector3.ZERO
var seat:=-1
var held:=-1
var turn:=0.0
var low_grip:=false
var remote_floor:=true
var reach_error:=Vector3.ZERO
var hold_facing:=Vector3.ZERO
var grip_fraction:=0.0
var pitch_load:=0.0
var footing:=Vector3.UP
var stumble:=0.0
var recovering:=0.0
var overbalance:=0.0
const ASSIST:=16
const CAPACITY:=45.0
var boost:=0.0
var gear:=0
var supplies:=15
var carried_by:=-1
var jump:=false
signal fallen
func build(cat:bool)->void:
	avatar=Node3D.new()
	add_child(avatar)
	avatar.add_child(skin)
	set_species(cat)
	var cap:=CapsuleShape3D.new()
	cap.radius=.34
	cap.height=1.85
	var col:=CollisionShape3D.new()
	col.shape=cap
	col.position.y=.93
	add_child(col)
	collision_layer=2
	collision_mask=1|4|8
	floor_snap_length=.28
	floor_max_angle=.93
func set_species(cat:bool)->void:
	for old in skin.get_children():
		skin.remove_child(old)
		old.queue_free()
	motion=preload("res://courier_motion.gd").new()
	var model:Node3D=(preload("res://courier_cat.glb") if cat else preload("res://courier_fox.glb")).instantiate()
	skin.add_child(model)
	model.rotation.y=PI
	model.name="Cat" if cat else "Fox"
	rig=avatar.find_children("*","Skeleton3D",true,false)[0]
	motion.setup(self,model,rig)
func animate(dt:float)->void:
	if motion.tree:motion.update(dt,load_kg)

func reset_movement()->void:
	velocity=Vector3.ZERO
	force=Vector3.ZERO
	jump=false
	lean=0
	overbalance=0
	stumble=0
	pitch_load=0

func stand_at(at:Vector3)->void:
	seat=-1
	carried_by=-1
	collision_layer=2
	reset_movement()
	transform=Transform3D(Basis(Vector3.UP,yaw),at)

func return_to_map()->void:
	if held>=0:fallen.emit()
	down=0
	recovering=.65
	stand_at(Vector3(0,1,4))
	reset_physics_interpolation()

func step(dt:float,ground:RangeMap)->void:
	down=maxf(0,down-dt)
	recovering=maxf(0,recovering-dt)
	stumble=move_toward(stumble,0,dt*2.2)
	boost=maxf(0,boost-dt)
	if seat>=0 or carried_by>=0:return
	if position.y< -10:
		return_to_map()
		return
	basis=Basis(Vector3.UP,yaw)
	var surface:=ground.surface(position)
	var depth:=maxf(0.0,RangeMap.WATER_LEVEL-position.y) if surface in ["Река","Брод"] else 0.0
	var swim:=surface=="Река" and depth>.30
	var wet:=depth>.09
	var rain:=clampf(ground.rainfall,0,1)
	var traction:=ground.grip(position)*(1.0-rain*(.13 if surface=="Асфальт" else .3))
	if gear==1:traction=minf(1,traction+.2)
	if gear==2:traction*=.93
	var floor_up:=get_floor_normal() if is_on_floor() else Vector3.UP
	footing=footing.lerp(floor_up,1-exp(-10*dt)).normalized()
	var slope:=footing.slide(Vector3.UP)
	var demand:=basis*Vector3(move.x,0,move.y)
	var uphill:=maxf(0,-slope.dot(demand))
	var load_ratio:=load_kg/CAPACITY
	var center:=moment/maxf(1.0,load_kg)
	var high:=maxf(0,center.y-1.0)*minf(1,load_ratio)
	var strain:=load_ratio+high*.48+absf(moment.x)*.023
	var tired:=clampf(fatigue*.007+(25-stamina)*.009,0,.65)
	var sprint:=flags&1 and stamina>1 and not swim and strain<1.35
	var speed:float=2.0 if flags&2 or swim else (7.4 if sprint else 4.3)
	var resistance:float={"Грязь":.72,"Мокрая трава":.93,"Камни":.86,"Грунт":.97}.get(surface,1.0)
	speed*=resistance*(1.0-tired*.35)/(1+load_kg/95+high*.28+uphill*(.45+load_ratio*.36))
	if gear==1:speed*=1.0+.14*(1.0-traction)
	var target:=demand*speed
	if held>=0:
		target+=reach_error.limit_length(.48)*3.6
		target*=1.0-grip_fraction*.20
	var current:=Vector3.RIGHT*ground.flow*minf(depth,1.0)
	var exposure:=1.0-smoothstep(2,9,absf(position.z+20))
	var crosswind:=(ground.wind+Vector3.RIGHT*exposure*4).slide(Vector3.UP)*(.014+.024*high+.009*load_ratio)
	if wet:target=target*lerpf(1,.62,minf(1,depth*1.6))+current
	target+=crosswind
	if down>0:target=Vector3.ZERO
	var flat:=Vector3(velocity.x,0,velocity.z)
	var accel:=(target-flat).limit_length(24*traction*dt/(1+strain*.32+tired*.4))
	var turn_accel:=(-accel/dt*.025+force*.14).dot(basis.x)
	var side:=basis.x.dot(slope+current*.40+crosswind)
	var correction:=float((flags>>3)&1)-float((flags>>2)&1)
	var risk:=strain+fatigue*.006+tired*.4
	# Stable on level ground. Height amplifies lateral disturbances, not gravity.
	var bias:=moment.x/23+side*(.64+risk*.80)+turn_accel*(.38+risk*.78)
	var assist:=bool(flags&ASSIST)
	var damp:=1.65 if assist else .97
	var unstable:=risk*minf(1.0,side*side+flat.length()*.12+absf(turn_accel))
	var restoring:=maxf(.32,damp-unstable*.48)
	if assist:bias*=.50
	pitch_load=clampf((moment.z/110+uphill*.28+load_ratio*.09),-.26,.37)
	lean+=dt*(bias+correction*1.65-lean*restoring)
	lean=clampf(lean,-1.2,1.2)
	if down>0 or recovering>.60:lean=0
	var hard_hit:=is_on_floor() and force.length()>10
	if absf(lean)>=.68 and is_on_floor() and recovering<=0:
		stumble=maxf(stumble,smoothstep(.68,1,absf(lean)))
	if absf(lean)>=1 and is_on_floor() and recovering<=0:
		overbalance+=dt
	else:overbalance=0
	if overbalance>.16 or hard_hit:fall()
	var working:=move.length()>.05 and down<=0
	var effort:float=14 if swim else (10 if sprint and working else -14)
	if working:
		var cost:=load_ratio*5+uphill*8+depth*5+(1-traction)*5+high*3+grip_fraction*1.8
		if sprint or swim:effort+=cost
		elif load_ratio>.1 or wet:effort=cost-3.0
	if boost>0 and effort>0:effort*=.5
	fatigue=clampf(fatigue+maxf(effort,0)*dt*.026,0,60)
	stamina=clampf(stamina-effort*dt,0,100-fatigue)
	if swim and stamina<=0:
		fall()
		position=Vector3(minf(110,position.x+8),1,-12)
		stamina=25
		velocity=Vector3.ZERO
		return
	flat+=accel
	velocity.x=flat.x
	velocity.z=flat.z
	velocity.y=clampf(velocity.y-19*dt,-32,10)
	if swim:velocity.y=clampf((-.91-position.y)*6,-3,4)
	var stepping:=false
	if is_on_floor() and down<=0:
		if jump and stamina>=8:
			velocity.y=6
			stamina-=8
		elif target.length()>.5 and not flat.is_zero_approx():
			stepping=step_up(flat.normalized()*.18,dt)
	jump=false
	velocity+=force.limit_length(14)
	force=Vector3.ZERO
	var vy:=velocity.y
	move_and_slide()
	if is_on_floor() and down<=0 and not target.is_zero_approx():
		push_cargo(target,dt)
	if stepping and not is_on_floor() and vy<=0:apply_floor_snap()
	if is_on_floor() and vy< -9:fall()
	if position.y< -10:return_to_map()

func push_cargo(target:Vector3,dt:float)->void:
	for index in get_slide_collision_count():
		var hit:=get_slide_collision(index)
		# Jolt may report the ground and a box in the same sweep.
		for contact in hit.get_collision_count():
			var box:=hit.get_collider(contact) as Parcel
			var normal:=hit.get_normal(contact)
			if not box or absf(normal.y)>.35:continue
			var direction:=-normal.slide(Vector3.UP).normalized()
			var speed:=target.dot(direction)
			if speed<=0:continue
			# A sustained push has a force budget, independent of cargo mass.
			box.nudge(direction,minf(55.0*dt,box.mass*speed))
			return

func step_up(ahead:Vector3,dt:float)->bool:
	var hit:=KinematicCollision3D.new()
	if not test_move(global_transform,ahead,hit) or not hit.get_collider() is StaticBody3D:return false
	# Walkable slopes are resolved continuously by move_and_slide().
	if hit.get_normal().y>=cos(floor_max_angle):return false
	var wall:=hit.get_normal().y<.4
	var rise:=Vector3.UP*.32
	if test_move(global_transform,rise) or test_move(global_transform.translated(rise),ahead):return false
	if not test_move(global_transform.translated(rise+ahead),-rise,hit):return false
	if hit.get_normal().y<cos(floor_max_angle):return false
	# Progress up the riser gradually, limited by the support ahead.
	var height:=clampf(rise.y+hit.get_travel().y,0,rise.y if wall else 3.4*dt)
	position.y+=height
	return height>0

func fall()->void:
	if down>0:return
	down=1.55
	recovering=2.3
	overbalance=0
	lean=0
	fallen.emit()
func state()->Array:
	return [transform,velocity,stamina,fatigue,lean,down,load_kg,held,seat,gear,supplies,carried_by,moment,boost]
func apply(s:Array,t:float)->void:
	# Do not interpolate a respawn through the void on the guest.
	var returning:bool=position.y< -8 and s[0].origin.y>=0
	transform=transform.interpolate_with(s[0],1.0 if returning else t)
	velocity=s[1]
	stamina=s[2]
	fatigue=s[3]
	lean=s[4]
	down=s[5]
	load_kg=s[6]
	held=s[7]
	seat=s[8]
	gear=s[9]
	supplies=s[10]
	carried_by=s[11]
	moment=s[12]
	boost=s[13]