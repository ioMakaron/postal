extends SceneTree

const Archive = preload("res://archive.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://TestGround.tscn").instantiate()
	root.add_child(scene)
	var path := "user://postal-archive-test-%d.dat" % OS.get_process_id()
	var original: Array = scene.state()
	var next: Array = original.duplicate(true)
	next[2][0] = 300
	var ok := Archive.checkpoint(original, path) and Archive.checkpoint(next, path)
	ok = ok and Archive.read(path) == next and Archive.read(path + ".bak") == original
	# Simulate a damaged current save after the last successful checkpoint.
	var corrupt := FileAccess.open(path, FileAccess.WRITE)
	corrupt.store_string("damaged")
	corrupt.close()
	ok = ok and Archive.read(path).is_empty() and Archive.read(path + ".bak") == original
	# A new checkpoint after recovery must retain the last valid backup.
	ok = Archive.checkpoint(next, path) and ok
	ok = ok and Archive.read(path) == next and Archive.read(path + ".bak") == original
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(path + suffix)
	print("TEST archive ", ok)
	quit(0 if ok else 1)
