extends CanvasLayer
## A modal, local single-player dialogue. World polling must also check is_open().
signal chosen(index: int)

const Paper := preload("res://paper.gd")
const Stamp := preload("res://campaign/dialogue/stamp.gd")
var screen := Control.new()
var card := PanelContainer.new()
var stamp := Stamp.new()
var heading := Label.new()
var scroll := ScrollContainer.new()
var rows := VBoxContainer.new()
var speech := Label.new()
var hints := Label.new()
var buttons: Array[Button] = []
var previous_focus: WeakRef
var previous_mouse := Input.MOUSE_MODE_VISIBLE
var selected := 0
var has_answers := false
var pressed_row := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 110
	hide()
	screen.theme = Paper.style()
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	screen.add_child(card)
	var paper := Paper.plate(Paper.PARCHMENT, Color("bd9064"), 24, 14)
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(12)
	paper.shadow_size = 10
	paper.shadow_color = Color("190f0990")
	card.add_theme_stylebox_override("panel", paper)
	card.draw.connect(_draw_paper)
	heading.draw.connect(_draw_heading)
	rows.resized.connect(_layout.call_deferred)
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 26)
	card.add_child(content)
	content.add_child(stamp)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	content.add_child(body)
	heading.add_theme_color_override("font_color", Paper.RED)
	heading.add_theme_font_size_override("font_size", 33)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(heading)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 5)
	scroll.add_child(rows)
	speech.add_theme_font_size_override("font_size", 25)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(speech)
	hints.add_theme_font_size_override("font_size", 17)
	hints.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	body.add_child(hints)
	screen.resized.connect(_layout)
	card.minimum_size_changed.connect(_layout.call_deferred)

func _draw_paper() -> void:
	# Same unprinted paper margin used by ui/art.gd.
	var grain: Texture2D = preload("res://ui/02_editor.png")
	for x in range(8, int(card.size.x) - 8, 134):
		for y in range(8, int(card.size.y) - 8, 47):
			var tile := Vector2(minf(134, card.size.x - x - 8), minf(47, card.size.y - y - 8))
			card.draw_texture_rect_region(grain, Rect2(Vector2(x, y), tile), Rect2(Vector2(83,832), tile), Color(1, 1, 1, .65))
	card.draw_rect(Rect2(Vector2.ZERO, card.size).grow(-7), Color("a9886255"), false, 1)

func _draw_heading() -> void:
	var font := heading.get_theme_font("font")
	var indent := font.get_string_size(heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 33).x + 18
	if indent < heading.size.x:
		var y := heading.size.y * .6
		heading.draw_line(Vector2(indent, y), Vector2(heading.size.x, y), Color("243e5c99"), 1)

func is_open() -> bool:
	return visible and is_node_ready()

func show_line(speaker: String, line: String, answers: Array, portrait: String = "") -> void:
	if not visible:
		var focus := get_viewport().gui_get_focus_owner()
		previous_focus = weakref(focus) if focus else null
		if focus:
			focus.release_focus()
		previous_mouse = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		show()
	pressed_row = -1
	heading.text = speaker
	heading.queue_redraw()
	speech.text = line
	has_answers = not answers.is_empty()
	rows.add_theme_constant_override("separation", 5 if has_answers else 15)
	for button in buttons:
		rows.remove_child(button)
		button.queue_free()
	buttons.clear()
	for i in maxi(1, answers.size()):
		var button := Button.new()
		button.text = "%d     %s" % [i + 1, answers[i]] if has_answers else "Далее"
		if not has_answers:
			button.size_flags_horizontal = Control.SIZE_SHRINK_END
			button.custom_minimum_size.x = 228
			button.text = "E  /  Enter      Далее"
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if has_answers else TextServer.AUTOWRAP_OFF
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.focus_mode = Control.FOCUS_ALL
		button.add_theme_stylebox_override("focus", Paper.plate(Color.TRANSPARENT, Color.TRANSPARENT))
		button.pressed.connect(_answer.bind(i))
		button.draw.connect(_mark.bind(i))
		rows.add_child(button)
		buttons.append(button)
	hints.text = "↑ ↓   Выбор       Enter   Ответить" if has_answers else ""
	if line.length() > 540 or buttons.size() > 6:
		hints.text = "PgUp / PgDn   Прокрутка      " + hints.text
	hints.visible = not hints.text.is_empty()
	stamp.present(portrait, clampf(line.length() * .055, 1.0, 8.0))
	_layout()
	_select(0, false)
	scroll.scroll_vertical = 0

func _layout() -> void:
	if not visible:
		return
	var width := minf(screen.size.x - 48, 1280)
	var height := clampf(rows.size.y + (114 if hints.visible else 92), 212 if stamp.visible else 170, screen.size.y * .72)
	stamp.custom_minimum_size.x = clampf(width * .2, 142, minf(height - 36, 244))
	card.size = Vector2(width, height)
	card.position = Vector2((screen.size.x - width) * .5, screen.size.y - card.size.y - 18)

func dismiss() -> void:
	if not visible:
		return
	hide()
	stamp.present("", 0)
	Input.mouse_mode = previous_mouse
	var old := previous_focus.get_ref() as Control if previous_focus else null
	if old and old.is_inside_tree() and old.is_visible_in_tree():
		old.grab_focus()
	previous_focus = null

func _exit_tree() -> void:
	if visible:
		Input.mouse_mode = previous_mouse

func _mark(index: int) -> void:
	if selected == index and index < buttons.size():
		var button := buttons[index]
		var middle := button.size.y * .5
		button.draw_colored_polygon(PackedVector2Array([Vector2(14, middle - 7), Vector2(25, middle), Vector2(14, middle + 7)]), Paper.CREAM)

func _select(index: int, reveal: bool = true) -> void:
	selected = wrapi(index, 0, buttons.size())
	for i in buttons.size():
		var active := i == selected
		var button := buttons[i]
		var style := Paper.plate(Paper.RED if active else Color.TRANSPARENT, Paper.INK)
		style.content_margin_left = 36
		button.queue_redraw()
		if active:
			style.border_color = Paper.GOLD
			style.border_width_left = 5
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_color_override("font_color", Paper.CREAM if active else Paper.INK)
	buttons[selected].grab_focus()
	if reveal:
		scroll.ensure_control_visible(buttons[selected])

func _answer(index: int) -> void:
	if not is_open() or index < 0 or index >= buttons.size():
		return
	dismiss()
	chosen.emit(index)

func _input(event: InputEvent) -> void:
	if not is_open():
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouse:
		var index := -1
		if not has_answers and card.get_global_rect().has_point(event.position):
			index = 0
		elif scroll.get_global_rect().has_point(event.position):
			for i in buttons.size():
				if buttons[i].get_global_rect().has_point(event.position):
					index = i
					break
		if event is InputEventMouseMotion and index >= 0 and index != selected:
			_select(index, false)
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					pressed_row = index
				elif pressed_row == index:
					_answer(index)
			elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				scroll.scroll_vertical += 54 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -54
		return
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_up"):
		_select(selected - 1)
	elif event.is_action_pressed("ui_down"):
		_select(selected + 1)
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and event.physical_keycode == KEY_E):
		_answer(selected)
	elif event is InputEventKey:
		if event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
			scroll.scroll_vertical += int(scroll.size.y * .85) * (1 if event.keycode == KEY_PAGEDOWN else -1)
		elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
			_answer(event.keycode - KEY_1)
