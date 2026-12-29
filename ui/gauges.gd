extends Control
var scene
const Focus=preload("res://interaction.gd")
const INK:=Color("13202ddd")
const GOLD:=Color("f0af45")
const LIT:=Color("fff0cc")

func _ready()->void:
	mouse_filter=MOUSE_FILTER_IGNORE

func title(p:Vector2,text:String,sz:=17)->void:
	var font:=get_theme_default_font()
	draw_string_outline(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,5,Color("18212a"))
	draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,LIT)

func meter(pos:Vector2,k:float,c:Color)->void:
	draw_rect(Rect2(pos,Vector2(129,10)),INK)
	draw_rect(Rect2(pos,Vector2(clampf(k,0,1)*129,10)),c)
	draw_rect(Rect2(pos,Vector2(129,10)),LIT,false,1)

func _draw()->void:
	if not scene or not scene.active:return
	var c:Courier=scene.players[scene.local]
	var b:Sidecar=scene.bike
	var d:Depot=scene.depot
	if scene.page=="Ведомость":
		if scene.selected>=0:
			var box:Parcel=d.boxes[scene.selected]
			if not scene.cam.is_position_behind(box.visual.global_position):
				var p:Vector2=scene.cam.unproject_position(box.visual.global_position)
				draw_circle(p,26,GOLD,false,3,true)
				draw_line(p+Vector2(17,-17),p+Vector2(58,-63),GOLD,2,true)
				title(p+Vector2(58,-66),"%s • %d кг"%[box.spec.title,box.mass])
		return
	draw_instruments(c,b,d,scene.local,d.money)
	var choice:=scene.options(scene.local) as Focus
	draw_actions(choice)
	if scene.duo:
		var second:=scene.options(1) as Focus
		if second.primary!=Focus.NONE:
			var key:="Держать Enter" if second.primary==Focus.LIFT else "Enter"
			var hint:="Кот    %s   %s"%[key,second.label]
			if second.secondary in [Focus.PUSH,Focus.PULL,Focus.SHOVE,Focus.TUG]:
				hint+="     .   Толкнуть     ↓ + .   Тянуть"
			elif second.secondary!=Focus.NONE:hint+="     .   "+second.extra
			title(Vector2(24,62),hint,16)
	if scene.debug_on:title(Vector2(24,88),"%d кадр/с   %.1f м/с   %s"%[Engine.get_frames_per_second(),c.velocity.length(),scene.multiplayer.get_peers()])

func draw_instruments(c:Courier,b:Sidecar,d:Depot,local:int,balance:int)->void:
	var p:=Vector2(26,size.y-58)
	if c.seat>=0:
		if c.seat==0:
			var center:=size-Vector2(134,101)
			var speed:=b.linear_velocity.length()*3.6
			draw_circle(center,95,INK)
			draw_arc(center,95,PI,TAU,60,LIT,4,true)
			for i in 11:
				var vec:=Vector2.RIGHT.rotated(PI+i*PI/10)
				draw_line(center+vec*94,center+vec*83,LIT,2,true)
			draw_line(center,center+Vector2.RIGHT.rotated(PI+clampf(speed/100,0,1)*PI)*80,GOLD,4,true)
			title(center+Vector2(-50,20),"%d км/ч"%speed,28)
			meter(center+Vector2(-65,35),b.fuel/b.cfg.tank,GOLD)
			title(center+Vector2(-23,67),"%.1f л"%b.fuel)
	else:
		title(p,"Выносливость")
		title(p+Vector2(0,27),"Усталость")
		meter(p+Vector2(133,-11),c.stamina/100,GOLD)
		meter(p+Vector2(133,16),c.fatigue/100,Color("8ebde0"))
		if c.held>=0 and d.boxes[c.held].kind>=8:
			var box:=d.boxes[c.held]
			var mode:="Вдвоём" if box.grips.size()==2 else ("Нужен напарник" if box.mass>Courier.CAPACITY else "Один")
			title(Vector2(26,size.y-88),"%s   •   %.0f / %.0f кг"%[mode,box.share(local),box.mass],16)
		if absf(c.lean)>.22:
			var center:=Vector2(size.x/2,size.y-510)
			draw_arc(center,430,1.12,2.02,42,INK,7,true)
			draw_arc(center,430,1.12,2.02,42,LIT,3,true)
			var pos:=center+Vector2.DOWN.rotated(-c.lean*.42)*430
			draw_colored_polygon(PackedVector2Array([pos+Vector2.UP*12,pos+Vector2.RIGHT*12,pos+Vector2.DOWN*12,pos+Vector2.LEFT*12]),GOLD)
			var mouse:="ЛКМ" if c.lean>0 else "ПКМ"
			if c.flags&Courier.ASSIST:mouse="Авто"
			title(center+Vector2(-28,400),mouse,23)
			if absf(c.lean)>.60:
				var reason:="Перекос груза" if absf(c.moment.x)>8 else ("Скользко" if d.field.grip(c.position)<.65 else "Крен")
				title(center+Vector2(-63,367),reason,16)
		title(size-Vector2(247,28),"%.0f кг    /    %s    /    %d ₽"%[c.load_kg,d.field.surface(c.position),balance],15)

func draw_actions(choice:Focus)->void:
	var slots:Array[Array]=[]
	if choice.primary!=Focus.NONE:
		var key:="E" if choice.primary!=Focus.LIFT else "Держать E"
		slots.append([key,choice.label])
	if choice.secondary in [Focus.PUSH,Focus.PULL,Focus.SHOVE,Focus.TUG]:
		slots.append(["F","Толкнуть"])
		slots.append(["S + F","Тянуть"])
	elif choice.secondary!=Focus.NONE:
		slots.append(["F",choice.extra])
	if choice.primary==Focus.RIDE and choice.target!=2 and choice.offer_sidecar:
		slots.append(["Ctrl + E","В коляску"])
	if choice.primary in [Focus.LOWER,Focus.RELEASE]:slots.append(["T","Бросить"])
	if choice.primary==Focus.EXIT and choice.target==0:
		slots.append(["W / S","Тяга"])
		slots.append(["Ctrl","Тормоз"])
	var hold:float=scene.lift_time[scene.local]/Focus.LIFT_SECONDS if choice.primary==Focus.LIFT else -1.
	draw_keys(slots,hold)

func draw_keys(slots:Array[Array],hold:float=-1.)->void:
	if slots.is_empty():return
	var font:=get_theme_default_font()
	var total:=0.0
	for slot in slots:
		var key_width:=font.get_string_size(slot[0],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+16
		var width:=key_width+font.get_string_size(slot[1],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+32
		slot.append(key_width)
		slot.append(width)
		total+=width
	var pos:=Vector2(roundf((size.x-total)*.5),size.y-61)
	if total>size.x-560:pos.y-=48
	draw_rect(Rect2(pos,Vector2(total,40)),INK)
	for slot in slots:
		var key_box:=Rect2(pos+Vector2(10,7),Vector2(slot[2],26))
		draw_rect(key_box,GOLD)
		draw_string(font,pos+Vector2(18,26),slot[0],HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("152331"))
		draw_string(font,pos+Vector2(20+slot[2],26),slot[1],HORIZONTAL_ALIGNMENT_LEFT,-1,16,LIT)
		if hold>=0 and slot==slots.front():
			draw_rect(Rect2(pos+Vector2(0,37),Vector2(slot[3]*hold,3)),GOLD)
		pos.x+=slot[3]
