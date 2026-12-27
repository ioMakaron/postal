extends RefCounted

const Catalog := preload("res://campaign/scale/catalog.gd")

static func bounds(model: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not part.mesh or not part.is_visible_in_tree():
			continue
		var local := model.global_transform.affine_inverse() * part.global_transform
		for surface in part.mesh.get_surface_count():
			for v: Vector3 in part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var p := local * v
				result = AABB(p, Vector3.ZERO) if first else result.expand(p)
				first = false
	return result

static func collision_bounds(node: Node3D) -> AABB:
	var result := AABB()
	for col: CollisionShape3D in node.find_children("*", "CollisionShape3D", true, false):
		if col.disabled or col.shape == null:
			continue
		var size := Vector3.ZERO
		if col.shape is BoxShape3D:
			size = col.shape.size
		elif col.shape is CapsuleShape3D:
			size = Vector3(col.shape.radius * 2, col.shape.height, col.shape.radius * 2)
		else:
			continue
		var box: AABB = (node.global_transform.affine_inverse() * col.global_transform) * AABB(-size/2, size)
		result = result.merge(box) if result.has_volume() else box
	return result

static func metrics(model: Node3D) -> Dictionary:
	var tris := 0
	var materials := {}
	var textures := {}
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not part.mesh or not part.is_visible_in_tree():
			continue
		for i in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(i)
			tris += int((arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else arrays[Mesh.ARRAY_VERTEX]).size() / 3.0)
			var mat := part.get_active_material(i)
			if not mat:
				continue
			materials[mat] = true
			if mat is ShaderMaterial:
				for param in mat.shader.get_shader_uniform_list():
					var tex = mat.get_shader_parameter(param.name)
					if tex is Texture2D:
						textures[param.name] = [tex.get_width(), tex.get_height()]
	return {"triangles": tris, "materials": materials.size(), "textures": textures}

static func check(parent: Node3D, row: Dictionary, model: Node3D) -> Array[String]:
	var errors: Array[String] = []
	for path in row.dependencies + [row.runtime]:
		if not ResourceLoader.exists(path):
			errors.append("Missing runtime dependency " + path)
	var hit := collision_bounds(model)
	if row.category != "resident" and not hit.has_volume():
		errors.append("Missing collider")
	if row.category == "parcel":
		if not hit.size.is_equal_approx(row.size_m) or not is_equal_approx(model.mass, row.mass_kg):
			errors.append("ParcelSpec differs from collider or mass")
		return errors
	var source: Dictionary = row.source_metrics
	var imported: Node3D = load(row.model).instantiate()
	parent.add_child(imported)
	var size := bounds(imported).size
	var dims: Array = source.size_m
	var error := (size - Vector3(dims[0], dims[1], dims[2])).abs()
	if error[error.max_axis_index()] > Catalog.SOURCE_TOLERANCE_M:
		errors.append("Blender to Godot size delta %s m" % error)
	var bones := 0
	for rig: Skeleton3D in imported.find_children("*","Skeleton3D",true,false):
		bones += rig.get_bone_count()
	if bones != int(source.bones):
		errors.append("Unexpected skeleton")
	var clips := []
	for player: AnimationPlayer in imported.find_children("*","AnimationPlayer",true,false):
		for key in player.get_animation_list():
			if key != "RESET" and player.get_animation(key).length > 0:
				clips.append(key)
	clips.sort()
	if clips != source.clips:
		errors.append("Expected %s, got %s" % [source.clips, clips])
	imported.free()
	if row.category == "courier":
		if not hit.size.is_equal_approx(Vector3(.68, 1.85, .68)):
			errors.append("Check passage standard after capsule change")
		if not model.motion.tree.active:
			errors.append("AnimationTree disabled")
	if row.category == "vehicle" and (model.wheels.size() != 3 or not model.bars):
		errors.append("Missing wheels or steering")
	return errors

