extends RefCounted
## Called once per physics tick, after session.gd computes camera goals.
## The existing spring arm is retained as the last unshifted guard.
var scene
var probe := SphereShape3D.new()
var query := PhysicsShapeQueryParameters3D.new()
var space: PhysicsDirectSpaceState3D
var travel := 0.0
var shoulder_limit := 1.0
var rider_lift := 0.0
var extra_distance := 0.0
const MARGIN := .035

func setup(world) -> void:
	scene = world
	query.shape = probe
	query.collision_mask = scene.arm.collision_mask
	scene.arm.shape = probe
	scene.arm.margin = MARGIN
	travel = scene.arm.spring_length

func _limit(origin: Vector3, delta: Vector3) -> float:
	if delta.length_squared() < .000001:
		return 1.0
	query.transform = Transform3D(Basis.IDENTITY, origin)
	query.motion = delta
	var fractions := space.cast_motion(query)
	if fractions.is_empty() or fractions[0] >= 1.0:
		return 1.0
	return maxf(0.0, fractions[0] - MARGIN/delta.length())

func advance(dt: float) -> void:
	var arm: SpringArm3D = scene.arm
	var cam: Camera3D = scene.cam
	var pivot: Node3D = scene.pivot
	var actor: Courier = scene.players[scene.local]
	space = arm.get_world_3d().direct_space_state
	query.collision_mask = arm.collision_mask
	# Enclose all four corners of the near rectangle, including wide monitors.
	var viewport := cam.get_viewport().get_visible_rect().size
	var aspect := viewport.x / maxf(1.0, viewport.y)
	var ratio := aspect if cam.keep_aspect == Camera3D.KEEP_HEIGHT else 1.0/aspect
	var half_angle := tan(deg_to_rad(cam.fov)*.5)
	probe.radius = maxf(.13, cam.near*sqrt(1+half_angle*half_angle*(1+ratio*ratio)) + .04)
	var riding: bool = actor.seat >= 0 and not scene.photo_mode
	var speed: float = scene.bike.linear_velocity.length() if riding else 0.0
	var mix_factor := 1.0 - exp(-5.0*dt)
	rider_lift = lerpf(rider_lift, .27 if riding else 0.0, mix_factor)
	extra_distance = lerpf(extra_distance, minf(1.4, speed*.085) if riding else 0.0, mix_factor)
	# A delayed follow pivot can be on the other side of a wall after a respawn.
	var anchor := actor.global_position + Vector3.UP*.95
	var desired := pivot.global_position - anchor
	desired = desired.limit_length(1.8)
	pivot.global_position = anchor + desired*_limit(anchor, desired)
	var lift := Vector3.UP*rider_lift
	arm.global_position = pivot.global_position + lift*_limit(pivot.global_position, lift)
	var origin := arm.global_position
	var direction := arm.global_basis.z.normalized()
	# Session restores length by 8*dt each frame. Compensate for that decay only.
	var requested := arm.spring_length + extra_distance*clampf(dt*8.0,0,1)
	var distance := requested*_limit(origin, direction*requested)
	var right := arm.global_basis.x.normalized()
	var offset := right*cam.h_offset
	var lateral := _limit(origin, offset)
	# SpringArm3D checks the centre line but the actual lens is shoulder-shifted.
	# Contract the shoulder instead of zooming through a door jamb.
	if lateral > 0.0 and distance > .001:
		var motion := direction*distance
		lateral *= _limit(origin + motion, offset*lateral)
		if not _path_clear(origin, offset*lateral, motion):
			var low := 0.0
			for i in 4:
				var middle := (low+lateral)*.5
				if _path_clear(origin, offset*middle, motion):
					low = middle
				else:
					lateral = middle
			lateral = low
	shoulder_limit = minf(shoulder_limit + 3.0*dt, absf(cam.h_offset)*lateral)
	cam.h_offset = clampf(cam.h_offset, -shoulder_limit, shoulder_limit)
	# Cut immediately on approach. Smooth the return with a bounded outward speed.
	travel = minf(distance, travel + dt*7.0)
	arm.spring_length = maxf(.001, travel)

func _path_clear(origin: Vector3, offset: Vector3, motion: Vector3) -> bool:
	return _limit(origin+offset, motion) >= 1.0 and _limit(origin, offset+motion) >= 1.0
