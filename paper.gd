extends Control
# Postal forms share one theme and one scroll area. All text and actions are live.
const INK:=Color("182e48")
const RED:=Color("973827")
const CREAM:=Color("ffebc7")
const PARCHMENT:=Color("f8e4c5")
const GOLD:=Color("efb14a")
const SUPPLIES:=["Кофе","Энергетик","Батончик","Протеин"]
const Art=preload("res://ui/art.gd")
const Gauges=preload("res://ui/gauges.gd")
const District=preload("res://ui/district.gd")
var scene
var card:=PanelContainer.new()
var scroll:=ScrollContainer.new()
var ui:VBoxContainer
var footer:=HBoxContainer.new()
var art:=Art.new()
var gauges:=Gauges.new()
var map:=District.new()
var page:=""
var history:Array[String]=[]
var player_name:="Рыжик"
var species:=1
var order_id:=0
var product:=0
var radio_channel:=3
var battery:=[100,100]
var message:=""
var spread:=0
var notes_path:="user://postal-notes.txt"
var notes:Array[String]=["",""]
var notes_dirty:=false
var snapshot:Array=[]
var first:Control
var paper_width:=454.0
var hint:=""
var note_timer:=0.0
var last_call:=-180

static func plate(fill:Color,edge:Color=Color.TRANSPARENT,x:=12,y:=7)->StyleBoxFlat:
	var box:=StyleBoxFlat.new()
	box.bg_color=fill
	box.content_margin_left=x
	box.content_margin_right=x
	box.content_margin_top=y
	box.content_margin_bottom=y
	box.border_color=edge
	box.border_width_bottom=1
	return box

static func style()->Theme:
	var t:=Theme.new()
	var face:=SystemFont.new()
	face.font_names=PackedStringArray(["Bahnschrift","Arial Narrow","DejaVu Sans"])
	face.font_weight=600
	face.font_stretch=85
	t.default_font=face
	t.default_font_size=22
	for k in ["Label","LineEdit","Button","TextEdit"]:
		t.set_color("font_color",k,INK)
	for k in ["LineEdit","TextEdit"]:
		t.set_color("caret_color",k,INK)
		t.set_color("font_placeholder_color",k,Color("70634f"))
		t.set_stylebox("normal",k,plate(Color("fff0d4bb"),INK))
		t.set_stylebox("focus",k,plate(Color("fff0d466"),RED))
	t.set_stylebox("normal","Button",plate(Color.TRANSPARENT,Color("25344670")))
	t.set_stylebox("disabled","Button",plate(Color.TRANSPARENT,Color("25344650")))
	t.set_color("font_disabled_color","Button",Color("6c6253"))
	t.set_color("font_focus_color","Button",CREAM)
	for k in ["hover","pressed","focus"]:
		var active:=plate(RED,INK)
		active.border_width_left=4
		active.border_color=GOLD
		t.set_stylebox(k,"Button",active)
		t.set_color("font_"+k+"_color","Button",CREAM)
	return t

static func setup(panel:CanvasLayer,body:VBoxContainer,hud:Label)->PanelContainer:
	var screen=load("res://paper.gd").new()
	panel.add_child(screen)
	screen.init_layout(panel.get_parent(),body,hud)
	return screen.card

func init_layout(owner_scene,body:VBoxContainer,hud:Label)->void:
	scene=owner_scene
	notes_path=scene.get_meta("notes_path",notes_path)
	ui=body
	theme=style()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for child in [art,gauges,card,footer]:add_child(child)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gauges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gauges.scene=scene
	card.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	card.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	scroll.add_child(ui)
	ui.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	ui.add_theme_constant_override("separation",6)
	footer.alignment=BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation",28)
	add_child(hud)
	hud.position=Vector2(24,12)
	hud.add_theme_stylebox_override("normal",plate(Color("17283ee8"),GOLD))
	hud.add_theme_color_override("font_color",CREAM)
	hud.add_theme_font_size_override("font_size",16)
	add_child(map)
	map.hide()
	resized.connect(layout)
	if DisplayServer.get_name()!="headless" or scene.has_meta("notes_path"):
		var file:=FileAccess.open(notes_path,FileAccess.READ) if FileAccess.file_exists(notes_path) else null
		if file:
			var data=JSON.parse_string(file.get_as_text())
			if data is Array and data.size()>=2 and data.size()%2==0:
				for i in data.size():
					if i>=notes.size():notes.append("")
					notes[i]=str(data[i])

func layout()->void:
	if not is_inside_tree():return
	var h:=size.y-52
	paper_width=clampf(size.x*.36,448,520)
	var r:=Rect2(32,90,paper_width-56,h-120)
	match page:
		"Главная":r=Rect2(size.x*.052,size.y*.343,size.x*.252,size.y*.56)
		"Квитанции":r=Rect2(size.x*.5-272,100,544,h-204)
		"Блокнот":r=Rect2(size.x*.145,95,size.x*.71,h-156)
		"Карта":
			r=Rect2(0,0,1,1)
			map.position=Vector2(size.x*.105,30)
			map.size=Vector2(size.x*.79,h-60)
		"Связь":r=Rect2(24,100,paper_width-48,h-128)
	card.position=r.position
	card.size=r.size
	footer.position=Vector2(0,h+3)
	footer.size=Vector2(size.x,46)
	art.configure(page,paper_width,order_id,scene.depot.ADDRESS[order_id],product)
	gauges.queue_redraw()

func action(parent:Control,title:String,cb:Callable,enabled:=true)->Button:
	var b:=Button.new()
	parent.add_child(b)
	b.text=title
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.disabled=not enabled
	if enabled:
		b.pressed.connect(cb)
		if first==null:first=b
	return b

func line(title:String,sz:=18,red:=false,parent:Control=ui)->Label:
	var l:=Label.new()
	parent.add_child(l)
	l.text=title
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",RED if red else INK)
	return l

func row()->HBoxContainer:
	var r:=HBoxContainer.new()
	ui.add_child(r)
	r.add_theme_constant_override("separation",9)
	return r

func link(title:String,target:String,parent:Control=ui)->Button:
	return action(parent,title,navigate.bind(target))

func foot(title:String,cb:Callable)->void:
	var b:=action(footer,title,cb)
	b.autowrap_mode=TextServer.AUTOWRAP_OFF
	b.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	b.add_theme_color_override("font_color",CREAM)
	b.add_theme_font_size_override("font_size",18)

func navigate(target:String)->void:
	if history.has(target):history.resize(history.find(target))
	elif page!=target and page!="":history.append(page)
	scene.menu(target)

func back()->void:
	if page=="Ведомость" and scene.selected>=0:
		scene.selected=-1
		scene.menu(page)
		return
	if history.size():scene.menu(history.pop_back())
	else:scene.menu("" if scene.active else "Главная")

func _input(event:InputEvent)->void:
	if page=="" or page=="Главная":return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()
		return
	if not event is InputEventKey or not event.pressed or event.echo:return
	var focused:=get_viewport().gui_get_focus_owner()
	if focused is TextEdit or focused is LineEdit:return
	match page:
		"Ведомость":
			match event.physical_keycode:
				KEY_R:scene.orbit+=PI/4
				KEY_F:arrange(KEY_F)
				_:return
		"Блокнот":
			if event.physical_keycode==KEY_Q:turn_page(-2)
			elif event.physical_keycode==KEY_E:turn_page(2)
			else:return
		_:return
	get_viewport().set_input_as_handled()

func signature()->Array:
	var d:Depot=scene.depot
	var c:Courier=scene.players[scene.local]
	match page:
		"Ведомость":
			var v:=[c.held,roundi(c.load_kg),scene.bike.occupied(2),c.position.distance_to(scene.bike.position)<3.3]
			for b in d.boxes:v.append(Vector2i(b.place,b.slot))
			return v
		"Квитанции","Заказы":return [d.jobs.duplicate(),d.receipts.size(),d.money,scene.field.can_order(c.position)]
		"Снабжение","Экипировка":return [d.money,c.gear,c.supplies]
	return []

func update_hud(dt:float)->void:
	if page!="":
		if page=="Ведомость" and scene.selected>=0:gauges.queue_redraw()
		if snapshot!=signature():open_page(page)
		return
	if scene.note!=hint:
		hint=scene.note
		note_timer=5.0
	note_timer=maxf(0,note_timer-dt)
	scene.hud.visible=note_timer>0 and hint!=""
	scene.hud.text=hint
	gauges.queue_redraw()

func open_page(which:String)->void:
	if page in ["Ведомость","Экипировка"] and which!=page:
		scene.selected=-1
	if page=="Блокнот" and which!=page:save_notes()
	if which=="Ведомость" and page!=which:scene.orbit=scene.yaw+.4
	if which=="Экипировка" and page!=which:scene.orbit=scene.yaw+PI-.35
	page=which
	scene.page=page
	if page!="":scene.clear_controls()
	scene.hud.hide()
	if page in ["","Главная"]:history.clear()
	for list in [ui,footer]:
		for n in list.get_children():
			list.remove_child(n)
			if n!=scene.ip:n.queue_free()
	visible=true
	card.visible=page not in ["","Карта"]
	footer.visible=page not in ["","Главная"]
	map.visible=page=="Карта"
	if map.visible and scene.campaign:map.campaign=scene.campaign
	art.visible=page!=""
	gauges.visible=page=="" or (page=="Ведомость" and scene.selected>=0)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if page=="" else Input.MOUSE_MODE_VISIBLE
	first=null
	scroll.scroll_vertical=0
	if page=="":return
	art.channel=radio_channel
	art.phone_charge=battery[0]
	art.radio_charge=battery[1]
	snapshot=signature()
	layout()
	var d:Depot=scene.depot
	var c:Courier=scene.players[scene.local]
	match page:
		"Главная":home()
		"Долина":
			action(ui,"День 1",scene.open_day.bind(false))
			if FileAccess.file_exists("user://valley_day1.cfg"):
				action(ui,"Продолжить",scene.open_day.bind(true))
			action(ui,"Свободный осмотр",scene.open_valley)
		"Новая игра":
			link("Долина","Долина")
			link("Один курьер","Личное дело")
			action(ui,"Вдвоём на одной клавиатуре",scene.play.bind("duo"))
			action(ui,"Создать сетевую смену",scene.play.bind("host"))
			line("E у стойки открывает заказы. У коробки нажмите E, затем F, чтобы убрать её в рюкзак.",17)
		"Присоединиться":
			line("Адрес хоста     /     UDP 24580")
			ui.add_child(scene.ip)
			if scene.ip.text=="":scene.ip.text="127.0.0.1"
			action(ui,"Подключиться",scene.play.bind("client"))
		"Личное дело":editor()
		"Заказы":orders(d,c)
		"Ведомость":manifest(d,c)
		"Экипировка":equipment(c)
		"Квитанции":receipt(d)
		"Снабжение":shop(d,c)
		"Блокнот":notebook()
		"Связь":radio(c)
		"Карта":
			first=map
			foot("− / +    Масштаб",map.zoom.bind(1))
			foot("ЛКМ    Метка",map.mark_center)
			foot("Стереть метки",map.erase)
		"Управление":controls()
		"Пауза":pause_menu()
	if page!="Главная":foot("Esc    Назад",back)
	if first:focus_current.call_deferred()

func focus_current()->void:
	if is_instance_valid(first) and first.is_visible_in_tree() and not (first is Button and first.disabled):first.grab_focus()

func home()->void:
	var items:=[]
	if FileAccess.file_exists(scene.STORY_PATH) or FileAccess.file_exists(scene.STORY_PATH+".bak"):
		items.append(action(ui,"Продолжить историю",scene.start_story.bind(true)))
	if FileAccess.file_exists(scene.save_path) or FileAccess.file_exists(scene.save_path+".bak"):
		items.append(action(ui,"Продолжить",resume_shift))
	items.append(link("Новая игра","Новая игра"))
	items.append(link("Долина","Долина"))
	items.append(link("Присоединиться","Присоединиться"))
	items.append(link("Настройки","Управление"))
	items.append(action(ui,"Выйти",get_tree().quit))
	for b:Button in items:
		b.add_theme_font_size_override("font_size",27)
		b.add_theme_color_override("font_color",CREAM)
		b.add_theme_stylebox_override("normal",plate(Color.TRANSPARENT,Color.TRANSPARENT,18,8))
		b.add_theme_stylebox_override("focus",plate(RED,GOLD,18,8))
		b.add_theme_stylebox_override("hover",plate(RED,GOLD,18,8))

func resume_shift()->void:
	scene.play("solo")
	scene.load_world()

func pause_menu()->void:
	if scene.smoke=="" and not scene.duo and scene.multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		line("Курьер     /     "+player_name,18,true)
	action(ui,"Продолжить",scene.menu.bind(""))
	for pair in [["Ведомость","Экипировка"],["Заказы","Квитанции"],["Карта","Блокнот"],["Связь","Снабжение"]]:
		var pair_row:=row()
		for target in pair:link(target,target,pair_row)
	link("Управление","Управление")
	if scene.local==0:
		var r:=row()
		action(r,"Сохранить",checkpoint.bind(false))
		action(r,"Восстановить",checkpoint.bind(true))
	action(ui,"Завершить смену",scene.stop)
	if scene.note:line(scene.note,16,true)

func checkpoint(restore:bool)->void:
	if restore:scene.load_world()
	else:scene.save_world()
	open_page(page)

func controls()->void:
	action(ui,"Чувствительность   × %.1f"%(scene.sensitivity/.003),sensitivity_change)
	var method_name:=RenderingServer.get_current_rendering_method()
	var driver:=RenderingServer.get_current_rendering_driver_name()
	line("Графика    /    "+driver+"   •   "+method_name,17,true)
	if not scene.active:
		var render_row:=row()
		var selector:=OptionButton.new()
		render_row.add_child(selector)
		selector.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		for option in scene.renderer_options():
			selector.add_item(option[0])
			if method_name==option[1] and driver==option[2]:
				selector.select(selector.item_count-1)
		action(render_row,"Перезапустить",func():scene.switch_renderer(selector.selected))
	action(ui,"Качество    •    "+["Низкое","Среднее","Высокое","Максимальное"][scene.graphics_quality],graphics_change)
	action(ui,"Масштаб рендера    •    %d %%"%roundi(scene.render_scale*100),scale_change)
	action(ui,"Пиксельный фильтр    •    "+scene.PixelFilter.LABELS[scene.filter_index],filter_change)
	action(ui,"Поле зрения    •    %d°"%scene.gameplay_fov,fov_change)
	action(ui,"Помощь с балансом    •    "+("Вкл" if scene.balance_assist else "Выкл"),toggle_balance)
	line("Движение",19,true)
	line("WASD   Идти     Shift   Бег     Пробел   Прыжок",17)
	line("Мышь   Обзор     Ctrl   Шаг / тормоз",17)
	line("Баланс     ЛКМ   Влево     ПКМ   Вправо",17)
	line("Взаимодействие",19,true)
	for k in ["E   Взять / отпустить, сесть / выйти, открыть заказы",
		"F   Уложить груз или толкнуть     S + F   Потянуть к себе",
		"F   Сменить хват доски или холодильника",
		"Удерживать E   Поднять напарника     E   Поставить",
		"Ctrl + E   Сесть в коляску     F   Загрузить / выгрузить",
		"G   Снять     X   Поворот     T   Бросок     Tab   Груз",
		"O   Заказы     I   Квитанции     K   Карта     N   Блокнот",
		"F2   Снабжение     L   Связь в соло и сети     Esc   Пауза",
		"F4   Плечо     F5   Фоторежим    F9   Снимок"]:
		line(k,17)

	line("Второй курьер на одной клавиатуре",19,true)
	line("Стрелки   Ход   J/L   Поворот   Q/R   Баланс   P   Прыжок",17)
	line("Enter   Как E     Точка   Как F     ↓ + точка   Тянуть",17)

func toggle_balance()->void:
	scene.balance_assist=not scene.balance_assist
	scene.save_settings()
	open_page(page)

func sensitivity_change()->void:
	scene.sensitivity=.0015 if scene.sensitivity>=.006 else scene.sensitivity+.0015
	scene.save_settings()
	open_page(page)
func graphics_change()->void:
	scene.graphics_quality=(scene.graphics_quality+1)%4
	scene.apply_graphics()
	scene.save_settings()
	open_page(page)

func filter_change()->void:
	scene.filter_index=(scene.filter_index+1)%scene.PixelFilter.LABELS.size()
	scene.pixel_filter.configure(scene.filter_index if scene.active else 0)
	scene.save_settings()
	open_page(page)

func scale_change()->void:
	scene.render_scale=.65 if scene.render_scale>=1.0 else minf(1.0,scene.render_scale+.175)
	scene.apply_graphics()
	scene.save_settings()
	open_page(page)

func fov_change()->void:
	scene.gameplay_fov=60.0 if scene.gameplay_fov>=84.0 else scene.gameplay_fov+8.0
	if scene.active:scene.cam.fov=scene.gameplay_fov
	scene.save_settings()
	open_page(page)

func editor()->void:
	var name_edit:=LineEdit.new()
	ui.add_child(name_edit)
	name_edit.text=player_name
	name_edit.max_length=24
	name_edit.placeholder_text="Имя курьера"
	name_edit.text_changed.connect(func(v:String):player_name=v)
	line("Вид    /    "+["Кот","Лиса","Волк","Заяц","Енот","Фенек"][species],20)
	for y in 2:
		var r:=row()
		for x in 3:
			var idx:=3*y+x
			var b:=action(r,"",pick.bind(idx),idx<2)
			b.icon=art.region("02_editor",Rect2(64+x*174,234+y*168,160,152))
			b.expand_icon=true
			b.custom_minimum_size.y=105
			b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
			if idx==species:
				first=b
				b.add_theme_stylebox_override("normal",plate(RED))
			if idx>=2:b.modulate=Color(1,1,1,.48)
	line("Для смены доступны кот и лиса.",16)
	action(ui,"Испытательный срок   •   История",scene.start_story.bind(false))
	action(ui,"Свободная смена",scene.play.bind("solo"))

func pick(i:int)->void:
	species=i
	scene.select_species(i==0)
	if player_name in ["Рыжик","Дымок"]:player_name="Дымок" if i==0 else "Рыжик"
	open_page(page)

func orders(d:Depot,c:Courier)->void:
	if scene.campaign:
		scene.campaign.orders_page(self)
		return
	for i in 2:
		var a:Parcel=d.boxes[10+i*2]
		var b:Parcel=d.boxes[11+i*2]
		var status:String=["К выдаче","В пути","Доставлено","Отменено"][d.jobs[i]]
		var item:=action(ui,"№ %04d     %s\n%s    •    %d кг    •    до %d ₽"%[i+1,d.ADDRESS[i],status,a.mass+b.mass,600+i*400],select_order.bind(i))
		item.custom_minimum_size.y=92
		if i==order_id:
			first=item
			item.add_theme_stylebox_override("normal",plate(RED,INK))
			item.add_theme_color_override("font_color",CREAM)
	line("СОСТАВ ЗАКАЗА",17,true)
	for i in 2:
		var b:Parcel=d.boxes[10+order_id*2+i]
		line("%s    /    %d кг    %s"%[b.spec.title,b.mass,"Хрупкое" if b.spec.fragile else ""],20)
		if b.spec.expiry>0:line("Срок %d с"%maxf(0,b.spec.expiry-b.age),16,true)
	if d.jobs[order_id]==0:
		if scene.field.can_order(c.position):action(ui,"Принять заказ",order_action.bind(KEY_1+order_id))
		else:line("Подойдите к стойке или войдите на почту.",17,true)
	elif d.jobs[order_id]==1:action(ui,"Отказаться от остатка",order_action.bind(800+order_id))
	foot("Карта",navigate.bind("Карта"))
	foot("Квитанции",navigate.bind("Квитанции"))

func select_order(idx:int)->void:
	order_id=idx
	open_page(page)

func order_action(k:int)->void:
	scene.act(k)
	scene.menu("")

func tabs()->void:
	var r:=row()
	for title in ["Ведомость","Экипировка","Карта"]:
		var b:=link({"Ведомость":"Груз","Экипировка":"Снаряжение","Карта":"Карта"}[title],title,r)
		b.add_theme_font_size_override("font_size",16)
		b.alignment=HORIZONTAL_ALIGNMENT_CENTER
		if title=="Экипировка":b.size_flags_stretch_ratio=1.6
		if title==page:
			if first==b:first=null
			b.focus_mode=Control.FOCUS_NONE
			b.disabled=true
			b.add_theme_color_override("font_disabled_color",RED)
			b.add_theme_stylebox_override("disabled",plate(Color.TRANSPARENT,RED))

	first=null

func manifest(d:Depot,c:Courier)->void:
	tabs()
	var selected:int=scene.selected
	var count:=0
	var after:=c.load_kg
	for k in d.boxes.size():
		var b:=d.boxes[k]
		if b.place!=scene.local and c.held!=k:continue
		count+=1
		var slot:String=d.SLOTS[b.slot] if b.place==scene.local else "Захват"
		var address:String="Склад"
		if b.order>=0:address=scene.campaign.run.orders[b.order].address if scene.campaign else d.ADDRESS[b.order]
		var item:=action(ui,"%s   /   %d кг\n%s   •   %s"%[address,b.mass,b.spec.title,slot],choose.bind(k))
		if k!=selected:continue
		first=item
		item.add_theme_stylebox_override("normal",plate(RED))
		item.add_theme_color_override("font_color",CREAM)
		if b.kind>=8:
			line("Крупный груз переносится в руках.")
			continue
		after=maxf(0,c.load_kg-b.mass)
		line("Переложить     /     %.0f → %.0f кг"%[c.load_kg,after],19,true)
		var space:=0
		for box in d.boxes:
			if box.place==2:space+=1
		if scene.bike.occupied(2):line("В коляске пассажир. Выберите другое место.",17,true)
		elif space>=3:line("Коляска заполнена.",17,true)
		elif c.position.distance_to(scene.bike.position)>=3.3:line("Подойдите к коляске для погрузки.",17)
		else:action(ui,"В коляску",arrange.bind(900+k))
		if b.place==scene.local:action(ui,"Снять на землю",arrange.bind(1011+12*k))
		line("На курьере    /    %.0f кг"%c.load_kg,18)
		var grid:=GridContainer.new()
		grid.columns=2
		ui.add_child(grid)
		for slot_id in d.SLOTS.size():
			if d.permitted(b,scene.local,slot_id):action(grid,d.SLOTS[slot_id],arrange.bind(1000+12*k+slot_id))
	if count==0:line("Нет груза. Возьмите посылку у стойки или подберите её на полигоне.",19)
	line("НАГРУЗКА     %.1f из 45 кг"%c.load_kg,22,c.load_kg>45)
	var bar:=ProgressBar.new()
	ui.add_child(bar)
	bar.show_percentage=false
	bar.max_value=Courier.CAPACITY
	bar.value=c.load_kg
	bar.custom_minimum_size.y=14
	bar.add_theme_stylebox_override("background",plate(Color("e1caaa"),INK,0,0))
	bar.add_theme_stylebox_override("fill",plate(RED if c.load_kg>Courier.CAPACITY else INK,INK,0,0))
	if c.load_kg>0:
		var cm:Vector3=c.moment/c.load_kg
		line("Центр груза     /     высота %.2f м     /     %s"%[cm.y,"по центру" if absf(cm.x)<.04 else "%d см %s"%[roundi(absf(cm.x)*100),"вправо" if cm.x>0 else "влево"]],16)
		if c.load_kg>Courier.CAPACITY:line("Перегруз • сбавьте шаг или разделите груз",16,true)
	if scene.note:line(scene.note,16,true)
	link("Заказы","Заказы")
	foot("F    Автоукладка",arrange.bind(KEY_F))
	foot("R    Повернуть",rotate_preview)

func rotate_preview()->void:
	scene.orbit+=PI/4

func choose(idx:int)->void:
	scene.selected=idx if scene.selected!=idx else -1
	open_page(page)

func arrange(key:int)->void:
	scene.act(key)
	scene.selected=-1
	open_page(page)

func equipment(c:Courier)->void:
	tabs()
	line("ОБУВЬ",17,true)
	var boots:=action(ui,"Болотные сапоги" if c.gear else "Ботинки",scene.act.bind(810))
	boots.custom_minimum_size.y=76
	boots.icon=art.region("04_equipment",Rect2(67,663,138,92)) if c.gear else null
	boots.expand_icon=true
	line("Лучше сцепление на скользкой дороге." if c.gear else "Обычное сцепление. Нажмите для смены обуви.",17)
	line("ПРИПАСЫ",17,true)
	for i in 4:
		if c.supplies&(1<<i):action(ui,SUPPLIES[i]+"    •    Использовать",scene.act.bind(811+i))
	foot("Повернуть",rotate_preview)
	foot("Снабжение",navigate.bind("Снабжение"))
	foot("Связь",navigate.bind("Связь"))

func shop(d:Depot,c:Courier)->void:
	for i in 4:
		var owned:bool=bool(c.supplies&(1<<i))
		var item:=action(ui,"%s     /     %d ₽   %s"%[SUPPLIES[i],scene.SHOP_PRICES[i]," • В сумке" if owned else ""],select_product.bind(i))
		item.custom_minimum_size.y=66
		if product==i:first=item
	var price:int=scene.SHOP_PRICES[product]
	line("Общий бюджет     %d ₽"%d.money,22)
	if c.supplies&(1<<product):line("Уже в сумке",19,true)
	elif d.money<price:line("Не хватает %d ₽"%(price-d.money),19,true)
	else:
		line("После покупки     %d ₽"%(d.money-price),21,true)
		action(ui,"Купить    /    "+SUPPLIES[product],scene.act.bind(820+product))
	foot("Снаряжение",navigate.bind("Экипировка"))

func select_product(i:int)->void:
	product=i
	open_page(page)

func receipt(d:Depot)->void:
	if scene.campaign:
		scene.campaign.receipt_page(self)
		return
	var total:=0
	var count:=d.receipts.size()
	table_row("Адрес и груз","Сохранность","Выплата")
	for record:String in d.receipts:
		# Read only host-issued receipts, never estimate payment from live box condition.
		var pieces:=record.split("   ")
		if pieces.size()<6:
			line(record)
			continue
		var paid:=pieces[4].get_slice(" ₽",0).to_int()
		total+=paid
		table_row(pieces[0]+"   •   "+pieces[2],pieces[3],"%d ₽"%paid)
	for b in d.boxes:
		if b.order>=0 and b.place!=-2 and d.jobs[b.order] in [1,3]:
			count+=1
			table_row(d.ADDRESS[b.order]+"   •   "+b.spec.title,"Не доставлено","—",true)
	if count==0:line("В этой смене ещё нет заказов.",19,true)
	line("Доставлено     %d из %d"%[d.receipts.size(),count],24)
	var total_label:=line("НАЧИСЛЕНО       %d ₽"%total,32)
	total_label.add_theme_color_override("font_color",CREAM)
	total_label.add_theme_stylebox_override("normal",plate(RED))
	line("Общий бюджет     %d ₽"%d.money,18)
	foot("Заказы",navigate.bind("Заказы"))

func table_row(a:String,b:String,c:String,red:=false)->void:
	var r:=row()
	r.custom_minimum_size.y=42
	line(a,21,red,r).size_flags_stretch_ratio=2.5
	line(b,19,red,r).size_flags_stretch_ratio=1.6
	line(c,21,red,r).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var rule:=ColorRect.new()
	rule.color=Color("19315066")
	rule.custom_minimum_size.y=1
	ui.add_child(rule)

func notebook()->void:
	var r:=row()
	r.add_theme_constant_override("separation",80)
	for i in 2:
		var edit:=TextEdit.new()
		r.add_child(edit)
		edit.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		edit.custom_minimum_size.y=size.y-260
		edit.text=notes[spread+i]
		edit.placeholder_text="Запись на странице %d"%(spread+i+1)
		edit.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
		edit.add_theme_font_size_override("font_size",23)
		edit.add_theme_constant_override("line_spacing",10)
		var script_font:=SystemFont.new()
		script_font.font_names=PackedStringArray(["Segoe Print","Georgia"])
		edit.add_theme_font_override("font",script_font)
		edit.text_changed.connect(store_text.bind(edit,spread+i))
		if i==0:first=edit
	foot("Назад",turn_page.bind(-2))
	foot("Страницы %d – %d"%[spread+1,spread+2],first.grab_focus)
	foot("Вперёд",turn_page.bind(2))

func store_text(control:TextEdit,idx:int)->void:
	notes[idx]=control.text
	notes_dirty=true

func turn_page(dir:int)->void:
	spread=maxi(0,spread+dir)
	if spread>=notes.size():notes.append_array(["",""])
	open_page(page)

func save_notes()->void:
	if not notes_dirty:return
	if DisplayServer.get_name()=="headless" and not scene.has_meta("notes_path"):return
	var file:=FileAccess.open(notes_path,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(notes))
		notes_dirty=false
	else:scene.note="Не удалось сохранить блокнот"

func radio(c:Courier)->void:
	var signal_ok:bool=c.position.distance_to(Vector3(-3,0,2))<=30
	line("ТЕЛЕФОН    /    %d%%"%battery[0],22)
	line("Сеть доступна" if signal_ok else "Нет сети",17,not signal_ok)
	action(ui,"Вызвать напарника",call_peer.bind(0),signal_ok and battery[0]>=2)
	link("Почта    /    Заказы","Заказы")
	line("РАЦИЯ    /    %d%%"%battery[1],22)
	action(ui,"Канал    %02d"%radio_channel,change_channel)
	action(ui,"Подать сигнал",call_peer.bind(1),battery[1]>=2)
	line(message,17,true)

func change_channel()->void:
	radio_channel=radio_channel%8+1
	open_page(page)

func call_peer(device:int)->void:
	if scene.tick-last_call<180:message="Подождите три секунды между вызовами."
	elif not scene.players[1-scene.local].visible:message="Напарник не в смене."
	elif device==0 and (scene.players[scene.local].position.distance_to(Vector3(-3,0,2))>30 or scene.players[1-scene.local].position.distance_to(Vector3(-3,0,2))>30):message="Нет сети."
	elif battery[device]>=2:
		last_call=scene.tick
		battery[device]-=2
		scene.act(826-device)
		message="Вызов напарника…"
	open_page(page)
