extends "res://campaign/dialogue/panel.gd"

const PAGES := {
	"pause": "Пауза", "route": "Заказы", "receipt": "Квитанции",
	"service": "Связь", "info": "Связь", "house": "Дом",
	"radio": "Связь", "shop": "Снабжение", "fuel": "Снабжение",
	"end": "Итоги смены"
}
var art := Paper.Art.new()
var footer:=Label.new()
var form := ""
var dialogue_panel: StyleBox

func _ready() -> void:
	super._ready()
	dialogue_panel = card.get_theme_stylebox("panel")
	screen.add_child(art)
	screen.move_child(art, 0)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.hide()
	art.add_child(footer)
	footer.add_theme_color_override("font_color",Paper.CREAM)
	footer.add_theme_font_size_override("font_size",19)
	footer.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	footer.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_top=-52

func show_form(key: String, title: String, body: String, options: Array) -> void:
	form = key
	art.contact="Дядя Вася" if key=="service" else "Объявление"
	art.product_label="Ужин" if key=="shop" else "Бензин"
	art.show()
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	heading.add_theme_font_size_override("font_size", 26)
	speech.add_theme_font_size_override("font_size", 21)
	super.show_line(title, body, options)
	for button in buttons:
		button.add_theme_font_size_override("font_size", 21)
	hints.text = "↑ ↓   Выбор     Enter   Подтвердить" if has_answers else ""
	if key == "pause":
		hints.text = "Esc   Продолжить     Enter   Выбрать"
		_select(buttons.size() - 1, false)
	footer.text=hints.text if has_answers else "E  /  Enter     Далее"
	hints.hide()
	_layout()

func show_line(speaker: String, line: String, answers: Array, portrait: String = "") -> void:
	if not form.is_empty():
		form = ""
		art.hide()
		card.add_theme_stylebox_override("panel", dialogue_panel)
		heading.add_theme_font_size_override("font_size", 33)
		speech.add_theme_font_size_override("font_size", 25)
	super.show_line(speaker, line, answers, portrait)

func _draw_paper() -> void:
	if form.is_empty():
		super._draw_paper()

func _draw_heading() -> void:
	if form.is_empty():
		super._draw_heading()

func _layout() -> void:
	if form.is_empty():
		super._layout()
		return
	if not visible:
		return
	var width := clampf(roundf(screen.size.x * .38), 440, 690)
	var receipt := form == "receipt"
	var left := (screen.size.x - 640) * .5 if receipt else 0.0
	if receipt:
		width = 640
	art.configure(PAGES.get(form, "Почта"), width, 0, "День 1", 0)
	card.position = Vector2(left + 34, 106 if receipt else 94)
	card.size = Vector2(width - 60, maxf(120, screen.size.y - (272 if receipt else 172)))

func _input(event: InputEvent) -> void:
	if form == "pause" and is_open() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_answer(buttons.size() - 1)
		return
	super._input(event)
