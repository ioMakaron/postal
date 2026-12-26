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

func step(dt:float,ground:RangeMap)->void:
	down=maxf(0,down-dt)
	boost=maxf(0,boost-dt)
	if seat>=0 or carried_by>=0:return
	rotation.y=yaw
	var grip:=ground.grip(position)
	if gear==1:grip=minf(1,grip+.2)
	var swim:=ground.surface(position)=="Река" and position.y<-.35
	var wet:=position.y<-.15 and absf(position.z+20)<6
	var sprint:=flags&1 and stamina>1 and not swim
	var speed:float=(2.0 if flags&2 or swim else (7.4 if sprint else 4.3))/(1+load_kg/95)
	var target:=basis*Vector3(move.x,0,move.y)*speed
	if wet:target=target*.62+Vector3.RIGHT*ground.flow*(1 if swim else .52)
	if down>0:target=Vector3.ZERO
	var flat:=Vector3(velocity.x,0,velocity.z)
	var accel:=(target-flat).limit_length(24*grip*dt)
	var normal:=get_floor_normal() if is_on_floor() else Vector3.UP
	var lateral:=basis.x.dot(-accel/dt*.025+normal+force*.14)
	var bias:=moment.x/25+(.47 if wet else 0.0)*basis.x.x
	var correction:=float((flags>>3)&1)-float((flags>>2)&1)
	var risk:=load_kg/45+moment.y/130+fatigue*.006
	lean+=dt*(bias+correction*1.65+lateral*(.35+risk)/grip+lean*(risk-.97)*(1+flat.length()*.15))
	lean=clampf(lean,-1.2,1.2)
	if down>0:lean=0
	if absf(lean)>=1 or (is_on_floor() and force.length()>10):
		fall()
	var effort:float=(14 if swim else (10 if sprint and move.length()>0 else -14))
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
	if is_on_floor() and down<=0:
		if jump and stamina>=8:
			velocity.y=6
			stamina-=8
		elif flat.length()>.5 and test_move(global_transform,flat.normalized()*.18) and not test_move(global_transform.translated(Vector3.UP*.32),flat.normalized()*.18):
			position.y+=.31
	jump=false
	velocity+=force.limit_length(14)
	force=Vector3.ZERO
	var vy:=velocity.y
	move_and_slide()
	if is_on_floor() and vy< -9:fall()
	if position.y< -10:position=Vector3(0,1,4)
func fall()->void:
	down=1.55
	lean=0
	fallen.emit()
func state()->Array:
	return [transform,velocity,stamina,fatigue,lean,down,load_kg,held,seat,gear,supplies,carried_by,moment,boost]
func apply(s:Array,t:float)->void:
	transform=transform.interpolate_with(s[0],t)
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