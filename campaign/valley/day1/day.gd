extends Node3D

const Lines=preload("res://campaign/valley/day1/lines.gd")
const DEST=["mail","food","workshop"]
const LABELS={"stop":"Остановка","post":"Почта","home":"Домик","garage":"Гараж","mail":"Центральная, 8","food":"Лесная, 14","workshop":"Мастерская","shop":"Магазин","fuel":"АЗС"}
const TASKS={
	"directions":["stop","Спросите дорогу у прохожего","08:00"],
	"hire":["post","Встретьтесь с Валентиной Петровной","08:30"],
	"home":["home","Осмотрите служебный домик","09:00"],
	"garage":["garage","Осмотрите мотоцикл с коляской","09:30"],
	"orders":["post","Заберите заказы на почте","10:00"],
	"report":["post","Сдайте отчёт на почте","17:00"],
	"sleep":["home","Свободный вечер  •  Сон дома","18:00"]}
var save_path="user://valley_day1.cfg"
var v=preload("res://campaign/valley/Valley.tscn").instantiate()
var ride=preload("res://campaign/valley/ride.gd").new()
var rider=ride.rider
var bike=ride.bike
var depot=ride.depot
var shots=preload("shots.gd").new()
var sounds=preload("audio/audio.gd").new()
var dialog=preload("forms.gd").new()
var chart=preload("map.gd").new()
var run=preload("res://campaign/progression/run.gd").new()
var loc={}
var cast={}
var stage="directions"
var selected=0
var sequence=[]
var tag=""
var after_shot=""
var heading=-1.88
var tilt=-.24
var step_time=0.
var hud=CanvasLayer.new()
var instruments=preload("hud.gd").new()
var notice=""
var timeout=0.
var debt=0
var last_safe:Vector3

func _ready():
	v.story_mode=true
	add_child(v)
	v.set_physics_process(false)
	v.set_process_unhandled_input(false)
	v.toggle_chart(false)
	v.hint.hide()
	var stop=v.at_ground(Vector3(1360,0,7016.6))
	loc.stop=v.at_ground(stop+Vector3(6,0,1))
	loc.post=v.at_ground(Vector3(1404,0,7023))
	loc.garage=v.at_ground(Vector3(1415,0,7020))
	var lots={"home":4,"mail":6,"food":12,"workshop":1,"shop":13,"fuel":5}
	for key in lots:
		var lot=v.network.lots[0][lots[key]]
		loc[key]=v.at_ground(v.xyz(lot)+Vector3(.96,0,5.1).rotated(Vector3.UP,lot[2]))
	var models={"stop":"semyonych","post":"zina","mail":"semyonych","food":"zina","workshop":"borya"}
	for key in models:
		var npc=load("res://characters/chapter00/"+models[key]+".tscn").instantiate()
		add_child(npc)
		npc.position=loc[key]
		cast[key]=npc
	add_child(ride)
	ride.setup(loc.garage)
	depot.manual_handoff=true
	for i in 3:
		var b=Parcel.new()
		depot.add_child(b)
		b.build([3,0,2][i])
		b.mass=run.orders[i].kg
		b.spec.kg=b.mass
		b.order=i
		b.locate(-2)
		depot.boxes.append(b)
	add_child(shots)
	shots.setup(v,stop,loc.post,loc.garage,v.xyz(v.network.lots[0][4]))
	add_child(sounds)
	add_child(hud)
	instruments.scene=self
	hud.add_child(instruments)
	hud.add_child(chart)
	chart.configure_route(v,loc,LABELS)
	chart.hide()
	add_child(dialog)
	dialog.chosen.connect(answer)
	var resume=get_tree().get_meta("day1_resume",false)
	get_tree().set_meta("day1_resume",false)
	var restored=resume and restore_shift()
	rider.yaw=heading
	rider.stand_at(last_safe if restored else stop+Vector3.UP*.08)
	rider.motion.old_seat=-1
	rider.motion.seat_mix=0
	rider.animate(.016)
	last_safe=rider.position
	view(true)
	sounds.loop("country")
	if not restored:film("bus","arrival")
	elif run.closed:sunset()
	refresh()

func delivered():
	var done=[]
	for i in 3:
		if run.status(run.orders[i].id)=="delivered":done.append(DEST[i])
	return done

func target():
	return DEST[selected] if stage=="deliver" else TASKS[stage][0]

func film(key,next):
	after_shot=next
	shots.start(key)
	if key in ["bus","bike"]:rider.hide()
	if key=="bus":sounds.loop("bus")
	refresh()

func end_film():
	shots.finish()
	rider.show()
	if after_shot=="arrival":
		shots.park()
		sounds.play_cue("door")
	sounds.loop("country")
	if after_shot!="":talk(after_shot)
	else:refresh()

func talk(key):
	tag=key
	sequence=Lines.scene(key)
	next_line()

func next_line():
	var line=sequence.pop_front()
	if target() in cast and tag not in ["arrival","phone"]:
		var npc=cast[target()]
		var facing=(rider.position-npc.position).slide(Vector3.UP).normalized()
		if facing.is_zero_approx():facing=Vector3.BACK
		npc.rotation.y=atan2(facing.x,facing.z)
		var eye=npc.position+facing.rotated(Vector3.UP,.62)*2.6+Vector3.UP*1.54
		rider.hide()
		v.camera.look_at_from_position(eye,npc.position+Vector3.UP*.79,Vector3.UP)
		v.camera.reset_physics_interpolation()
	for key in cast:cast[key].talking=key==target() and line.speaker!="Курьер" and tag not in ["arrival","phone","home","sleep"]
	dialog.show_line(line.speaker,line.text,line.get("answers",[]),line.get("portrait",""))
	refresh()

func prompt(key,title,body,options=[]):
	tag=key
	dialog.show_form(key,title,body,options)
	refresh()

func answer(index):
	if not sequence.is_empty():
		next_line()
		return
	rider.show()
	for npc in cast.values():npc.talking=false
	match tag:
		"arrival":
			shots.bus.hide()
			view()
			sounds.play_cue("bell")
			talk("phone")
		"phone":checkpoint("directions")
		"directions":checkpoint("hire")
		"hire","questions":talk("q%d"%index if index<4 else "keys")
		"q0","q1","q2","q3":talk("questions")
		"keys":checkpoint("home")
		"home":checkpoint("garage")
		"garage":checkpoint("orders")
		"orders":
			prompt("route","Ведомость  •  День 1","Письма в сумке, обе коробки закреплены в коляске. С какого адреса начнём?",["Центральная, 8   •   0,3 кг   •   80 ₽","Лесная, 14   •   6 кг   •   250 ₽","Мастерская   •   12 кг   •   420 ₽"])
		"route":
			selected=index
			for i in 3:
				if run.accept(run.orders[i].id):pack(i)
			sounds.play_cue("parcel")
			checkpoint("deliver")
		"mail","food","food_damaged","workshop":
			var done=delivered()
			for i in 3:
				if not DEST[i] in done:
					selected=i
					break
			checkpoint("report" if done.size()==3 else "deliver")
		"report","report_damaged":
			var earned=run.settle()
			run.spend(mini(debt,earned))
			checkpoint("sleep")
			var lines=PackedStringArray()
			for order in run.orders:
				lines.append("%s    •    %s\nСохранность %d%%     /     %d из %d ₽"%[order.address,order.title,roundi(run.condition(order.id)*100),run.reward(order.id),order.pay])
			lines.append("Начислено   %d ₽     /     Услуги   %d ₽"%[earned,mini(debt,earned)])
			lines.append("Итого к выплате     %d ₽"%run.balance)
			prompt("receipt","День 1    /    Ведомость закрыта","\n\n".join(lines))
		"receipt":sunset();film("evening","")
		"house":
			match index:
				0:talk("sleep")
				1:
					prompt("radio","Районное радио  •  Вечер","Завтра с утра ясно. Магазин у поворота работает до семи. Водителей просим сбавлять скорость на Лесной.")
				2:
					rider.fatigue=0
					rider.stamina=100
					hint("Вы отдохнули. Телефон заряжен.")
		"sleep":prompt("end","День 1  •  Первая смена","Доставлено 3 из 3. Остаток на руках — %d ₽. Спасибо за работу!"%run.balance,["Вернуться в меню","Остаться в Долине"])
		"end","pause":
			if index==0:
				save_shift()
				get_tree().change_scene_to_file("res://TestGround.tscn")
				return
		"service":
			if index<2:service(index)
		"shop","fuel":
			if index==0:
				if run.spend(35 if tag=="shop" else 60):
					if tag=="shop":
						rider.stamina=100
						rider.fatigue=0
					else:bike.fuel=bike.cfg.tank
					save_shift()
					hint("Силы восстановлены" if tag=="shop" else "Бак заправлен")
				else:hint("Недостаточно денег")
	refresh()

func sunset():
	v.effects.select(1)

func pack(i):
	var b=depot.boxes[i]
	if i==0:b.locate(0,0)
	else:b.locate(2,i-1)
	b.transform=rider.transform if i==0 else bike.transform.translated_local(Sidecar.RACK[i-1])

func near(key,r=4.):
	return rider.position.distance_to(loc[key])<r

func interact():
	if rider.seat>=0:
		hint("Сначала остановитесь и сойдите  •  V")
		return
	if stage=="deliver":
		for i in 3:
			var b=depot.boxes[i]
			if b.place==-1 and rider.position.distance_to(b.position)<3:
				b.locate(0,[0,3,4][i])
				sounds.play_cue("parcel")
				hint("Груз подобран")
				return
		for i in 3:
			if not near(DEST[i]) or run.status(run.orders[i].id)!="accepted":continue
			var b=depot.boxes[i]
			if b.place!=0 and not (b.place==2 and bike.position.distance_to(rider.position)<9):
				hint("Заберите коробку у мотоцикла  •  F" if b.place==2 else "Сначала подберите выпавшую посылку")
				return
			selected=i
			run.deliver(run.orders[i].id,b.condition*.01)
			b.locate(-2)
			sounds.play_cue("parcel")
			talk("food_damaged" if i==1 and b.condition<100 else DEST[i])
			return
	elif near(target()):
		match stage:
			"hire":film("post","hire")
			"sleep":prompt("house","Служебный домик","Свободный вечер. Чем займёмся?",["Лечь спать","Послушать сводку","Отдохнуть и зарядить телефон","Выйти"])
			"garage":film("bike","garage")
			"report":talk("report" if run.pending()==750 else "report_damaged")
			_:
				if stage=="home":sounds.play_cue("door")
				talk(stage)
		return
	if stage=="deliver" and near("post"):
		for i in 3:
			if depot.boxes[i].place==-1:
				pack(i)
				hint("Выпавший груз возвращён в коляску")
				return
	if run.closed and near("shop"):prompt("shop","Магазин","Восстановить силы?",["Купить ужин  •  35 ₽","Назад"])
	elif run.closed and near("fuel") and bike.position.distance_to(loc.fuel)<10:prompt("fuel","Заправка","Заправить полный бак?",["Заправить  •  60 ₽","Назад"])
	else:hint("Подойдите ближе к цели")

func checkpoint(next):
	stage=next
	save_shift()
	refresh()

func save_shift():
	var cfg=ConfigFile.new()
	cfg.set_value("day","stage",stage)
	cfg.set_value("day","ledger",run.snapshot())
	cfg.set_value("day","choice",selected)
	cfg.set_value("day","debt",debt)
	cfg.set_value("day","fuel",bike.fuel)
	cfg.set_value("day","bike",bike.transform)
	cfg.set_value("day","player",rider.position if rider.seat<0 else bike.position-bike.basis.x*2)
	for i in 3:
		var b=depot.boxes[i]
		cfg.set_value("cargo",DEST[i],[b.condition,b.place,b.age])
	if cfg.save(save_path)!=OK:hint("Не удалось сохранить смену")

func restore_shift():
	var cfg=ConfigFile.new()
	if cfg.load(save_path)!=OK:return false
	var next=cfg.get_value("day","stage","")
	if next!="deliver" and not TASKS.has(next):return false
	if not run.restore(cfg.get_value("day","ledger",{})):return false
	stage=next
	selected=clampi(cfg.get_value("day","choice",0),0,2)
	debt=cfg.get_value("day","debt",0)
	bike.transform=cfg.get_value("day","bike",bike.transform)
	bike.fuel=cfg.get_value("day","fuel",bike.cfg.tank)
	last_safe=cfg.get_value("day","player",loc.post)
	for i in 3:
		if run.status(run.orders[i].id)!="accepted":continue
		var data=cfg.get_value("cargo",DEST[i],[100,2,0])
		var b=depot.boxes[i]
		b.condition=data[0]
		b.age=data[2]
		if data[1]==0:b.locate(0,[0,3,4][i])
		else:pack(i)
	return true

func service(index):
	var cost=[30,80][index]
	if run.closed:
		if not run.spend(cost):
			hint("Недостаточно денег")
			return
	else:debt+=cost
	var p=loc.garage if index else v.at_ground(bike.position)
	bike.transform=Transform3D(Basis(Vector3.UP,ride.heading()),p+Vector3.UP*.75)
	bike.angular_velocity=Vector3.ZERO
	bike.linear_velocity=Vector3.ZERO
	bike.last=Vector3.ZERO
	bike.fuel=maxf(bike.fuel,1)
	if index:
		rider.stand_at(p+Vector3.UP*.1+Vector3.LEFT*3)
		for i in 3:
			if depot.boxes[i].place==-1:pack(i)
		view(true)
	hint("Мотоцикл у гаража" if index else "Мотоцикл поставлен на колёса")
	save_shift()

func hint(message):
	notice=message
	timeout=3.

func busy():
	return chart.visible or dialog.is_open() or shots.playing!=""

func refresh():
	bike.freeze=busy() or stage not in ["orders","deliver","report","sleep"]
	for b in depot.boxes:
		if b.place==-1:b.freeze=busy()
	instruments.queue_redraw()
	if chart.visible:chart.update_route(rider.position,bike.position,target(),delivered())

func _unhandled_input(event):
	if dialog.is_open():return
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_RIGHT and not busy():
		heading-=event.relative.x*.006
		tilt=clampf(tilt-event.relative.y*.005,-1.1,.08)
	if not event is InputEventKey or not event.pressed or event.echo:return
	var key=event.physical_keycode
	if shots.playing!="":
		if key in [KEY_SPACE,KEY_ESCAPE]:end_film()
		return
	if key==KEY_M or (chart.visible and key==KEY_ESCAPE):
		chart.visible=not chart.visible
		refresh()
		return
	if stage=="deliver" and key in [KEY_1,KEY_2,KEY_3]:
		if DEST[key-KEY_1] not in delivered():selected=key-KEY_1
		refresh()
		return
	if chart.visible:return
	match key:
		KEY_ESCAPE:prompt("pause","Смена приостановлена","Вернуться в главное меню?",["Сохранить и выйти","Продолжить"])
		KEY_E:interact()
		KEY_SPACE:rider.jump=true
		KEY_V:
			if bike.freeze:hint("Сначала получите ключи и осмотрите транспорт")
			elif rider.seat<0:
				bike.board(rider,0)
				if rider.seat<0:hint("Подойдите к мотоциклу")
				else:sounds.loop("bike")
			elif bike.linear_velocity.length()<2:
				bike.exit_seat(rider)
				if rider.seat<0:sounds.loop("country")
			else:hint("Сначала затормозите  •  Ctrl")
		KEY_F:
			if stage!="deliver" or rider.seat>=0 or rider.position.distance_to(bike.position)>4:return
			var b=depot.boxes[selected]
			if selected!=0 and b.place in [0,2]:
				if b.place==2:b.locate(0,selected+2)
				else:pack(selected)
				sounds.play_cue("parcel")
				hint("Коробка в сумке" if b.place==0 else "Коробка закреплена")
		KEY_TAB:
			if rider.seat>=0:hint("Сойдите с мотоцикла для звонка")
			elif "workshop" in delivered():prompt("service","Дядя Вася","До отчёта удержу из выручки. Потом — наличными.",["Поставить на колёса  •  30 ₽","Эвакуация в гараж  •  80 ₽","Отмена"])
			else:prompt("info","Телефон","На почту требуются курьеры. Обращаться к Валентине Петровне.")

func axis(a,b):
	return int(Input.is_physical_key_pressed(a))-int(Input.is_physical_key_pressed(b))

func view(jump=false):
	v.focus=rider.position+Vector3.UP*(.8 if rider.seat>=0 else 1.35)
	v.heading=heading
	v.pitch=tilt
	v.distance=7 if rider.seat>=0 else 4.65
	v.update_tiles(jump)
	v.update_view()
	var hit=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(v.focus,v.camera.position,1))
	if hit:v.camera.position=hit.position+hit.normal*.16

func _physics_process(dt):
	if shots.playing!="":
		if shots.playing=="bus" and shots.elapsed>13.7:rider.show()
		if shots.advance(dt):end_film()
		return
	if busy():return
	heading+=axis(KEY_LEFT,KEY_RIGHT)*dt*2.5
	if rider.seat>=0:
		ride.advance(dt)
		sounds.set_speed(bike.linear_velocity.length())
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			heading=lerp_angle(heading,ride.heading(),minf(1,dt*5))
	else:
		if not bike.freeze:bike.step(dt)
		rider.yaw=heading
		rider.move=Vector2(axis(KEY_D,KEY_A),axis(KEY_S,KEY_W)).limit_length()
		rider.flags=Courier.ASSIST+int(Input.is_key_pressed(KEY_SHIFT))
		rider.step(dt,depot.field)
		rider.animate(dt)
		step_time-=dt
		if rider.is_on_floor() and rider.velocity.length()>1 and step_time<=0:
			sounds.play_cue("step")
			step_time=clampf(1.68/rider.velocity.length(),.27,.52)
	if not v.dry(rider.position) or rider.position.y< -2:
		if rider.seat>=0:
			var fuel=bike.fuel
			ride.reset_at(last_safe)
			bike.fuel=fuel
		else:rider.stand_at(last_safe)
	elif rider.is_on_floor() or rider.seat>=0:last_safe=v.at_ground(rider.position)+Vector3.UP*.12
	depot.update(dt)
	view()
	for npc in cast.values():
		var offset=rider.position-npc.position
		if offset.length_squared()<225:npc.rotation.y=atan2(offset.x,offset.z)
	timeout-=dt
	instruments.queue_redraw()

