extends RangeMap
## Independent chapter terrain. The developer range still owns its original layout.

const START := Vector2(0, 320)
const POST := Vector2(-14, -298)
const CROSSING := Vector2(0, -20)
const ROAD_POINTS := [Vector2(0, 360), Vector2(0, 320), Vector2(17, 255), Vector2(-9, 185), Vector2(9, 120), Vector2(26, 60), Vector2(0, 0), Vector2(0, -40), Vector2(-22, -100), Vector2(8, -175), Vector2(0, -240), Vector2(0, -360)]
const TRAIL_POINTS := [Vector2(9, 120), Vector2(-21, 86), Vector2(-31, 47), Vector2(-14, 14), Vector2(0, 0)]
const HOUSES := [Vector2(-14, -298), Vector2(16, -259), Vector2(-17, -260), Vector2(19, -282), Vector2(16, -309), Vector2(-18, -328), Vector2(22, -335), Vector2(38, -280), Vector2(-34, -277), Vector2(38, -313)]
const DERELICT := Vector2(39, 61)
const RECEIVER := Vector2(19, -282)
const ROOM := Vector2(-24, -298)
const GARAGE := Vector2(-24, -312)
const BUS := Vector2(6.6, 320)
const CHUNK := 40
const STEP := 2
var relief := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var ground_shader := ShaderMaterial.new()

func _ready() -> void:
	name = "PrologueRegion"
	relief.seed = 19017
	relief.frequency = 0.009
	relief.fractal_octaves = 4
	detail.seed = 19018
	detail.frequency = 0.043
	detail.fractal_octaves = 3
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	add_child(env)
	add_child(sun)
	add_child(landscape)
	sun.shadow_enabled = true
	landscape.configure_environment(env.environment, sun)
	env.environment.fog_density = 0.0038
	env.environment.fog_light_color = Color("a0ada9")
	env.environment.adjustment_saturation = 0.88
	sun.light_color = Color("ffe1bf")
	sun.light_energy = 0.74
	ground_shader.shader = preload("res://world/regions/prologue/region_ground.gdshader")
	for pair in [["forest", "forest"], ["road", "asphalt"], ["trail", "gravel"]]:
		ground_shader.set_shader_parameter(pair[0] + "_color", landscape.library.texture(pair[1], "albedo"))
		ground_shader.set_shader_parameter(pair[0] + "_normal", landscape.library.texture(pair[1], "normal"))
	for z in range(-360, 360, CHUNK):
		for x in range(-180, 180, CHUNK):
			build_chunk(x, z)
	landscape.water(WATER_LEVEL)
	build_bridge()
	build_river_rocks()
	build_settlement()
	build_landmarks()
	build_forest()
	build_roadside_grass()
	apply_graphics_quality(1)

func road_x(z: float, points: Array = ROAD_POINTS) -> float:
	for i in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		if z <= a.y and z >= b.y:
			var t := smoothstep(0.0, 1.0, (a.y - z) / (a.y - b.y))
			return lerpf(a.x, b.x, t)
	return points.front().x if z > points.front().y else points.back().x

func road_distance(x: float, z: float) -> float:
	return absf(x - road_x(z))

func trail_distance(x: float, z: float) -> float:
	var distance := absf(x - road_x(z, TRAIL_POINTS)) if z <= 120 and z >= 0 else 1000.0
	if z > -35 and z < -7:
		distance = minf(distance, absf(x - 10.0))
		if x >= 0 and x <= 10: distance = minf(distance, minf(absf(z + 10), absf(z + 30)))
	return distance

func height_at(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var broad := 5.2 + relief.get_noise_2d(x, z) * 9.0 + detail.get_noise_2d(x, z) * 1.65
	var ridge := 8.0 * exp(-pow((z + 177.0) / 58.0, 2.0) - pow((x - 5.0) / 85.0, 2.0))
	var village := smoothstep(-225.0, -250.0, z) * (1.0 - smoothstep(35.0, 58.0, absf(x)))
	var route_height := 2.4 + relief.get_noise_2d(road_x(z), z) * 3.0 + ridge * 0.62
	var road_blend := 1.0 - smoothstep(4.0, 20.0, road_distance(x, z))
	var h := lerpf(broad + ridge, route_height, road_blend)
	h = lerpf(h, 1.0, village)
	# A broad, walkable shelf around the crossing. The stream occupies the same
	# physical coordinates as the existing ripple and depth simulation.
	var river_distance := absf(z + 20.0)
	var river_extent := 1.0 - smoothstep(118.0, 125.0, absf(x))
	var bank := smoothstep(6.0, 22.0, river_distance)
	var depth := lerpf(2.6, 0.54, 1.0 - smoothstep(3.0, 8.0, absf(x)))
	var bed := lerpf(-depth, 0.18, smoothstep(1.0, 6.0, river_distance))
	h = lerpf(h, lerpf(bed, h, bank), river_extent)
	if p.distance_to(DERELICT) < 11.0:
		h = lerpf(h, 3.0, 1.0 - smoothstep(6.0, 11.0, p.distance_to(DERELICT)))
	if p.distance_to(BUS) < 10.0:
		h = lerpf(h, route_height, 1.0 - smoothstep(6.0, 10.0, p.distance_to(BUS)))
	var outer := maxf(smoothstep(136.0, 179.0, absf(x)), smoothstep(342.0, 360.0, absf(z)))
	return h + outer * (14.0 + detail.get_noise_2d(x, z) * 3.0)

func location(p: Vector2, lift: float = 0.0) -> Vector3:
	return Vector3(p.x, height_at(p.x, p.y) + lift, p.y)

func vertex_at(tool: SurfaceTool, x: float, z: float) -> void:
	var dx := height_at(x + 0.5, z) - height_at(x - 0.5, z)
	var dz := height_at(x, z + 0.5) - height_at(x, z - 0.5)
	tool.set_normal(Vector3(-dx, 1.0, -dz).normalized())
	var road := 1.0 - smoothstep(2.7, 4.5, road_distance(x, z))
	var trail := 1.0 - smoothstep(1.3, 3.0, trail_distance(x, z))
	if absf(z + 20.0) < 6.0:
		trail = maxf(trail, road)
		road = 0.0
	tool.set_color(Color(road, trail, 0.0))
	tool.add_vertex(Vector3(x, height_at(x, z), z))

func build_chunk(x0: int, z0: int) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := CHUNK / STEP + 1
	for iz in side:
		for ix in side:
			vertex_at(tool, x0 + ix * STEP, z0 + iz * STEP)
	for iz in side - 1:
		for ix in side - 1:
			var a: int = iz * side + ix
			for index in [a, a + 1, a + side, a + 1, a + side + 1, a + side]:
				tool.add_index(index)
	var instance: MeshInstance3D = landscape.add_mesh(tool.commit(), ground_shader, Vector3.ZERO)
	instance.create_trimesh_collision()

func is_bridge(p: Vector3) -> bool:
	return absf(p.x - 10.0) < 3.0 and absf(p.z + 20.0) < 6.3 and p.y > -0.10

func build_bridge() -> void:
	landscape.bridge()
	var deck := StaticBody3D.new()
	deck.name = "BridgeDeck"
	add_child(deck)
	deck.position = Vector3(10, -0.065, -20)
	ShapeKit.hit(deck, Vector3(6, 0.17, 12.35))

func build_river_rocks() -> void:
	# Reuse the project's scanned CC0 mossy-rock set outside both crossing lanes.
	var scene: PackedScene = preload("res://environment/models/rock_moss_set_01/rock_moss_set_01_1k.gltf")
	var collection := scene.instantiate()
	var meshes: Array[Mesh] = []
	var convex: Array[ConvexPolygonShape3D] = []
	for node in collection.find_children("*", "MeshInstance3D", true, false):
		meshes.append(node.mesh)
		convex.append(node.mesh.create_convex_shape(true, true))
	collection.free()
	if meshes.is_empty(): return
	var rng := RandomNumberGenerator.new()
	rng.seed = 19057
	for side in [-1, 1]:
		for i in 12:
			var x: float = -36.0 + i * 2.45 if i < 7 else 17.0 + (i - 7) * 4.0
			var z: float = -20.0 + side * rng.randf_range(5.1, 7.0)
			var index := (i + int(side > 0) * 3) % meshes.size()
			var mesh := meshes[index]
			var bounds := mesh.get_aabb()
			var scale := rng.randf_range(0.55, 1.22) / maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale)
			var pivot := Vector3(bounds.get_center().x, bounds.position.y + bounds.size.y * 0.05, bounds.get_center().z)
			var rock := StaticBody3D.new()
			add_child(rock)
			rock.transform = Transform3D(basis, location(Vector2(x, z)) - basis * pivot)
			landscape.add_mesh(mesh, null, Vector3.ZERO, rock)
			var hit := CollisionShape3D.new()
			hit.shape = convex[index]
			rock.add_child(hit)

func build_settlement() -> void:
	for i in HOUSES.size():
		var p: Vector2 = HOUSES[i]
		if p == RECEIVER: continue
		landscape.timber_house(location(p), PI / 2.0 if p.x < 0 else -PI / 2.0, i == 0)

func build_landmarks() -> void:
	var props = preload("res://world/regions/prologue/landmarks.gd").new()
	add_child(props)
	props.setup(landscape)
	props.bus(location(BUS), 0.0)
	for z in [225.0, -70.0]:
		props.shelter(location(Vector2(road_x(z) + 7.0, z)), -PI / 2.0, z < 0)
	props.cottage(location(DERELICT), -PI / 2.0, true)
	props.cottage(location(RECEIVER), -PI / 2.0, false)
	props.service_room(location(ROOM), PI / 2.0)
	props.garage(location(GARAGE), PI / 2.0)
	props.fence(location(RECEIVER + Vector2(-5.3, 0)), PI / 2.0)
	props.post_ramp(location(POST))
	props.fallen_tree(location(Vector2(road_x(72.0, TRAIL_POINTS), 72.0)), 0.22)
	props.village_sign(location(Vector2(road_x(-230.0) + 6.0, -230.0)), 0.0)
	var previous := Vector3.ZERO
	for z in range(-246, -344, -18):
		var top: Vector3 = props.pole(location(Vector2(7.5, z)))
		if not previous.is_zero_approx(): props.wires(previous, top)
		previous = top

func build_forest() -> void:
	var pine: Mesh = landscape.forest.pine(34109, false)
	var pine_lod: Mesh = landscape.forest.pine(34109, true)
	var birch: Mesh = landscape.forest.birch(34119, false)
	var birch_lod: Mesh = landscape.forest.birch(34119, true)
	var grass: Mesh = landscape.grass_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 19017
	for z0 in range(-340, 360, 40):
		for x0 in range(-160, 180, 40):
			var pines: Array[Transform3D] = []
			var birches: Array[Transform3D] = []
			var grasses: Array[Transform3D] = []
			for i in 43:
				var p := Vector2(x0 + rng.randf_range(-20, 20), z0 + rng.randf_range(-20, 20))
				if not vegetation_allowed(p, true): continue
				var scale := rng.randf_range(0.75, 1.45)
				var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale), location(p))
				if absf(p.x) < 100: landscape.tree_collision(t)
				if rng.randf() < 0.29: birches.append(t)
				else: pines.append(t)
			for i in 190:
				var p := Vector2(x0 + rng.randf_range(-20, 20), z0 + rng.randf_range(-20, 20))
				if not vegetation_allowed(p, false): continue
				var scale := rng.randf_range(0.5, 1.2)
				grasses.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale), location(p)))
			landscape.scatter_trees(pine, pine_lod, pines, 155)
			landscape.scatter_trees(birch, birch_lod, birches, 135)
			landscape.scatter(grass, grasses, landscape.grass_material, 46, false, 0.0, true)

func build_roadside_grass() -> void:
	var grass: Mesh = landscape.grass_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 19023
	for z0 in range(-340, 340, 22):
		var plants: Array[Transform3D] = []
		for i in 650:
			var z := z0 + rng.randf_range(0, 22)
			var side := -1.0 if i % 2 == 0 else 1.0
			var x := road_x(z) + side * rng.randf_range(4.4, 17.0)
			var p := Vector2(x, z)
			if not vegetation_allowed(p, false): continue
			var scale := rng.randf_range(0.45, 1.4)
			plants.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale), location(p)))
		landscape.scatter(grass, plants, landscape.grass_material, 34, false, 0.0, true)

func vegetation_allowed(p: Vector2, tree: bool) -> bool:
	if absf(p.y + 20.0) < 7 or road_distance(p.x, p.y) < (7.5 if tree else 4.3): return false
	if trail_distance(p.x, p.y) < (3.4 if tree else 2.0): return false
	if p.distance_to(DERELICT) < (12.0 if tree else 6.5): return false
	if p.distance_to(BUS) < (10.0 if tree else 5.2): return false
	for z in [225.0, -70.0]:
		if p.distance_to(Vector2(road_x(z) + 7.0, z)) < (4.0 if tree else 2.1): return false
	if p.y < -233 and absf(p.x) < 55.0:
		if tree: return false
		for house: Vector2 in HOUSES:
			if p.distance_to(house) < 6.0: return false
		if p.distance_to(ROOM) < 4.0 or p.distance_to(GARAGE) < 5.0: return false
	return true

func surface(p: Vector3) -> String:
	if is_bridge(p): return "Дерево"
	if absf(p.z + 20.0) < 6.0 and absf(p.x) < 125.0:
		return "Брод" if absf(p.x) < 4.0 else "Река"
	if road_distance(p.x, p.z) < 4.0: return "Асфальт"
	if trail_distance(p.x, p.z) < 2.5: return "Грунт"
	return "Луг"

func is_inside_post(p: Vector3) -> bool:
	return absf(p.z - POST.y) < 3.7 and absf(p.x - POST.x) < 2.4 and p.y > 1.2 and p.y < 4.5

func can_order(p: Vector3) -> bool:
	return is_inside_post(p)
