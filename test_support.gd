extends SceneTree

var scene
var courier:Courier
var ok:=true

func _initialize()->void:
	run.call_deferred()

func run()->void:
	scene=load("res://TestGround.tscn").instantiate()
	root.add_child(scene)
	scene.play("solo")
	scene.set_physics_process(false)
	courier=scene.players[0]
	for box in scene.depot.boxes:box.locate(-2)
	for kind in [0,2,9]:
		var box:Parcel=scene.depot.boxes[kind]
		var spawn:=Vector3(0,box.spec.size.y*.5+.04,15)
		box.position=spawn
		box.locate(-1)
		courier.position=Vector3(0,.06,19)
		await step(60)
		var start:=box.position
		courier.position=start+Vector3.UP*(box.spec.size.y*.5+.65)
		courier.velocity=Vector3.ZERO
		await step(120)
		print("standing ",box.mass," kg, drift ",box.position.distance_to(start)," feet ",courier.position)
		ok=ok and courier.is_on_floor() and absf(courier.position.y-start.y-box.spec.size.y*.5)<.04 and box.position.distance_to(start)<.05
		courier.jump=true
		await step(1)
		ok=ok and courier.velocity.y>5
		await step(60)
		ok=ok and courier.is_on_floor() and box.position.distance_to(start)<.05 and courier.position.y>box.spec.size.y*.9
		courier.position=Vector3(0,.06,18)
		courier.velocity=Vector3.ZERO
		box.transform=Transform3D(Basis.IDENTITY,spawn)
		box.linear_velocity=Vector3.ZERO
		box.angular_velocity=Vector3.ZERO
		await step(30)
		var peak:=0.0
		start=box.position
		courier.move=Vector2.UP
		for n in 90:
			await step(1)
			peak=maxf(peak,box.linear_velocity.length())
		print("walking ",kind," drift ",box.position.distance_to(start)," speed ",peak," player ",courier.position)
		if kind==9:ok=ok and peak<.1 and box.position.distance_to(start)<.05 and courier.position.z>15.7
		if kind==0:ok=ok and box.position.distance_to(start)>.15
		courier.move=Vector2.ZERO
		courier.position=box.position+Vector3.BACK*1.25
		courier.position.y=.02
		courier.velocity=Vector3.ZERO
		await step(12)
		start=box.position
		for n in 15:
			scene.use_key(0,KEY_F,true)
			await step(1)
		await step(30)
		var shift:=box.position.distance_to(start)
		print("repeated F ",kind," drift ",shift)
		if kind==9:ok=ok and shift<.12 and box.basis.y.y>.99
		if kind==0:ok=ok and shift>.3
		if kind==9:
			courier.position=Vector3(0,.02,18)
			box.transform=Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(0,.47,15))
			box.linear_velocity=Vector3.ZERO
			box.angular_velocity=Vector3.ZERO
			box.sleeping=false
			await step(60)
			start=box.position
			courier.position=start+Vector3(0,.85,.6)
			courier.velocity=Vector3.ZERO
			await step(40)
			courier.move=Vector2.UP
			await step(19)
			courier.move=Vector2.ZERO
			await step(45)
			print("walk across fridge ",courier.position," drift ",box.position.distance_to(start))
			ok=ok and courier.is_on_floor() and courier.position.y>.82 and courier.position.z<14.9 and box.position.distance_to(start)<.05
		box.locate(-2)
	var bike:Sidecar=scene.bike
	for n in 100:
		await step(1)
		bike.step(1.0/60)
	var origin:=bike.position
	courier.position=bike.to_global(Vector3(-.39,.8,0))
	courier.velocity=Vector3.ZERO
	for n in 100:
		await step(1)
		bike.step(1.0/60)
	print("bike ",bike.position.distance_to(origin)," feet ",courier.position," bike ",bike.position)
	ok=ok and courier.is_on_floor() and courier.position.y>bike.position.y+.3 and bike.position.distance_to(origin)<.2
	print("TEST support ",ok)
	quit(0 if ok else 1)

func step(count:int)->void:
	for n in count:
		await physics_frame
		courier.step(1.0/60,scene.field)
		scene.depot.update(1.0/60)
