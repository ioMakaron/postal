extends SceneTree

# Graphical test only. The temporary PNG and directory are removed after inspection.
func _initialize()->void:
	run.call_deferred()

func run()->void:
	var scene=load("res://TestGround.tscn").instantiate()
	root.add_child(scene)
	scene.play("solo")
	for frame in 6:await process_frame
	scene.set_photo_mode(true)
	var directory:="user://postal-photo-test-%d"%OS.get_process_id()
	var path:String=await scene.capture_photo(directory)
	var ok:=not path.is_empty() and FileAccess.file_exists(path)
	if ok:
		var picture:=Image.load_from_file(path)
		ok=picture!=null and not picture.is_empty() and picture.get_width()>0
		DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(directory)
	scene.set_photo_mode(false)
	ok=ok and not scene.photo_mode and scene.card.get_parent().gauges.visible
	print("TEST photo ",ok)
	quit(0 if ok else 1)
