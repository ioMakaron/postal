extends "res://ui/gauges.gd"
## Same dials, stamina bars and contextual keys as the proving ground.
const Paper=preload("res://paper.gd")
const VERBS={"directions":"Спросить дорогу","hire":"Поздороваться","home":"Войти","garage":"Осмотреть","orders":"Получить заказы","report":"Сдать отчёт","sleep":"Войти домой"}

func _ready()->void:
	super()
	theme=Paper.style()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _draw()->void:
	if not scene:return
	var keys:Array[Array]=[]
	if scene.shots.playing!="":
		keys.append(["Пробел","Пропустить"])
		draw_keys(keys)
		return
	if scene.busy():return
	var c:Courier=scene.rider
	var b:Sidecar=scene.bike
	draw_instruments(c,b,scene.depot,0,scene.run.balance)
	var key:String=scene.target()
	var point:Vector3=scene.loc[key]
	var delivery:bool=scene.stage=="deliver"
	var task:Array=scene.TASKS.get(scene.stage,[])
	var phase:String="День 1    /    "
	var goal:String
	var action=""
	if delivery:
		var box:Parcel=scene.depot.boxes[scene.selected]
		phase+="Доставка %d из 3"%(scene.delivered().size()+1)
		goal=scene.LABELS[key]
		if box.place==-1:
			point=box.position
			goal="Подберите груз или вернитесь на почту"
		elif box.place==2:
			goal+="    •    В коляске"
		else:goal+="    •    С собой"
		for i in 3:
			var parcel:Parcel=scene.depot.boxes[i]
			if parcel.place==-1 and parcel.position.distance_to(c.position)<3:action="Подобрать"
			elif parcel.place!=-2 and scene.near(scene.DEST[i]):action="Вручить"
		if scene.near("post") and box.place==-1:action="Вернуть груз"
	else:
		phase+=task[2]
		goal=task[1]
		if scene.near(key):action=VERBS[scene.stage]
		if scene.run.closed:
			if scene.near("shop"):action="Магазин"
			if scene.near("fuel") and b.position.distance_to(scene.loc.fuel)<10:action="Заправить"
	var offset:Vector3=(point-c.position).rotated(Vector3.UP,-scene.heading)
	var meters:=roundi(offset.length())
	var font:=get_theme_default_font()
	var w:=maxf(254.,font.get_string_size(goal,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+42.)
	var rect:=Rect2(24,18,w,74)
	draw_rect(rect,INK)
	draw_rect(Rect2(24,18,4,74),GOLD)
	draw_string(font,Vector2(42,44),phase,HORIZONTAL_ALIGNMENT_LEFT,-1,17,GOLD)
	draw_string(font,Vector2(42,75),goal,HORIZONTAL_ALIGNMENT_LEFT,-1,21,LIT)
	var hub:=Vector2(rect.end.x-84,38)
	var dir:=Vector2(offset.x,offset.z).normalized()
	var side:=dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([hub+dir*9,hub-dir*7+side*6,hub-dir*4,hub-dir*7-side*6]),GOLD)
	draw_string(font,hub+Vector2(12,6),"%d м"%meters,HORIZONTAL_ALIGNMENT_LEFT,-1,16,LIT)
	point.y+=2.35
	var camera:Camera3D=scene.v.camera
	if meters>=4 and not camera.is_position_behind(point):
		var pin:=camera.unproject_position(point)
		if Rect2(12,104,size.x-24,size.y-220).has_point(pin):
			draw_circle(pin,9,INK)
			draw_circle(pin,6,GOLD)
			draw_circle(pin,3,INK)
	if scene.timeout>0:
		var width:=font.get_string_size(scene.notice,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+30
		draw_style_box(Paper.plate(INK,GOLD),Rect2(24,100,width,38))
		draw_string(font,Vector2(39,125),scene.notice,HORIZONTAL_ALIGNMENT_LEFT,-1,18,LIT)
	if c.seat>=0:
		keys.append(["V","Сойти"])
		keys.append(["W / S","Тяга"])
		keys.append(["Ctrl","Тормоз"])
	else:
		if action!="":keys.append(["E",action])
		if not b.freeze and c.position.distance_to(b.position)<3.3:
			keys.append(["V","Сесть"])
			if delivery and scene.selected!=0 and scene.depot.boxes[scene.selected].place in [0,2]:
				keys.append(["F","Взять" if scene.depot.boxes[scene.selected].place==2 else "Закрепить"])
		if keys.is_empty() and scene.stage=="directions":
			keys.append(["WASD","Идти"])
			keys.append(["ПКМ","Обзор"])
		if keys.is_empty():keys.append(["Tab","Телефон"])
	if delivery:keys.append(["1–3","Адрес"])
	keys.append(["M","Карта"])
	draw_keys(keys)

