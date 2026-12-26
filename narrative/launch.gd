extends Node

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var developer := not args.is_empty() and args[0] in ["solo", "lab", "host", "client", "duo", "field", "portrait", "d1_solo", "d1_host", "d1_client"]
	var scene := "res://TestGround.tscn" if developer else "res://narrative/chapters/chapter_00/Chapter.tscn"
	get_tree().change_scene_to_file.call_deferred(scene)
