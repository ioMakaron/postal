extends SceneTree

const Focus=preload("res://interaction.gd")
var scene
var d:Depot
var a:Courier
var b:Courier
var fridge:Parcel
var ok:=true
const DT:=1.0/60

func _initialize()->void:
	run.call_deferred()

func check(value:bool,msg:String)->void:
	print(msg," ",value)
	if not value:ok=false

func frames(n:int)->void:
	for j in n:
		await physics_frame
		scene._physics_process(DT)

func contact(c:Courier)->float:
	var error:=0.0
	for side in [-1,1]:
		var rig:=c.rig
		var hand:=rig.global_transform*rig.get_bone_global_pose(rig.find_bone("Hand"+str(side)))
		var palm:=hand.origin+hand.basis.y.normalized()*.134
		var target:Vector3=c.motion.grips[(side+1)>>1]
		error=maxf(error,palm.distance_to(target))
	return error

func run()->void:
	scene=load("res://TestGround.tscn").instantiate()
	root.add_child(scene)
	scene.play("duo")
	scene.set_physics_process(false)
	d=scene.depot
	a=scene.players[0]
	b=scene.players[1]
	fridge=d.boxes[9]
	await frames(60)
	a.position=Vector3(0,.02,-3.45)
	b.position=Vector3(0,.02,-6.55)
	scene.yaw=0
	b.yaw=PI
	b.rotation.y=PI
	scene.use_key(0,KEY_E,true)
	scene.use_key(1,KEY_E,true)
	await frames(96)
	print("pair ",a.position,b.position,fridge.position," kg ",a.load_kg," ",b.load_kg," gaps ",contact(a)," ",contact(b))
	check(fridge.grips.size()==2 and fridge.position.y>1.04 and absf(a.load_kg-34)<1 and absf(b.load_kg-34)<1,"shared lift")
	check(contact(a)<.05 and contact(b)<.05,"both palms")
	var height:=fridge.position.y
	scene.use_key(0,KEY_F,true)
	check(a.low_grip and not b.low_grip,"F changes only my grip")
	await frames(10)
	check(a.grip_fraction>0 and a.grip_fraction<1,"continuous regrip")
	await frames(70)
	print("low ",fridge.position," hand ",contact(a)," kg ",a.load_kg," ",b.load_kg)
	check(fridge.position.y<height-.04 and a.held==9 and b.held==9,"lower contact")
	var saved:Array=scene.network_state()
	var old:=fridge.anchor(1)
	scene.use_key(1,KEY_E,true)
	await frames(2)
	check(a.held==9 and b.held<0 and a.load_kg>67.9 and b.load_kg<.1,"full weight after partner release")
	await frames(82)
	print("solo ",fridge.position," ",a.position," ",a.down)
	check(fridge.position.y<1.02 and a.held==9,"solo edge settles")
	scene.apply_network_state(saved)
	check(fridge.grips.size()==2 and fridge.anchor(1)==old and a.low_grip and a.grip_fraction>.95,"remote grips")
	a.fall()
	check(a.held<0 and fridge.grips.size()==1 and b.held==9,"fall detaches only fallen courier")
	await frames(112)
	check(a.down<=0 and a.is_on_floor() and a.motion.current!="Tumble","recover on feet")
	d.release(1)
	for box in d.boxes:box.locate(-2)
	a.position=Vector3(0,.02,12)
	a.velocity=Vector3.ZERO
	b.position=Vector3(8,.02,13)
	d.boxes[4].locate(0,4)
	await frames(80)
	print("lean ",a.lean," layer ",a.motion.load_pose.roll," pose ",a.motion.current)
	check(a.lean>.5 and a.down==0,"off-axis 29kg")
	var scene_lean:=a.lean
	scene.balance_buttons=4
	await frames(15)
	check(a.lean<scene_lean-.22,"mouse correction")
	scene.balance_buttons=0
	scene.balance_assist=true
	await frames(160)
	check(a.down<=0 and absf(a.lean)<.4,"assist")
	scene.balance_assist=false
	await frames(290)
	check(a.down<=0 and a.held<0 and d.boxes[4].place==0,"no random flat fall")
	d.boxes[4].locate(-2)
	a.position=Vector3(0,.06,16)
	a.velocity=Vector3.ZERO
	var box:=d.boxes[1]
	box.locate(-1)
	box.position=Vector3(0,.24,15.2)
	await frames(36)
	scene.use_key(0,KEY_E,true)
	await frames(70)
	print("pickup ",a.position," ",box.position," ",contact(a))
	check(a.held==1 and contact(a)<.055,"pickup after fall")
	scene.use_key(0,KEY_F,true)
	await frames(15)
	check(a.load_kg==8 and box.place==0,"pack")
	a.fall()
	await frames(105)
	check(a.down<=0 and a.is_on_floor() and box.place==-1,"fallen load available")
	print("TEST load ",ok)
	quit(0 if ok else 1)
