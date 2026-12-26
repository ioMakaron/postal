extends PanelContainer
signal finished
signal speaker_changed(speaker: String)
const Paper = preload("res://paper.gd")
var lines: Array = []
var index := 0
var count := 0.0
var speaker := Label.new()
var words := Label.new()
var advance_button := Button.new()
var portrait := TextureRect.new()
var chars_per_second := 39.0

func _ready() -> void:
	theme = Paper.style()
	add_theme_stylebox_override("panel", Paper.plate(Color("f4e3c9f5"), Color("715c45"), 22, 14))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	add_child(row)
	portrait.custom_minimum_size = Vector2(114, 114)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(portrait)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	speaker.add_theme_font_size_override("font_size", 24)
	column.add_child(speaker)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.custom_minimum_size = Vector2(0, 64)
	column.add_child(words)
	advance_button.text = "Продолжить  [E / Enter]"
	advance_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	advance_button.pressed.connect(advance)
	column.add_child(advance_button)
	hide()

func begin(content: Array) -> void:
	if content.is_empty(): return
	lines = content
	index = 0
	show()
	show_line()

func show_line() -> void:
	speaker.text = lines[index][0]
	words.text = lines[index][1]
	count = 0.0
	words.visible_characters = 0
	speaker_changed.emit(speaker.text)

func advance() -> void:
	if not visible or lines.is_empty() or index >= lines.size(): return
	if words.visible_characters < words.text.length():
		count = words.text.length()
		words.visible_characters = words.text.length()
		return
	index += 1
	if index == lines.size():
		hide()
		finished.emit()
	else: show_line()

func _process(dt: float) -> void:
	if not visible: return
	count = minf(words.text.length(), count + dt * chars_per_second)
	words.visible_characters = int(count)
