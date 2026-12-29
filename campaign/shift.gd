extends Node

const Ledger = preload("res://campaign/progression/run.gd")
const Lines = preload("res://campaign/dialogue/lines.gd")
const Archive = preload("res://archive.gd")
const HOURS_PER_SECOND := 24.0/2700.0
var run := Ledger.new()
var sites := preload("res://campaign/sites.gd").new()
var dialog := preload("res://campaign/dialogue/panel.gd").new()
var scene
const Arrival = preload("res://campaign/arrival/arrival.gd")
var arrival
var road := preload("res://campaign/road.gd").new()
var clean_record := true
var visits := {}
var visitors := {}
var weather
var camera_rig
var hour := 8.0
var greeted := false
var speech := []
var current := {}
var after := Callable()
var speaker
var clock := Label.new()

func setup(world):
	scene=world
	world.depot.manual_handoff=true
	add_child(sites)
	sites.setup(world)
	Arrival.install_shelter(world)
	road.setup(world)
	add_child(dialog)
	dialog.chosen.connect(_answer)
	world.panel.add_child(clock)
	clock.set_anchors_preset(Control.PRESET_CENTER_TOP)
	clock.position+=Vector2(-195,10)
	clock.add_theme_color_override("font_color",Color("fff2d3"))
	clock.add_theme_stylebox_override("normal",world.Paper.plate(Color("18283ce8")))
	if ResourceLoader.exists("res://campaign/weather/clock.gd"):
		weather=load("res://campaign/weather/clock.gd").new()
		add_child(weather)
		weather.setup(world)
	if ResourceLoader.exists("res://campaign/camera/rig.gd"):
		camera_rig=load("res://campaign/camera/rig.gd").new()
		camera_rig.setup(world)
	prepare()

func prepare():
	road.schedule(run.day)
	road.tracked=false
	var depot:Depot=scene.depot
	scene.selected=-1
	depot.receipts.clear()
	depot.jobs=[0,0]
	depot.money=run.balance
	for i in depot.boxes.size():
		var b:Parcel=depot.boxes[i]
		b.locate(-2)
		b.order=-1
		if i>=run.orders.size():continue
		var o:Dictionary=run.orders[i]
		var kind:=3 if o.fragile else (0 if o.kg<4 else (1 if o.kg<12 else 2))
		if b.kind!=kind:
			depot.remove_child(b)
			b.queue_free()
			b=Parcel.new()
			depot.add_child(b)
			b.build(kind)
			b.locate(-2)
			depot.boxes[i]=b
		b.mass=o.kg
		b.spec.kg=o.kg
		b.spec.title=o.title
		b.spec.expiry=0
		b.spec.top_limit=0.0 if o.fragile else maxf(6,o.kg*2)
		b.condition=100
		b.age=0
		b.shock=0
		b.previous=Vector3.ZERO
		b.order=i
	sites.refresh(run.orders)
	for npc in visitors.values():npc.queue_free()
	visitors.clear()
	var stops={"Мастерская":sites.PLACES["Мастерская"],"Магазин":sites.PLACES["Магазин"],
		"Река":Vector3(14,0,-12),"Улица":Vector3(-3,0,15)}
	for place in stops:
		if Lines.visit(run.day,place).is_empty() and not (place=="Улица" and run.day==2):continue
		var key:String={"Мастерская":"borya","Река":"semyonych","Магазин":"zina","Улица":"semyonych"}[place]
		visitors[place]=sites.actor(key,stops[place]+Vector3(0,0,-1.45))

func arrive():
	arrival=Arrival.new()
	add_child(arrival)
	arrival.setup(scene)
	say(Lines.arrival())

func say(lines:Array,done:=Callable(),actor=null):
	scene.clear_controls()
	speech=lines.duplicate(true)
	after=done
	speaker=actor
	if speaker:speaker.talking=true
	_next()

func _next():
	if speech.is_empty():
		if is_instance_valid(speaker):speaker.talking=false
		speaker=null
		var next:=after
		after=Callable()
		if next.is_valid():next.call()
		return
	current=speech.pop_front()
	dialog.show_line(current.speaker,current.text,current.get("answers",[]),current.portrait)

func _answer(index:int):
	var responses:Array=current.get("responses",[])
	if index>=0 and index<responses.size() and responses[index]!="":
		speech.push_front({"speaker":current.speaker,"portrait":current.portrait,"text":responses[index]})
	_next()

func at_post()->bool:
	return scene.field.can_order(scene.players[0].position)

func greet()->bool:
	if greeted or not at_post():return false
	greeted=true
	scene.menu("")
	say(Lines.morning(run.day,clean_record),scene.menu.bind("Заказы"),sites.hostess)
	return true

func orders_page(p):
	p.line("Испытательный срок  /  День %d"%run.day,20,true)
	if run.closed:
		p.line("Отчёт принят. Отдохните у дома за почтой.")
		p.action(p.ui,"Квитанции",scene.menu.bind("Квитанции"))
		return
	if not at_post():p.line("Принимать заказы и сдавать отчёт можно у почты.",16)
	elif not greeted:
		p.action(p.ui,"Поговорить на почте",greet)
		return
	p.line("K — карта по номерам. R — вручить груз на месте.",15)
	var taken:=0
	for i in run.orders.size():
		var o:Dictionary=run.orders[i]
		var state:=run.status(o.id)
		var status:String={"available":"Взять","accepted":"В пути","delivered":"Сдано"}[state]
		if state!="available":taken+=1
		var label:="%d. %s  •  %s\n%s  ·  %s кг  ·  %d ₽"%[i+1,o.address,status,o.title,str(o.kg),o.pay]
		var item:Button=p.action(p.ui,label,accept.bind(i),at_post() and state=="available")
		item.add_theme_font_size_override("font_size",16)
	if taken>0 and at_post():p.action(p.ui,"Сдать отчёт  •  %d ₽"%run.pending(),confirm)

func accept(i:int):
	if not at_post() or not greeted or i<0 or i>=run.orders.size():return
	if not run.accept(run.orders[i].id):return
	var b:Parcel=scene.depot.boxes[i]
	b.transform=Transform3D(Basis.IDENTITY,Vector3(-1.25+i%3*.94,b.spec.size.y*.5+.04,1.5-floori(i/3.0)*1.2))
	b.locate(-1)
	b.sleeping=false
	scene.note="Груз на площадке возле стойки. E — взять, F — в рюкзак."
	if scene.page=="Заказы":scene.menu("Заказы")

func handoff()->bool:
	var c:Courier=scene.players[0]
	if c.seat>=0 or c.down>0 or dialog.is_open():return false
	for i in run.orders.size():
		var o:Dictionary=run.orders[i]
		if run.closed or run.status(o.id)!="accepted" or c.position.distance_to(sites.positions[i])>3.6:continue
		var b:Parcel=scene.depot.boxes[i]
		if c.held!=i and (o.personal or b.place!=0):
			scene.note="Возьмите в руки: "+o.title
			return false
		var quality:=clampf(b.condition*.01,0,1)
		var amount:=run.deliver(o.id,quality)
		if c.held==i:scene.depot.release(0)
		b.locate(-2)
		scene.depot.receipts.append("%s   •   %s   %d%%   +%d ₽   /   принято"%[o.address,o.title,roundi(quality*100),amount])
		say(Lines.recipient(run.day,o.address,quality,o.perishable and hour>=12),Callable(),sites.actors[i])
		return true
	if visit_nearby():return false
	scene.note="Сверьте адрес и номер на карте. Груз возьмите из коляски."
	return false

func confirm():
	scene.menu("")
	var left:=0
	for o in run.orders:
		if run.status(o.id)=="accepted":left+=1
	var question:="К выплате %d ₽. Закрываем смену?"%run.pending()
	if left:question+=" Без оплаты останется %d. Довезти их после отчёта уже не получится."%left
	dialog.chosen.disconnect(_answer)
	dialog.chosen.connect(_confirm_answer,CONNECT_ONE_SHOT)
	dialog.show_line("Валентина Петровна",question,["Ещё поработаю.","Сдать отчёт."],"zina")

func _confirm_answer(idx:int):
	dialog.chosen.connect(_answer)
	if idx==1:settle()

func settle():
	if run.closed or not at_post():return
	var good:=true
	for o in run.orders:
		if run.status(o.id)!="available" and run.condition(o.id)<.999:good=false
	clean_record=clean_record and good
	run.settle()
	scene.depot.money=run.balance
	scene.save_world()
	say(Lines.evening(run.day,good),scene.menu.bind("Квитанции"),sites.hostess)

func receipt_page(p):
	p.line("День %d  /  %s"%[run.day,"Оплачено" if run.closed else "Предварительный отчёт"],20,true)
	var sum:=0
	for o in run.orders:
		if run.status(o.id)=="available":continue
		var quality:=run.condition(o.id)
		var value:=run.reward(o.id)
		sum+=value
		p.line("%s   •   %s"%( [o.address, "Не доставлено" if quality<0 else "%d%%   ·   %d ₽"%[roundi(100*quality),value]] ),17)
	p.line("Итого   %d ₽"%sum,21,true)
	p.line("Баланс   %d ₽"%run.balance)
	if run.closed:p.line("E у места отдыха за почтой — сон до утра.",16)

func rest():
	var c:Courier=scene.players[0]
	if not run.closed:
		scene.note="Перед сном сдайте отчёт на почте. O — заказы."
		return
	if c.held>=0:scene.depot.release(0)
	if not run.next_day():return
	c.fatigue=0
	c.stamina=100
	visits.clear()
	hour=7
	greeted=false
	prepare()
	scene.save_world()

func advance(dt:float):
	hour+=dt*HOURS_PER_SECOND
	road.step(scene,hour)
	if weather:
		weather.event_day=run.day if hour<24 else -1
		weather.event_start=road.silence_start
		weather.advance(dt,run.day,fmod(hour,24.0))
	if camera_rig:camera_rig.advance(dt)
	clock.visible=scene.page=="" and not scene.photo_mode and not dialog.is_open()
	var hint:="O  Заказы    K  Карта    R  Вручить / говорить"
	if run.closed:hint="E  Отдых у дома за почтой"
	elif not greeted:hint="E  Поговорить на почте"
	clock.text="День %d    %02d:%02d     %s"%[run.day,int(hour)%24,int(hour*60)%60,hint]
	for i in run.orders.size():
		var o:Dictionary=run.orders[i]
		if o.perishable and hour>=12 and run.status(o.id)=="accepted":
			var b:Parcel=scene.depot.boxes[i]
			b.condition=maxf(0,b.condition-dt*.045)

func save_game()->bool:
	var data:Array=scene.state()
	data.append({"run":run.snapshot(),"hour":hour,"greeted":greeted,"cat":scene.is_cat,
		"seed":road.layout_seed,"clean":clean_record,"visits":visits.duplicate()})
	return Archive.checkpoint(data,scene.save_path,true)

func load_game()->Array:
	for path in [scene.save_path,scene.save_path+".bak"]:
		var a:=Archive.read(path,true)
		if a.is_empty() or not a[4] is Dictionary:continue
		var meta:Dictionary=a[4]
		if not meta.get("run") is Dictionary or not meta.get("hour") is float or not is_finite(meta.hour):continue
		var restored:=Ledger.new()
		if not restored.restore(meta.run) or restored.balance!=a[2][0]:continue
		if is_instance_valid(arrival):arrival.queue_free()
		road.layout_seed=meta.get("seed",1)
		road.scheduled_day=0
		clean_record=meta.get("clean",true)
		visits=meta.get("visits",{})
		run=restored
		hour=meta.hour
		greeted=meta.greeted
		if scene.is_cat!=meta.cat:
			scene.is_cat=meta.cat
			scene.players[0].set_species(meta.cat)
			scene.players[0].motion.depot=scene.depot
			scene.players[0].motion.bike=scene.bike
			scene.players[0].motion.role=0
		prepare()
		return a
	return []

func visit_nearby()->bool:
	var p:Vector3=scene.players[0].position
	for key in visitors:
		var npc:Node3D=visitors[key]
		if p.distance_to(npc.position)>3.6:continue
		var place:String=key
		if place=="Улица" and run.day==2 and hour>=21:place="Сияние"
		if place=="Улица" and run.day==5 and hour>=21:place="Возвращение"
		if place=="Магазин" and run.day==3 and hour<17:continue
		if visits.has(place):continue
		var lines:=Lines.visit(run.day,place)
		if lines.is_empty():continue
		visits[place]=true
		say(lines,Callable(),npc)
		return true
	return false
