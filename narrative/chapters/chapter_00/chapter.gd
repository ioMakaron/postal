extends "res://narrative/chapters/chapter_00/explore.gd"

const ChapterDepot = preload("res://narrative/chapters/chapter_00/chapter_depot.gd")
const Villager = preload("res://narrative/characters/villager.gd")
const Dialogue = preload("res://narrative/chapters/chapter_00/dialogues.gd")
const DialoguePanel = preload("res://narrative/chapters/chapter_00/dialogue_panel.gd")
const Paper = preload("res://paper.gd")
const Archive = preload("res://archive.gd")
const SAVE := "user://chapter_00.dat"
const VERSION := 1
enum Phase {INTRO, BUS, LUGGAGE, TRAVEL, POST, DELIVERY, RETURN, REST, COMPLETE}
var phase := Phase.INTRO
var cat := false
var running := false
var cinematic := false
var cinema_time := 0.0
var cinema_camera := Camera3D.new()
var bus: Node3D
var bus_home := Vector3.ZERO
var driver_home := Vector3.ZERO
var bus_wheels: Array[Node3D] = []
var bus_visual: Node3D
var last_bus_position := Vector3.ZERO
var story_depot := ChapterDepot.new()
var villagers: Array[Node3D] = []
var ui_root := Control.new()
var menu := PanelContainer.new()
var menu_content := VBoxContainer.new()
var dialogue := DialoguePanel.new()
var notification := Label.new()
var compass := Label.new()
var hint := Label.new()
var title_card := Label.new()
var report := Label.new()
var dialogue_done: Callable
var flags: Dictionary = {}
var portrait_view := SubViewport.new()
var portrait_actor: Node3D
var portrait_camera := Camera3D.new()
var voice := AudioStreamPlayer.new()
var effects = preload("res://narrative/audio/chapter_sound.gd").new()
var voice_timer := 0.0
var voice_speaker := ""
var quality := 1
var assist := false
var first_focus: Button
var save_file := SAVE

func _ready() -> void:
	super._ready()
	add_child(story_depot)
	var party: Array[Courier] = [courier]
	story_depot.setup(party, region)
	courier.motion.depot = story_depot
	story_depot.report.connect(delivered)
	bus = region.find_child("BrokenBus", true, false)
	bus_home = bus.position
	bus_visual = bus.find_child("BusAsset", true, false)
	for name in ["WheelFL", "WheelFR", "WheelRL", "WheelRR"]:
		var wheel := bus_visual.find_child(name, true, false) as Node3D
		if wheel: bus_wheels.append(wheel)
	last_bus_position = bus_home
	create_villagers()
	driver_home = villagers[0].position
	build_ui()
	add_child(cinema_camera)
	cinema_camera.far = 600
	add_child(voice)
	for name in ["Music", "Ambience", "SFX", "Dialogue", "UI", "Radio"]:
		if AudioServer.get_bus_index(name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, name)
	voice.bus = "Dialogue"
	voice.volume_db = -10.0
	add_child(effects)
	effects.setup(region.location(Region.CROSSING, 0.65), bus_home, region.location(Region.POST))
	dialogue.advance_button.pressed.connect(effects.ui_click)
	var settings := ConfigFile.new()
	if settings.load("user://chapter_settings.cfg") == OK:
		quality = clampi(int(settings.get_value("graphics", "quality", 1)), 0, 3)
		assist = bool(settings.get_value("gameplay", "balance_assist", false))
		for category in ["Master", "Music", "Ambience", "SFX", "Dialogue", "UI", "Radio"]:
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index(category), clampf(float(settings.get_value("audio", category, 0.0)), -48.0, 0.0))
	region.apply_graphics_quality(quality)
	show_main()

func create_villagers() -> void:
	var locations := [Vector2(3.9, 316.8), Vector2(-14.6, -296.3), Region.RECEIVER + Vector2(-4.4, -1.0)]
	for i in 3:
		var npc := Villager.new()
		add_child(npc)
		npc.build(i)
		npc.position = region.location(locations[i], 0.36 if i == 1 else 0.04)
		npc.rotation.y = -PI / 2.0
		villagers.append(npc)

func build_ui() -> void:
	status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	status.offset_left = 22
	status.offset_right = 300
	status.offset_top = -93
	status.offset_bottom = -18
	status.add_theme_font_size_override("font_size", 18)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui_root)
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	menu.offset_left = 48
	menu.offset_right = 460
	menu.offset_top = -255
	menu.offset_bottom = 255
	menu.add_theme_stylebox_override("panel", Paper.plate(Color("e9e1d3f5"), Color("756350"), 28, 24))
	menu.theme = Paper.style()
	menu.add_child(menu_content)
	menu_content.add_theme_constant_override("separation", 8)
	ui_root.add_child(dialogue)
	dialogue.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue.offset_left = -500
	dialogue.offset_right = 500
	dialogue.offset_top = -176
	dialogue.offset_bottom = -26
	dialogue.finished.connect(end_dialogue)
	dialogue.speaker_changed.connect(show_speaker)
	for label in [notification, compass, hint, title_card, report]:
		ui_root.add_child(label)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 20)
		label.add_theme_color_override("font_shadow_color", Color("151c21"))
		label.add_theme_constant_override("shadow_outline_size", 5)
		label.hide()
	notification.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	notification.offset_left = -360
	notification.offset_right = -20
	notification.offset_top = 95
	notification.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	compass.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	compass.offset_left = -190
	compass.offset_right = 190
	compass.offset_top = 24
	compass.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_left = -360
	hint.offset_right = 360
	hint.offset_top = -75
	hint.offset_bottom = -25
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title_card.offset_left = -430
	title_card.offset_right = 430
	title_card.offset_top = -100
	title_card.offset_bottom = 100
	title_card.add_theme_font_size_override("font_size", 43)
	title_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	report.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	report.offset_left = -440
	report.offset_right = -30
	report.offset_top = -80
	report.offset_bottom = 80
	report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(portrait_view)
	portrait_view.size = Vector2i(256, 256)
	portrait_view.own_world_3d = true
	portrait_view.transparent_bg = true
	portrait_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	portrait_view.add_child(portrait_camera)
	portrait_camera.current = true
	portrait_camera.fov = 34.0
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("fff1d2")
	env.environment.ambient_light_energy = 0.75
	portrait_view.add_child(env)
	var light := DirectionalLight3D.new()
	portrait_view.add_child(light)
	light.rotation_degrees = Vector3(-28, 145, 0)
	light.light_energy = 0.8
	dialogue.portrait.texture = portrait_view.get_texture()

func clear_menu(title: String) -> void:
	if phase != Phase.INTRO: effects.pause_world(true)
	for child in menu_content.get_children():
		menu_content.remove_child(child)
		child.queue_free()
	first_focus = null
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 36)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_content.add_child(heading)
	menu.show()
	mouse_captured = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	running = false
	status.hide()
	compass.hide()
	hint.hide()
	notification.hide()

func button(title: String, action: Callable, disabled := false) -> Button:
	var item := Button.new()
	item.text = title
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.custom_minimum_size.y = 42
	item.pressed.connect(effects.ui_click)
	item.pressed.connect(action)
	item.disabled = disabled
	menu_content.add_child(item)
	if not disabled and not is_instance_valid(first_focus):
		first_focus = item
		item.grab_focus.call_deferred()
	return item

func show_main() -> void:
	effects.menu_sound()
	clear_menu("ДО\nВОСТРЕБОВАНИЯ")
	button("Новая игра", choose_species)
	button("Продолжить", load_chapter, read_save().is_empty())
	button("Кооператив · полигон", developer_range)
	button("Настройки", show_settings)
	button("Полигон разработчика", developer_range)
	button("Выход", get_tree().quit)
	cinema_camera.make_current()
	cinema_camera.position = bus_home + Vector3(-10, 4.1, 10)
	cinema_camera.look_at(bus_home + Vector3(0, 1.5, 0))

func choose_species() -> void:
	clear_menu("Кто едет\nв Лесное?")
	button("Лис", start_new.bind(false))
	button("Кот", start_new.bind(true))
	button("Назад", show_main)

func show_settings() -> void:
	clear_menu("Настройки")
	for i in 4:
		button(["Низкое", "Среднее", "Высокое", "Очень высокое"][i] + ("  ✓" if i == quality else ""), set_quality.bind(i))
	button("Помощь с балансом  " + ("✓" if assist else ""), toggle_assist)
	button("Громкость звука", show_audio_settings)
	button("Назад", show_main if phase == Phase.INTRO else pause_game)

func show_audio_settings() -> void:
	clear_menu("Звук")
	for category in ["Master", "Music", "Ambience", "SFX", "Dialogue", "UI", "Radio"]:
		var row := HBoxContainer.new()
		menu_content.add_child(row)
		var label := Label.new()
		label.text = {"Master":"Общая", "Music":"Музыка", "Ambience":"Окружение", "SFX":"Эффекты", "Dialogue":"Диалоги", "UI":"Интерфейс", "Radio":"Радио"}[category]
		label.custom_minimum_size.x = 130
		row.add_child(label)
		var slider := HSlider.new()
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.min_value = -48
		slider.max_value = 0
		slider.value = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(category))
		slider.value_changed.connect(func(value): AudioServer.set_bus_volume_db(AudioServer.get_bus_index(category), value); save_settings())
		row.add_child(slider)
	button("Назад", show_settings)

func set_quality(value: int) -> void:
	quality = value
	region.apply_graphics_quality(quality)
	save_settings()
	show_settings()

func toggle_assist() -> void:
	assist = not assist
	save_settings()
	show_settings()

func save_settings() -> void:
	var settings := ConfigFile.new()
	settings.set_value("graphics", "quality", quality)
	settings.set_value("gameplay", "balance_assist", assist)
	for category in ["Master", "Music", "Ambience", "SFX", "Dialogue", "UI", "Radio"]:
		settings.set_value("audio", category, AudioServer.get_bus_volume_db(AudioServer.get_bus_index(category)))
	settings.save("user://chapter_settings.cfg")

func developer_range() -> void:
	get_tree().change_scene_to_file("res://TestGround.tscn")

func start_new(is_cat: bool) -> void:
	cat = is_cat
	courier.set_species(cat)
	courier.motion.depot = story_depot
	phase = Phase.INTRO
	flags = {}
	menu.hide()
	status.hide()
	cinematic = true
	effects.start_intro(bus_home)
	cinema_time = 0.0
	last_bus_position = bus_home + Vector3(0, 0, 12.0)
	cinema_camera.make_current()
	title_card.text = "Глава 0\nКонечная остановка"
	title_card.show()
	hint.text = "Esc — пропустить вступление"
	hint.show()

func intro(dt: float) -> void:
	cinema_time += dt
	var travel := smoothstep(0.0, 37.0, cinema_time)
	bus.position = bus_home + Vector3(0, 0, lerpf(12.0, 0.0, travel))
	bus.position.y = region.height_at(bus.position.x, bus.position.z)
	var wheel_delta := last_bus_position.distance_to(bus.position) / 0.493
	for wheel: Node3D in bus_wheels: wheel.rotate_x(-wheel_delta)
	last_bus_position = bus.position
	bus_visual.rotation.z = sin(cinema_time * 2.2) * 0.008 * (1.0 - travel)
	villagers[0].position = bus.position + Vector3(-0.67, 0.80, -3.34)
	villagers[0].rotation.y = PI
	effects.update_intro(cinema_time, bus.position)
	courier.position = bus.position + Vector3(-0.69, 0.86, 0.9)
	courier.seat = 1
	courier.rotation.y = 0.0
	courier.animate(dt)
	if cinema_time < 8.0:
		cinema_camera.fov = 72.0
		cinema_camera.position = bus.position + Vector3(-16.0 + cinema_time, 8.8 - cinema_time * 0.35, 18)
		cinema_camera.look_at(bus.position + Vector3(0, 0.8, -8))
	elif cinema_time < 21.0:
		title_card.hide()
		cinema_camera.position = bus.position + Vector3(-8.0, 2.0, -6.0 + (cinema_time - 8.0) * 0.55)
		cinema_camera.look_at(bus.position + Vector3(0, 1.3, 0))
	elif cinema_time < 25.0:
		cinema_camera.fov = 68.0
		cinema_camera.position = bus.position + Vector3(0.1, 2.25, -2.0 + (cinema_time - 21.0) * 0.09)
		cinema_camera.look_at(courier.position + Vector3.UP * 0.85)
	elif cinema_time < 29.0:
		cinema_camera.fov = 43.0
		cinema_camera.position = bus.position + Vector3(0.94, 1.77, 0.89)
		cinema_camera.look_at(bus.position + Vector3(0.94, 1.28, 0.71))
	elif cinema_time < 34.0:
		cinema_camera.fov = 54.0
		cinema_camera.position = bus.position + Vector3(-0.15, 2.08, -0.65)
		cinema_camera.look_at(courier.position + Vector3.UP * 0.85)
	elif cinema_time < 46.0:
		cinema_camera.fov = 65.0
		cinema_camera.position = bus.position + Vector3(5.2, 1.8, -7.0)
		cinema_camera.look_at(bus.position + Vector3(0, 1.45, -1))
	else:
		cinema_camera.position = bus.position + Vector3(-11, 6, 12 + (cinema_time - 46.0) * 0.4)
		cinema_camera.look_at(bus.position + Vector3(0, 1.5, 0))
		title_card.text = "ДО ВОСТРЕБОВАНИЯ"
		title_card.show()
	if cinema_time >= 62.0: finish_intro()

func finish_intro() -> void:
	cinematic = false
	effects.finish_intro()
	bus.position = bus_home
	bus_visual.rotation.z = 0.0
	villagers[0].position = driver_home
	villagers[0].rotation.y = -PI / 2.0
	courier.stand_at(region.location(Region.START, 0.08))
	pivot.position = courier.position + Vector3.UP * 1.35
	yaw = -PI / 2.0
	camera.make_current()
	title_card.hide()
	hint.hide()
	phase = Phase.BUS
	begin_dialogue(Dialogue.BUS, func():
		phase = Phase.LUGGAGE
		save_chapter()
	)

func begin_dialogue(lines: Array, on_done := Callable()) -> void:
	running = false
	mouse_captured = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	status.hide()
	compass.hide()
	hint.hide()
	notification.hide()
	dialogue_done = on_done
	dialogue.begin(lines)

func end_dialogue() -> void:
	for npc in villagers: npc.talking = false
	voice.stop()
	voice_speaker = ""
	var callback := dialogue_done
	dialogue_done = Callable()
	if callback.is_valid(): callback.call()
	if not dialogue.visible and not menu.visible: resume_game()

func show_speaker(speaker: String) -> void:
	var role := ["Дядя Боря", "Семеныч", "Тётя Зина"].find(speaker)
	for i in villagers.size(): villagers[i].talking = i == role
	voice.stop()
	voice_speaker = speaker
	voice_timer = 0.01
	if is_instance_valid(portrait_actor):
		portrait_view.remove_child(portrait_actor)
		portrait_actor.queue_free()
		portrait_actor = null
	dialogue.portrait.visible = role >= 0 or speaker == "Герой"
	if not dialogue.portrait.visible: return
	if role >= 0:
		portrait_actor = Villager.new()
		portrait_view.add_child(portrait_actor)
		portrait_actor.build(role)
	else:
		portrait_actor = Courier.new()
		portrait_view.add_child(portrait_actor)
		portrait_actor.build(cat)
		portrait_actor.animate(0.016)
		portrait_actor.rotation.y = PI
	portrait_camera.position = Vector3(0.0, 1.72 if role == 2 else 1.57, 1.65 if role == 2 else 1.48)
	portrait_camera.look_at(Vector3(0, 1.66 if role == 2 else 1.52, 0))
	portrait_view.render_target_update_mode = SubViewport.UPDATE_ONCE

func resume_game() -> void:
	effects.pause_world(false)
	menu.hide()
	dialogue.hide()
	camera.make_current()
	mouse_captured = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	running = true
	status.hide()
	compass.show()
	hint.show()
	notification.show()

func pause_game() -> void:
	clear_menu("Пауза")
	button("Продолжить", resume_game)
	button("Сохранить", func(): save_chapter(); resume_game())
	button("Настройки", show_settings)
	button("Квитанции", show_receipts)
	button("Полигон разработчика", developer_range)
	button("Выход", get_tree().quit)

func show_receipts() -> void:
	effects.paper_sound()
	clear_menu("Квитанции")
	var receipts := Label.new()
	receipts.text = "\n".join(story_depot.receipts) if not story_depot.receipts.is_empty() else "Квитанций пока нет."
	receipts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_content.add_child(receipts)
	button("Назад", pause_game)

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(ui_root) or not ui_root.is_inside_tree(): return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode
		if cinematic:
			if key == KEY_ESCAPE: finish_intro()
			return
		if dialogue.visible:
			if key in [KEY_E, KEY_ENTER, KEY_SPACE]: dialogue.advance()
			return
		if running:
			match key:
				KEY_ESCAPE: pause_game(); return
				KEY_F2, KEY_F3: return
				KEY_E: interact(); return
				KEY_F:
					var cardboard := courier.held == ChapterDepot.FIRST_PARCEL
					if story_depot.auto_pack(0): effects.item_sound(courier.position, cardboard)
					check_luggage()
					return
				KEY_G:
					for box in story_depot.boxes:
						if box.place == 0: story_depot.discard(0, box); break
					return
				KEY_I: show_receipts(); return
				KEY_TAB: show_inventory(); return
				KEY_M: show_map(); return
		elif key == KEY_ESCAPE and phase != Phase.INTRO: resume_game(); return
	if running: super._unhandled_input(event)

func show_inventory() -> void:
	effects.paper_sound()
	clear_menu("Грузовая ведомость")
	var contents := Label.new()
	var rows: Array[String] = []
	for box in story_depot.boxes:
		if box.place == 0 or box.grips.has(0): rows.append("%s  •  %.1f кг" % [box.spec.title, box.mass])
	contents.text = "\n".join(rows) if not rows.is_empty() else "Грузов нет."
	menu_content.add_child(contents)
	button("Разместить груз", func(): story_depot.auto_pack(0); check_luggage(); resume_game())
	button("Назад", resume_game)

func show_map() -> void:
	effects.paper_sound()
	clear_menu("Маршрут")
	var map_view = preload("res://narrative/chapters/chapter_00/route_map.gd").new()
	menu_content.add_child(map_view)
	map_view.setup(region, courier)
	button("Назад", resume_game)

func interact() -> void:
	var p := courier.position
	if phase == Phase.LUGGAGE or phase == Phase.DELIVERY or phase == Phase.TRAVEL:
		if courier.held >= 0 or story_depot.nearest(0) >= 0:
			var item := courier.held if courier.held >= 0 else story_depot.nearest(0)
			story_depot.grab(0)
			effects.item_sound(courier.position, item == ChapterDepot.FIRST_PARCEL)
			check_luggage()
			return
	if p.distance_to(villagers[0].position) < 3.3 and phase >= Phase.LUGGAGE:
		begin_dialogue(Dialogue.BUS_REPEAT)
		return
	if phase == Phase.TRAVEL and region.is_inside_post(p):
		effects.set_music("")
		effects.paper_sound()
		begin_dialogue(Dialogue.POST, func():
			phase = Phase.POST
			save_chapter()
		)
		return
	if phase == Phase.POST and region.can_order(p):
		story_depot.stow_luggage()
		story_depot.accept(0, 0)
		if story_depot.jobs[0] == 1:
			effects.paper_sound()
			phase = Phase.DELIVERY
			begin_dialogue(Dialogue.ORDER, save_chapter)
		return
	if phase == Phase.DELIVERY and p.distance_to(story_depot.delivery_destination(0)) < 3.4:
		var box := story_depot.boxes[1]
		if box.place == 0: story_depot.discard(0, box)
		elif courier.held == 1: story_depot.release(0)
		return
	if phase == Phase.RETURN and region.is_inside_post(p):
		begin_dialogue(Dialogue.RETURN, func(): phase = Phase.REST; save_chapter())
		return
	if phase == Phase.REST and p.distance_to(room_bed()) < 2.0:
		phase = Phase.COMPLETE
		save_chapter()
		show_ending()
		return
	if p.distance_to(region.location(Region.DERELICT)) < 3.5:
		flags["home_note"] = true
		effects.paper_sound()
		begin_dialogue(Dialogue.HOME_NOTE, save_chapter)
		return
	if p.distance_to(region.location(Vector2(region.road_x(225) + 7, 225))) < 4.5:
		begin_dialogue(Dialogue.FIRST_STOP)
		return
	if p.distance_to(region.location(Vector2(region.road_x(-70) + 7, -70))) < 4.5:
		flags["second_stop"] = true
		effects.paper_sound()
		begin_dialogue(Dialogue.NOTE, save_chapter)

func check_luggage() -> void:
	if phase == Phase.LUGGAGE and story_depot.boxes[0].place == 0:
		phase = Phase.TRAVEL
		play_music_once("music_forest", -23.0)
		save_chapter()

func delivered() -> void:
	if phase != Phase.DELIVERY or story_depot.jobs[0] != 2: return
	phase = Phase.RETURN
	effects.paper_sound()
	# The physical depot has already issued one receipt. Dialogue cannot pay again.
	begin_dialogue(Dialogue.RECEIVER, save_chapter)

func show_ending() -> void:
	effects.set_music("music_end", false, -18.0)
	clear_menu("Глава 0\nКонечная остановка")
	var text := Label.new()
	text.text = "Смена завершена.\nПолучено: %d ₽" % story_depot.money
	menu_content.add_child(text)
	button("Продолжить исследование", resume_game)
	button("Выход", get_tree().quit)

func room_bed() -> Vector3:
	return region.location(Region.ROOM + Vector2(-0.55, -1.52), 0.3)

func goal_position() -> Vector3:
	match phase:
		Phase.LUGGAGE: return story_depot.boxes[0].position
		Phase.DELIVERY:
			var parcel := story_depot.boxes[1]
			return parcel.position if parcel.place == -1 and parcel.grips.is_empty() else story_depot.delivery_destination(0)
		Phase.REST: return room_bed()
		_: return region.location(Region.POST)

func update_hud() -> void:
	var target := goal_position()
	var delta := target - courier.position
	var turn := wrapf(atan2(-delta.x, -delta.z) - yaw, -PI, PI)
	var arrow := "↑" if absf(turn) < 0.35 else ("←" if turn > 0 else "→")
	var degrees := fposmod(rad_to_deg(yaw) + 180.0, 360.0)
	var heading: String = ["С", "СВ", "В", "ЮВ", "Ю", "ЮЗ", "З", "СЗ"][roundi(degrees / 45.0) % 8]
	compass.text = "%s  ·  %s  %s  %.0f м" % [heading, arrow, ("ПОСЫЛКА" if story_depot.boxes[1].place == -1 and story_depot.boxes[1].grips.is_empty() else "ЛЕСНАЯ, 4") if phase == Phase.DELIVERY else ("СУМКА" if phase == Phase.LUGGAGE else ("КОМНАТА" if phase == Phase.REST else "ПОЧТА №17")), delta.slide(Vector3.UP).length()]
	var objective := ["", "", "Заберите сумку: E, затем F", "Доберитесь до Лесного", "Получите первое поручение на почте", "Испытательный срок: доставьте посылку", "Верните квитанцию Семенычу", "Отдохните в служебной комнате", "Свободное исследование"]
	notification.text = objective[phase]
	if phase == Phase.LUGGAGE and not flags.has("movement_learned"):
		if courier.position.distance_to(region.location(Region.START)) > 1.6:
			flags["movement_learned"] = true
		else: notification.text = "WASD — движение, мышь — обзор"
	status.visible = courier.load_kg > 0.1 or courier.stamina < 95.0 or absf(courier.lean) > 0.25
	status.text = "Выносливость %.0f %%   •   %.1f кг" % [courier.stamina, courier.load_kg]
	if absf(courier.lean) > 0.25: status.text += "\nРавновесие  " + ("→" if courier.lean > 0 else "←")
	if courier.held >= 0: hint.text = "E — отпустить  •  F — закрепить"
	elif story_depot.nearest(0) >= 0: hint.text = "E — поднять груз"
	elif (phase in [Phase.POST, Phase.TRAVEL, Phase.RETURN]) and region.is_inside_post(courier.position): hint.text = "E — поговорить с Семенычем"
	elif phase == Phase.DELIVERY and courier.position.distance_to(target) < 3.4: hint.text = "E — передать посылку"
	elif phase == Phase.REST and courier.position.distance_to(target) < 2.0: hint.text = "E — завершить смену"
	elif courier.position.distance_to(region.location(Region.DERELICT)) < 3.5: hint.text = "E — прочитать записку"
	elif courier.position.distance_to(region.location(Vector2(region.road_x(225) + 7, 225))) < 4.5 or courier.position.distance_to(region.location(Vector2(region.road_x(-70) + 7, -70))) < 4.5: hint.text = "E — расписание"
	elif phase == Phase.TRAVEL and absf(courier.position.z + 20) < 14: hint.text = "ЛКМ / ПКМ — держать равновесие в воде"
	elif phase == Phase.TRAVEL and courier.position.z > 65 and courier.position.z < 90: hint.text = "Пробел — преодолеть препятствие"
	elif phase == Phase.TRAVEL and courier.position.z > 270: hint.text = "WASD — движение  •  Shift — бег  •  M — маршрут"
	else: hint.text = "M — маршрут   •   Tab — груз   •   I — квитанции"

func _physics_process(dt: float) -> void:
	if cinematic:
		intro(dt)
		return
	if not running:
		if dialogue.visible: update_voice(dt)
		return
	balance_help = assist
	super._physics_process(dt)
	story_depot.update(dt)
	var indoors := is_indoors(courier.position)
	effects.step(dt, courier, region.surface(courier.position), indoors)
	effects.update_world(dt, courier, indoors)
	if phase == Phase.TRAVEL:
		if absf(courier.position.z + 70) < 22 and absf(courier.position.x - region.road_x(courier.position.z)) < 18:
			play_music_once("music_anomaly", -31.0)
		if courier.position.z < -175 and courier.position.z > -235:
			play_music_once("music_view", -18.0)
	for box in story_depot.boxes:
		if box.place == 0: box.visual.global_transform = courier.motion.pack_pose(Depot.OFF[box.slot], box.spec.size.z * 0.5)
		if box.place == -1 and box.position.y < -8:
			box.position = checkpoint + Vector3(0.7, 0.5, 0)
			box.linear_velocity = Vector3.ZERO
	check_luggage()
	if phase == Phase.TRAVEL and courier.is_on_floor():
		for boundary in [[-31.0, "ford"], [-235.0, "village"]]:
			if courier.position.z < boundary[0] and not flags.has(boundary[1]):
				flags[boundary[1]] = true
				save_chapter()
	update_hud()

func is_indoors(p: Vector3) -> bool:
	if region.is_inside_post(p): return true
	var point := Vector2(p.x, p.z)
	for building: Vector2 in [Region.DERELICT, Region.RECEIVER, Region.ROOM]:
		if absf(point.x - building.x) < 1.5 and absf(point.y - building.y) < 2.0: return true
	return false

func play_music_once(name: String, level: float) -> void:
	if flags.has(name): return
	flags[name] = true
	effects.set_music(name, false, level)

func update_voice(dt: float) -> void:
	if not effects.audio_enabled: return
	if dialogue.words.visible_characters >= dialogue.words.text.length() or voice_speaker == "Записка": return
	voice_timer -= dt
	if voice_timer > 0.0 or voice.playing: return
	voice_timer = 0.13 + randf() * 0.16
	var sample: AudioStream = effects.choose_voice(voice_speaker)
	if sample == null: return
	voice.stream = sample
	voice.pitch_scale = effects.voice_pitch(voice_speaker)
	voice.play()

func validate_save(a: Array) -> bool:
	if a.size() != 7 or a[0] != VERSION or not a[1] is int or a[1] < Phase.LUGGAGE or a[1] > Phase.COMPLETE or not a[2] is bool: return false
	if not a[3] is Array or a[3].size() != 14 or not a[3][0] is Transform3D or not a[3][0].is_finite(): return false
	if not a[4] is Array or a[4].size() != 5 or not a[4][1] is Array or a[4][1].size() != 2: return false
	if not a[5] is Dictionary or not a[6] is Vector3 or not a[6].is_finite(): return false
	for item in a[4].slice(3):
		if not item is Array or item.size() != 8 or not item[0] is Transform3D or not item[0].is_finite(): return false
		if item[1] not in [-2, -1, 0] or (item[1] == 0 and (item[2] < 0 or item[2] >= Depot.OFF.size())): return false
	return true

func read_save() -> Array:
	var data := Archive.read(save_file, validate_save)
	if data.is_empty(): data = Archive.read(save_file + ".bak", validate_save)
	return data

func save_chapter() -> void:
	if phase < Phase.LUGGAGE: return
	var state := courier.state()
	if not courier.is_on_floor() or absf(courier.position.z + 20) < 7 or courier.down > 0:
		state[0] = Transform3D(Basis(Vector3.UP, yaw), checkpoint)
	state[1] = Vector3.ZERO
	state[7] = -1
	if not Archive.checkpoint([VERSION, phase, cat, state, story_depot.state(), flags, checkpoint], save_file, validate_save):
		notification.text = "Не удалось сохранить главу"

func load_chapter() -> void:
	var data := read_save()
	if data.is_empty(): return
	effects.in_menu = false
	effects.set_music("")
	phase = data[1]
	cat = data[2]
	courier.set_species(cat)
	courier.motion.depot = story_depot
	courier.apply(data[3], 1.0)
	courier.held = -1
	courier.seat = -1
	for box in story_depot.boxes: box.grips.clear()
	story_depot.apply(data[4], 1.0)
	flags = data[5]
	checkpoint = data[6]
	yaw = courier.rotation.y
	pivot.position = courier.position + Vector3.UP * 1.35
	resume_game()

func _exit_tree() -> void:
	voice.stop()
	voice.stream = null
