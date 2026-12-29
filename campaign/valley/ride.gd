extends Node3D
## Valley driving mode uses the same rider, suspension and handling as delivery.
class ValleyRoad extends RangeMap:
	func surface(_p:Vector3)->String:
		# The test ground's fixed mud and river coordinates don't apply here.
		return "Грунт"

var bike := Sidecar.new()
var rider := Courier.new()
var depot := Depot.new()

func setup(start:Vector3)->void:
	add_child(depot)
	depot.field = ValleyRoad.new()
	# Keep the surface provider out of the scene tree so RangeMap._ready never
	# builds the test ground. Own its two detached nodes for cleanup.
	depot.field.add_child(depot.field.landscape)
	depot.field.add_child(depot.field.sun)
	add_child(rider)
	rider.build(false)
	depot.people.append(rider)
	add_child(bike)
	bike.setup(depot)
	rider.motion.depot = depot
	rider.motion.bike = bike
	rider.motion.role = 0
	reset_at(start)

func reset_at(at:Vector3)->void:
	bike.transform = Transform3D(Basis(Vector3.UP,-PI/2),at + Vector3.UP*.70)
	bike.linear_velocity = Vector3.ZERO
	bike.angular_velocity = Vector3.ZERO
	bike.last = Vector3.ZERO
	bike.sleeping = false
	bike.bars.rotation.y = 0
	bike.fuel = bike.cfg.tank
	rider.transform = bike.transform.translated_local(Sidecar.SEATS[0])
	rider.reset_movement()
	bike.board(rider,0)
	# Starting in the seat skips interpolation from the previous location.
	rider.motion.old_seat = 0
	rider.motion.seat_mix = 0
	rider.yaw = heading()
	rider.animate(1.0/60)
	reset_physics_interpolation()

func advance(dt:float)->void:
	var steer := int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))
	var drive := int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))
	var braking := Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_SPACE)
	rider.move = Vector2(steer,0 if braking else drive)
	rider.flags = 2 if braking else 0
	bike.step(dt)
	rider.yaw = heading()
	rider.animate(dt)

func get_position_world()->Vector3:
	return bike.global_position

func heading()->float:
	return atan2(bike.global_basis.z.x,bike.global_basis.z.z)

func _exit_tree()->void:
	if is_instance_valid(depot.field):
		depot.field.free()
