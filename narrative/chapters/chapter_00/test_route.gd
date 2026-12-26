extends SceneTree

const Region = preload("res://world/regions/prologue/region.gd")
var region: RangeMap
var courier: Courier
var elapsed := 0

func _initialize() -> void:
	run.call_deferred()

func ray_height(p: Vector2) -> float:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, 40, p.y), Vector3(p.x, -8, p.y), 1)
	var collision := region.get_world_3d().direct_space_state.intersect_ray(ray)
	return -99.0 if collision.is_empty() else collision.position.y

func walk_to(p: Vector2, max_frames: int) -> bool:
	for frame in max_frames:
		var offset := Vector2(p.x - courier.position.x, p.y - courier.position.z)
		if offset.length() < 0.8: return true
		courier.yaw = atan2(-offset.x, -offset.y)
		courier.move = Vector2(0, -1)
		courier.flags = Courier.ASSIST
		await physics_frame
		courier.step(1.0 / 60.0, region)
		elapsed += 1
		if courier.position.y < -4.0: break
	print("Unable to reach ", p, " from ", courier.position)
	return false

func run() -> void:
	region = Region.new()
	root.add_child(region)
	for frame in 5: await physics_frame
	var ford := ray_height(Region.CROSSING)
	var deep := ray_height(Vector2(15, -20))
	var ok := absf(ford + 0.54) < 0.08 and deep < -2.0
	print("Ford ", ford, " / deep ", deep)
	courier = Courier.new()
	root.add_child(courier)
	courier.build(false)
	courier.stand_at(region.location(Region.START, 0.08))
	# Drive the actual CharacterBody3D along the winding road, including the ford.
	for z in range(310, -299, -10):
		var p := Vector2(region.road_x(z), z)
		if not await walk_to(p, 280):
			ok = false
			break
		if z % 100 == 0: print("Route ", z, " ", courier.position)
	if ok:
		ok = await walk_to(Vector2(0, -298), 150)
		ok = (await walk_to(Vector2(-9.0, -298), 260)) and ok
		# The player may jump over the small threshold on the original building.
		courier.jump = true
		ok = (await walk_to(Vector2(-12.2, -298), 180)) and ok
	print("POST arrival: ", courier.position, " / simulated seconds ", elapsed / 60.0)
	print("TEST chapter route ", ok)
	quit(0 if ok else 1)
