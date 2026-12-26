extends SceneTree

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var field:=RangeMap.new()
	root.add_child(field)
	var runner:=Courier.new()
	root.add_child(runner)
	runner.build(false)
	var ok:=true
	for x in [19,25,31,17]:
		for slow in [false,true]:
			runner.position=Vector3(x,.06,7.2)
			runner.velocity=Vector3.ZERO
			runner.flags=2 if slow else 0
			runner.move=Vector2.ZERO
			for i in 10:
				await physics_frame
				runner.step(1.0/60,field)
				runner.animate(1.0/60)
			var stairs:bool=x==17
			var finish:float=.8 if stairs else -6.5
			var airborne:=0
			var air_pose:=false
			var rise:=0.0
			var bounce:=0.0
			var body:=runner.rig.find_bone("Body")
			var prev:=(runner.rig.global_transform*runner.rig.get_bone_global_pose(body)).origin.y
			runner.move=Vector2.UP
			for n in 660:
				await physics_frame
				var y:=runner.position.y
				runner.step(1.0/60,field)
				runner.animate(1.0/60)
				var h:=(runner.rig.global_transform*runner.rig.get_bone_global_pose(body)).origin.y
				bounce=maxf(bounce,absf(h-prev))
				prev=h
				if not runner.is_on_floor():airborne+=1
				if runner.motion.current=="Air":air_pose=true
				rise=maxf(rise,runner.position.y-y)
				if runner.position.z<finish:break
			print("lane ",x," slow ",slow," air ",airborne," rise ",rise," body ",bounce," end ",runner.position)
			# A stair edge can momentarily break floor contact without a jump.
			var grounded:=airborne==0 if not stairs else airborne<=9
			ok=ok and grounded and not air_pose and rise<.10 and bounce<.13 and runner.position.z<finish
	runner.jump=true
	await physics_frame
	runner.step(1.0/60,field)
	runner.animate(1.0/60)
	ok=ok and runner.velocity.y>5 and runner.motion.current=="Air"
	print("TEST slope ",ok)
	quit(0 if ok else 1)
