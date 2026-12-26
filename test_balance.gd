extends SceneTree
# Exercise the evaluated rig, not just the imported actions.
var ok:=true
var scene
var d:Depot
const DT:=1.0/60

func _initialize()->void:
	run.call_deferred()
func check(success:bool,label:String)->void:
	if not success:push_error(label)
	ok=ok and success

func trial(c:Courier,mass:float,offset:Vector3,surface:Vector3,weather:float,sprint:bool,boots:int)->Array:
	c.stand_at(surface)
	c.load_kg=mass
	c.moment=mass*offset
	c.stamina=100
	c.fatigue=0
	c.move=Vector2.UP
	c.flags=int(sprint)
	c.gear=boots
	c.footing=Vector3.UP
	scene.field.rainfall=weather
	var speed:=0.0
	for n in 72:
		await physics_frame
		c.step(DT,scene.field)
		speed=maxf(speed,c.velocity.length())
	return [speed,c.stamina,c.lean]

func run()->void:
	scene=load("res://TestGround.tscn").instantiate()
	root.add_child(scene)
	scene.play("duo")
	scene.set_physics_process(false)
	d=scene.depot
	var a:Courier=scene.players[0]
	var b:Courier=scene.players[1]
	for box in d.boxes:box.locate(-2)
	var road:=Vector3(0,.02,35)
	var empty:=await trial(a,0,Vector3.ZERO,road,0,true,0)
	var normal:=await trial(a,29,Depot.OFF[0],road,0,true,0)
	var high:=await trial(a,29,Depot.OFF[2],road,0,true,0)
	var mud:=await trial(a,29,Depot.OFF[2],Vector3(-10,.04,7.5),.75,true,0)
	var boots:=await trial(a,29,Depot.OFF[2],Vector3(-10,.04,7.5),.75,true,1)
	print("mass and route ",empty,normal,high,mud,boots)
	check(empty[0]>normal[0] and normal[0]>high[0] and high[0]>mud[0],"speed vs load height and mud")
	check(high[1]<normal[1] and boots[0]>mud[0] and boots[1]>mud[1],"effort and footwear")
	scene.field.rainfall=0
	var metal:=d.boxes[4]
	metal.locate(0,0)
	var glass:=d.boxes[3]
	glass.locate(0,2)
	check(not d.permitted(d.boxes[1],0,0),"occupied socket")
	check(not d.fits(metal,1,{0:glass}),"no pressure on glass")
	check(not d.fits(metal,2,{0:d.boxes[1]}),"top load limit")
	check(not d.fits(d.boxes[1],6,{5:d.boxes[5]}),"overlap between chest and belt")
	check(d.auto_pack(0) and metal.slot==0,"heavy item low")
	for i in [0,1,2,3,4]:d.boxes[i].locate(-2)
	var layout:Dictionary={}
	# Fill every location with a qualifying item, then try to add a new one
	# in the hands. Failure must preserve both the original slots and grips.
	for box in d.boxes:
		if box.kind<8 and box!=d.boxes[13]:
			box.locate(0,layout.size())
			layout[box]=box.slot
	var spare:=d.boxes[13]
	spare.locate(-1)
	spare.grips[0]=Vector3.ZERO
	a.held=13
	check(not d.auto_pack(0),"impossible plan rejected")
	check(a.held==13 and spare.grips.has(0),"failed pack preserves grip")
	d.release(0)
	spare.locate(-2)
	for box in layout:
		check(box.place==0 and box.slot==layout[box],"no partial moves")
		box.locate(-2)
	for i in 2:
		var c:Courier=scene.players[i]
		c.stand_at(road+Vector3.RIGHT*i)
		c.move=Vector2.ZERO
		c.flags=0
		c.gear=0
		c.yaw=0
		c.down=0
		c.fatigue=0
		c.stamina=100
		var motion=c.motion
		var stride_count:=0
		var high_roll:=0.0
		var max_rot:=0.0
		var contacts:=0
		var max_drift:=0.0
		var previous:Dictionary={}
		var chest:=c.rig.find_bone("Chest")
		var last:Quaternion
		for n in 254:
			await physics_frame
			c.move=Vector2.UP if n>=22 and n<186 else Vector2.ZERO
			c.flags=2 if n<131 else 1
			if n==51:metal.locate(i,0)
			if n==136:metal.locate(-2)
			c.step(DT,scene.field)
			d.update(DT)
			c.animate(DT)
			var pose:=c.rig.get_bone_global_pose(chest)
			check(pose.is_finite(),"finite chest")
			var rot:=pose.basis.orthonormalized().get_rotation_quaternion()
			if n>25:max_rot=maxf(max_rot,last.angle_to(rot))
			last=rot
			high_roll=maxf(high_roll,motion.load_pose.effort)
			if motion.current not in motion.STRIDE:continue
			stride_count+=1
			for sign_id in [-1,1]:
				var t:=fposmod(motion.phase+(.5 if sign_id<0 else 0.0),1)/float(motion.DUTY[motion.current])
				if t<.27 or t>.65:
					previous.erase(sign_id)
					continue
				var id:=c.rig.find_bone("Boot"+str(sign_id))
				var foot:=c.rig.global_transform*c.rig.get_bone_global_pose(id)
				var rest:=c.rig.get_bone_global_rest(id)
				var sole:=foot*(rest.basis.inverse()*Vector3(0,-rest.origin.y,0))
				if previous.has(sign_id):
					max_drift=maxf(max_drift,sole.distance_to(previous[sign_id]))
					contacts+=1
				previous[sign_id]=sole
		print("role ",i," gait ticks ",stride_count," contacts ",contacts," peak drift mm ",max_drift*1000," chest deg/tick ",rad_to_deg(max_rot)," effort ",high_roll)
		check(stride_count>146 and contacts>24 and high_roll>.38 and max_rot<.5 and max_drift<.11,"continuous load overlay")
	scene.field.wind=Vector3.RIGHT*15
	a.stand_at(road)
	a.move=Vector2.ZERO
	a.flags=0
	a.load_kg=29
	a.moment=Vector3(.73,1.32,.3)*29
	var caught:=false
	for n in 180:
		await physics_frame
		a.step(DT,scene.field)
		a.animate(DT)
		if a.stumble>.25 and a.down<=0:caught=true
		if a.down>0:break
	check(caught and a.down>0,"stumble before physical fall")
	scene.field.wind=Vector3.ZERO
	await physics_frame
	for actor in scene.players:
		actor.held=-1
		actor.down=0
	var heavy:=d.boxes[9]
	heavy.locate(-1)
	heavy.position=Vector3(0,1,15)
	a.stand_at(Vector3(0,.02,16.45))
	b.stand_at(Vector3(0,.02,13.55))
	b.yaw=PI
	b.rotation.y=PI
	for who in 2:d.grab(who)
	for n in 160:
		await physics_frame
		for c in scene.players:
			c.move=Vector2.RIGHT if c==a else Vector2.LEFT
			c.flags=0
			c.step(DT,scene.field)
		d.update(DT)
		for c in scene.players:c.animate(DT)
	print("together ",heavy.position," ",a.position,b.position," grips ",heavy.grips.size())
	check(heavy.grips.size()==2 and heavy.position.x>3.0 and heavy.position.y>1,"shared walking")
	print("TEST balance ",ok)
	quit(0 if ok else 1)
