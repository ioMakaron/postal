extends SceneTree

func _initialize()->void:
	run.call_deferred()

func height_at(field:RangeMap,x:float,z:float)->float:
	var query:=PhysicsRayQueryParameters3D.create(Vector3(x,12,z),Vector3(x,-6,z),1)
	var hit:=field.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():return -99.0
	return hit.position.y

func run()->void:
	var field:=RangeMap.new()
	root.add_child(field)
	for frame in 3:await physics_frame
	var road:=height_at(field,0,4)
	var bridge:=height_at(field,10,-20)
	var ford:=height_at(field,0,-20)
	var hill:=height_at(field,51,-42)
	var expected_hill:float=field.landscape.hill_height(51,-42)
	var training:=height_at(field,25,-3)
	var expected_training:float=field.landscape.slope_height(25,-3)
	print("terrain: road=",road," bridge=",bridge," ford=",ford," hill=",hill," expected=",expected_hill," training=",training," expected=",expected_training)
	var ok:=absf(road-.011)<.015 and absf(bridge-.02)<.015 and absf(ford+.7)<.015
	ok=ok and hill>0 and absf(hill-expected_hill)<.24
	ok=ok and training>1.0 and absf(training-expected_training)<.10
	ok=ok and field.surface(Vector3(0,0,-20))=="Брод" and field.surface(Vector3(10,0,-20))=="Грунт"
	# The real character must cross the newly modelled stairs and open doorway.
	var courier:=Courier.new()
	root.add_child(courier)
	courier.build(false)
	courier.position=Vector3(-9.2,.06,-4.8)
	courier.move=Vector2(-1,0)
	for frame in 200:
		await physics_frame
		courier.step(1.0/60.0,field)
		if field.is_inside_post(courier.position) and courier.position.x<-13.4:break
	print("post entry: ",courier.position," floor=",courier.is_on_floor())
	ok=ok and field.is_inside_post(courier.position) and courier.position.x<-13.4 and field.can_order(courier.position)
	courier.free()
	print("TEST environment ",ok)
	quit(0 if ok else 1)
