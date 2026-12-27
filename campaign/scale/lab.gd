extends Node3D

const Catalog := preload("res://campaign/scale/catalog.gd")
const Measure := preload("res://campaign/scale/measure.gd")
var rows := Catalog.entries()
var camera := Camera3D.new()
var guide := Control.new()
var selected := 1
var side := false
var clearance := 1.4
var height := 2.2
var current: Node3D
var extent := Vector3.ZERO
var box := Vector3.ZERO
var geometry := {}
var reference: Node3D
var ref_height := 0.0
var faults: Array[String] = []

func _ready() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("20313c")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("fff3db")
	environment.ambient_light_energy = .85
	camera.environment = environment
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, -34, 0)
	add_child(light)
	add_child(guide)
	guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	guide.draw.connect(_draw_grid)
	get_viewport().size_changed.connect(_fit)
	reference = Catalog.place(self, rows[0])
	ref_height = Measure.bounds(reference).size.y
	reference.position.x = -1.95
	reference.rotation.y = PI
	select(1)

func select(index: int) -> void:
	if current:
		current.free()
	selected = posmod(index, rows.size())
	current = Catalog.place(self, rows[selected])
	faults = Measure.check(self, rows[selected], current)
	var visual := Measure.bounds(current)
	extent = visual.size
	box = Measure.collision_bounds(current).size
	geometry = Measure.metrics(current)
	var facing := PI if rows[selected].category in ["vehicle","courier"] else 0.0
	current.rotation.y = facing + (PI/2 if side else 0.0)
	current.position = Vector3(1.35, 0, 0) - current.basis * Vector3(visual.get_center().x, visual.position.y, visual.get_center().z)
	_fit()

func _fit() -> void:
	var screen := get_viewport().get_visible_rect().size
	camera.size = maxf(4.2, 7.2 * screen.y / maxf(1, screen.x))
	camera.position = Vector3(0, 1.18, 8)
	guide.queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	match event.keycode:
		KEY_RIGHT: select(selected + 1)
		KEY_LEFT: select(selected - 1)
		KEY_SPACE:
			side = not side
			select(selected)
		KEY_UP: clearance = minf(4, clearance + .1)
		KEY_DOWN: clearance = maxf(.5, clearance - .1)
		KEY_PAGEUP: height = minf(4, height + .1)
		KEY_PAGEDOWN: height = maxf(1, height - .1)
	guide.queue_redraw()

func text(at: Vector2, msg: String, size := 16, ink := Color("ffe8c0")) -> void:
	guide.draw_string(ThemeDB.fallback_font, at, msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)

func _draw_grid() -> void:
	if not current:
		return
	var px := guide.size.y / camera.size
	var origin := camera.unproject_position(Vector3.ZERO)
	for i in range(-4,5):
		var pos := origin + Vector2(i*px, 0)
		guide.draw_line(pos, pos - Vector2(0, 2.5*px), Color(1,1,1,.085))
	for i in 26:
		var edge := origin + Vector2(-3.3*px, -i*.1*px)
		var major := i%5 == 0
		guide.draw_line(edge,edge+Vector2((6.6 if major else .08)*px,0),Color(1,1,1,.18))
		if major:
			text(edge + Vector2(-26, 4), "%.1f" % (i*.1), 12)
	var center := origin + Vector2(1.35*px,0)
	var width := extent.z if side else extent.x
	var fits := width <= clearance and extent.y <= height
	var color := Color("85ddaf") if fits else Color("ff9578")
	var bounds := Rect2(center - Vector2(clearance*.5,height)*px, Vector2(clearance,height)*px)
	guide.draw_rect(bounds, color, false, 2.0)
	var key: Dictionary = rows[selected]
	text(Vector2(25,34), "ScaleLab   /   %02d · %s   /   %s" % [selected+1,key.name,"Профиль" if side else "Фасад"], 22)
	text(Vector2(25,60),"← →  Модель     Пробел  Ракурс     ↑ ↓  Ширина прохода     PgUp PgDn  Высота", 15)
	text(origin+Vector2(-2.7*px,25), "Лис · %.1f см" % (ref_height*100))
	text(center+Vector2(-1.3*px,25),"Проход %.2f × %.2f м  ·  запас по ширине %+.1f см" % [clearance,height,(clearance-width)*100],15,color)
	text(Vector2(25,guide.size.y-62),"Сетка Ш × В × Г    %.3f × %.3f × %.3f м     •    %d треуг.   %d мат." % [extent.x,extent.y,extent.z,geometry.triangles,geometry.materials])
	var collision := "%.3f × %.3f × %.3f м" % [box.x,box.y,box.z] if box.y > 0 else "в сцене нет"
	text(Vector2(25,guide.size.y-32),"Коллизия    " + collision + "     •    " + ("Проверка пройдена" if faults.is_empty() else str(faults)))
