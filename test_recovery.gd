extends SceneTree

var scene
var ok:=true

func _initialize()->void:
	run.call_deferred()

func check(value:bool,label:String)->void:
	print(label," ",value)
	ok=ok and value

func advance(count:int)->void:
	for n in count:
		await physics_frame
		scene._physics_process(1.0/60)

func run()->void:
	scene=load("res://TestGround.tscn").instantiate()
	root.add_child(scene)
	scene.play("duo")
	scene.set_physics_process(false)
	var c:Courier=scene.players[1]
	var bike:Sidecar=scene.bike
	bike.freeze=true
	await advance(12)
	c.fall()
	c.velocity=Vector3(0,-18,0)
	scene.use_key(0,KEY_E,true)
	var previous:=c.skin.global_position
	var max_step:=0.0
	for n in 105:
		await physics_frame
		scene._physics_process(1.0/60)
		max_step=maxf(max_step,previous.distance_to(c.skin.global_position))
		previous=c.skin.global_position
	print("max pickup step ",max_step)
	check(max_step<.25,"smooth pickup")
	check(c.carried_by==0 and c.motion.current=="Rescue" and c.velocity.is_zero_approx(),"stable carry")
	scene.use_key(1,KEY_E,true)
	await advance(1)
	print("release ",c.position," ",c.velocity," down ",c.down)
	check(c.velocity.y>=-1 and c.down==0 and c.carried_by==-1,"release")
	await advance(65)
	check(c.is_on_floor() and c.down==0,"on feet after release")
	scene.players[0].yaw=0
	scene.yaw=0
	scene.use_key(0,KEY_E,true)
	await advance(32)
	scene.action(0,KEY_T)
	await physics_frame
	scene._physics_process(1.0/60)
	check(c.carried_by<0 and c.velocity.y>3,"intentional throw")
	await advance(80)
	check(c.down==0 and c.is_on_floor(),"on feet after throw")
	bike.rotation.z=.65
	bike.position=Vector3(8,.85,4)
	c.position=bike.position+Vector3.LEFT*2
	c.velocity=Vector3.ZERO
	scene.use_key(1,KEY_E,true)
	await advance(65)
	check(c.seat==0,"mounted")
	scene.use_key(1,KEY_E,true)
	await advance(1)
	print("exit ",c.position," up ",c.basis.y)
	check(c.seat==-1 and c.basis.y.is_equal_approx(Vector3.UP) and c.position.y>=-.02,"upright exit")
	await advance(90)
	check(c.is_on_floor() and c.down==0 and c.basis.y.is_equal_approx(Vector3.UP),"standing after exit")
	c.flags=2
	bike.rotation.z=-.75
	scene.use_choice(1,scene.Focus.new(scene,1,false,true),scene.Focus.RIDE)
	await advance(45)
	check(c.seat==2,"sidecar seat")
	scene.use_key(1,KEY_E,true)
	await advance(60)
	check(c.seat<0 and c.is_on_floor() and c.basis.y.is_equal_approx(Vector3.UP),"sidecar exit")
	c.fall()
	c.rotation.z=PI/2
	c.position=Vector3(130,-8,4)
	c.velocity=Vector3(7,-32,0)
	for n in 10:
		await physics_frame
		scene._physics_process(1.0/60)
		if c.position.y>=0:break
	print("return ",c.position," ",c.velocity," down ",c.down," up ",c.basis.y)
	check(c.position.distance_to(Vector3(0,1,4))<.1 and c.velocity.is_zero_approx() and c.down==0,"return")
	await advance(130)
	check(c.is_on_floor() and c.basis.y.is_equal_approx(Vector3.UP) and c.motion.current=="Idle","standing after return")
	c.flags=0
	c.move=Vector2(1,0)
	var start:=c.position
	for n in 30:
		await physics_frame
		c.step(1.0/60,scene.field)
	check(c.position.distance_to(start)>1 and c.is_on_floor(),"walk after return")
	print("TEST recovery ",ok)
	quit(0 if ok else 1)
