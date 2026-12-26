extends Control
var scene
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
	var p:=Vector2(26,size.y-58)
	var hint:=""
	if c.seat>=0:
		hint="K   Карта       V   Выйти"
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
		if absf(c.lean)>.22:
			var center:=Vector2(size.x/2,size.y-510)
			draw_arc(center,430,1.12,2.02,42,INK,7,true)
			draw_arc(center,430,1.12,2.02,42,LIT,3,true)
			var pos:=center+Vector2.DOWN.rotated(-c.lean*.42)*430
			draw_colored_polygon(PackedVector2Array([pos+Vector2.UP*12,pos+Vector2.RIGHT*12,pos+Vector2.DOWN*12,pos+Vector2.LEFT*12]),GOLD)
			title(center+Vector2(-10,400),"Q" if c.lean>0 else "R",26)
		elif c.held>=0:hint="E   Отпустить     F   Уложить"
		elif c.position.distance_to(b.position)<3.3:hint="V   Сесть      C   Коляска"
		elif d.nearest(scene.local)>=0:hint="E   Взять"
		elif c.position.distance_to(Vector3(-3,0,2))<4.5:hint="O   Заказы"
		title(size-Vector2(247,28),"%.0f кг    /    %s    /    %d ₽"%[c.load_kg,scene.field.surface(c.position),d.money],15)
	if hint:title(Vector2(size.x/2-100,size.y-27),hint)
	if scene.debug_on:title(Vector2(24,88),"%d кадр/с   %.1f м/с   %s"%[Engine.get_frames_per_second(),c.velocity.length(),scene.multiplayer.get_peers()])
