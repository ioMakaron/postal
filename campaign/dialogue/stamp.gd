extends Control
## A living postage stamp. The separate world keeps portrait lights off the level.
const CAST := {
	"zina": [preload("res://characters/chapter00/zina.tscn"), 1.13, 1.26],
	"semyonych": [preload("res://characters/chapter00/semyonych.tscn"), 1.29, 1.09],
	"borya": [preload("res://characters/chapter00/borya.tscn"), 1.37, 1.12],
}
var stage := SubViewport.new()
var camera := Camera3D.new()
var model: Node3D
var key := ""
var speaking := 0.0

func _ready() -> void:
	stage.size = Vector2i(352, 352)
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(stage)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("fff7ed")
	camera.environment.ambient_light_energy = .78
	stage.add_child(camera)
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees = Vector3(-40, -32, 0)
	sun.light_energy = .7

func present(id: String, seconds: float) -> void:
	if id != key:
		if model:
			stage.remove_child(model)
			model.queue_free()
			model = null
		key = id
		if id in CAST:
			var entry: Array = CAST[id]
			model = entry[0].instantiate()
			model.rotation_degrees.y = 13
			stage.add_child(model)
			camera.position = Vector3(0, entry[1], 5)
			camera.size = entry[2]
	visible = model != null
	if model:
		model.set("talking", true)
		stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else:
		stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	speaking = seconds
	queue_redraw()

func _process(delta: float) -> void:
	if model and speaking > 0:
		speaking -= delta
		if speaking <= 0:
			model.set("talking", false)

func _draw() -> void:
	if not model:
		return
	var side := minf(size.x, size.y) - 26
	var pos := (size - Vector2.ONE * side) * .5
	var image := Rect2(pos, Vector2.ONE * side)
	var paper := Color("fff4d8")
	draw_set_transform(size * .5, -.065)
	image.position -= size * .5
	draw_rect(Rect2(image.position + Vector2(1, 4), image.size).grow(8), Color("65452955"))
	draw_rect(image.grow(9), paper)
	for i in 11:
		var t := (i + .5) * side / 11
		for edge in [-8, side + 8]:
			draw_circle(image.position + Vector2(t, edge), 5, paper)
			draw_circle(image.position + Vector2(edge, t), 5, paper)
	draw_rect(image, Color("526f8c"))
	draw_circle(image.get_center(), side * .43, Color("6584a2"))
	draw_texture_rect(stage.get_texture(), image, false)
	draw_rect(image, Color("192f4944"), false, 1)
