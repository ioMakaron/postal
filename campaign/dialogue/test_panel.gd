extends SceneTree

const Dialog := preload("res://campaign/dialogue/panel.gd")
var panel := Dialog.new()
var choices: Array[int] = []
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func send(key: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = true
	root.push_input(e)
	e.pressed = false
	root.push_input(e)

func run() -> void:
	root.add_child(panel)
	panel.chosen.connect(func(i: int): choices.append(i))
	paused = true
	for resolution in [Vector2i(1280,720), Vector2i(1280,800), Vector2i(1920,1080)]:
		root.content_scale_size = resolution
		root.size = resolution
		var interview: Dictionary = preload("res://campaign/dialogue/lines.gd").morning(1)[3]
		panel.show_line(interview.speaker, interview.text, interview.answers, interview.portrait)
		for i in 5:
			await process_frame
		check(panel.screen.get_rect().encloses(panel.card.get_global_rect()), "Four questions outside viewport")
		check(panel.rows.size.y <= panel.scroll.size.y, "Question list clipped")
		send(KEY_UP)
		check(panel.selected == 3, "Wrap to last item")
		panel.dismiss()
		panel.show_line("Семёныч", "Как поедете на ферму?", ["Через мост.", "Попробуем вброд.", "А есть другой путь?"], "semyonych")
		for i in 5:
			await process_frame
		print(resolution, " viewport ", panel.screen.size, " card ", panel.card.get_global_rect(), " content ", panel.rows.size, " scroll ", panel.scroll.size)
		check(panel.screen.get_rect().encloses(panel.card.get_global_rect()), "Panel clipped")
		check(panel.rows.size.y <= panel.scroll.size.y, "Answers clipped")
		check(panel.stamp.model.get("talking"), "Portrait not talking")
		send(KEY_DOWN)
		check(panel.selected == 1, "Navigation")
		send(KEY_ENTER)
		check(not panel.is_open() and choices.back() == 1, "Confirm")
		panel.show_line("Валентина Петровна", "Дорогу размыло после дождя. ".repeat(95), [], "zina")
		for i in 5:
			await process_frame
		check(panel.screen.get_rect().encloses(panel.card.get_global_rect()), "Long panel clipped")
		send(KEY_PAGEDOWN)
		print("long",panel.rows.size,panel.scroll.size, panel.scroll.scroll_vertical)
		check(panel.scroll.scroll_vertical > 0, "Long speech scroll")
		send(KEY_E)
		check(not panel.is_open() and choices.back() == 0, "Continue")
		panel.show_line("Боря", "Пойдём?", ["Да", "Нет", "Ещё не решил"], "borya")
		for i in 5:
			await process_frame
		for down in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = panel.buttons[2].get_global_rect().get_center()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			root.push_input(event, true)
		check(not panel.is_open() and choices.back() == 2, "Mouse")
		panel.show_line("Курьер", "Здравствуйте", ["Раз", "Два"])
		check(not panel.stamp.visible, "Stale portrait")
		send(KEY_2)
		check(choices.back() == 1, "Number")
		panel.dismiss()
	check(choices.size() == 12, "Double activation")
	print("Dialogue test failures ", failures)
	quit(int(failures > 0))
