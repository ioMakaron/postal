extends SceneTree

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var scene=load("res://TestGround.tscn").instantiate()
	root.add_child(scene)
	scene.play("solo")
	var courier:Courier=scene.players[0]
	courier.position=Vector3(-1.5,0,2.0)
	scene.depot.accept(0,0)
	var parcel:Parcel=scene.depot.boxes[10]
	parcel.position=Vector3(-1.5,.9,1.3)
	scene.depot.grab(0)
	var ok:=courier.held==10
	scene.depot.pack(0,10,0)
	ok=ok and parcel.place==0 and parcel.slot==0 and parcel.harness_root.visible
	var pose:Transform3D=courier.motion.pack_pose(Depot.OFF[0],parcel.spec.size.z*.5)
	var contact:Vector3=pose*Vector3(0,0,-parcel.spec.size.z*.5)
	var center:Vector3=pose.origin
	ok=ok and is_equal_approx(contact.distance_to(center),parcel.spec.size.z*.5)
	parcel.locate(0,5)
	ok=ok and not parcel.harness_root.visible
	parcel.locate(-1)
	ok=ok and not parcel.harness_root.visible
	print("TEST equipment ",ok)
	quit(0 if ok else 1)
