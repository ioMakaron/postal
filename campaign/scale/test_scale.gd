extends SceneTree

const Catalog := preload("res://campaign/scale/catalog.gd")
const Measure := preload("res://campaign/scale/measure.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var root3d := Node3D.new()
	root.add_child(root3d)
	var ids := {}
	var report := []
	var failures := 0
	for row in Catalog.entries():
		var model := Catalog.place(root3d, row)
		var problems := Measure.check(root3d, row, model)
		if ids.has(row.id):
			problems.append("Duplicate ID")
		ids[row.id] = true
		var size := Measure.bounds(model).size
		if not AABB(Vector3.ZERO, size).has_volume():
			problems.append("No geometry")
		var stats := Measure.metrics(model)
		var collision := Measure.collision_bounds(model).size
		print(row.id," m=", size, " collider=", collision, " ", stats)
		var item: Dictionary = row.duplicate(true)
		item.erase("size_m")
		item.erase("source_metrics")
		item.merge(stats)
		item["runtime_m"] = [size.x, size.y, size.z]
		item["collider_m"] = [collision.x, collision.y, collision.z]
		item["errors"] = problems
		report.append(item)
		for issue in problems:
			push_error(row.id + ": " + issue)
			failures += 1
		model.free()
	if failures == 0 and "--write-catalog" in OS.get_cmdline_user_args():
		var file := FileAccess.open("res://campaign/scale/catalog.json", FileAccess.WRITE)
		if file == null:
			push_error("Could not write ScaleLab catalog")
			failures += 1
		else:
			file.store_string(JSON.stringify(report, "  ", true) + "\n")
			file.close()
	print("SCALE assets=", ids.size(), " failures=", failures)
	quit(int(failures > 0 or ids.size() < 16))
