extends Control
var markers:Array[Vector2]=[]
var campaign
var scale_map:=1.0
var cursor:=Vector2.ZERO
const INK:=Color("23374c")
const RED:=Color("943924")

func _ready()->void:
	focus_mode=FOCUS_ALL
	clip_contents=true
	resized.connect(queue_redraw)

func zoom(dir:int)->void:
	scale_map=clampf(scale_map+dir*.1,.75,1.3)
	queue_redraw()

func erase()->void:
	markers.clear()
	queue_redraw()

func mark_center()->void:
	markers.append(cursor)
	queue_redraw()

func project(p:Vector2)->Vector2:
	if campaign:
		return Vector2(_divider()*.5,size.y*.5)+(p-Vector2(-5,7))*_scale()
	return size*.5+p*size.y*.0107*scale_map

func _gui_input(e:InputEvent)->void:
	if e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP:zoom(1)
			MOUSE_BUTTON_WHEEL_DOWN:zoom(-1)
			MOUSE_BUTTON_LEFT:
				if campaign and e.position.x>=_divider():return
				cursor=(e.position-project(Vector2.ZERO))/(_scale() if campaign else size.y*.0107*scale_map)
				mark_center()
			MOUSE_BUTTON_RIGHT:
				if markers.size():markers.pop_back()
				queue_redraw()
	elif e is InputEventKey and e.pressed:
		match e.physical_keycode:
			KEY_MINUS:zoom(-1)
			KEY_EQUAL:zoom(1)
			KEY_ENTER:mark_center()
			KEY_UP:cursor.y-=2
			KEY_DOWN:cursor.y+=2
			KEY_LEFT:cursor.x-=2
			KEY_RIGHT:cursor.x+=2
			_:return
		queue_redraw()
		accept_event()

func _draw()->void:
	var font:=get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO,size),Color("ecdbb6"))
	for i in range(-100,101,10):
		for flip in [Vector2(1,0),Vector2(0,1)]:
			var axis:Vector2=Vector2.ONE-flip
			draw_line(project(i*flip-100*axis),project(i*flip+100*axis),Color("9e956a55"))
	for x in [-65,-58,-51,52,61,70]:
		for y in range(-37,42,9):
			var p:=project(Vector2(x+sin(y)*2,y))
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-11),p+Vector2(-8,8),p+Vector2(8,8)]),Color("6f8652"))
	draw_line(project(Vector2(-120,0)),project(Vector2(120,0)),Color("82a7b9"),12*_scale() if campaign else size.y*.128*scale_map)
	for x in [-10,0]:
		draw_line(project(Vector2(x,-90)),project(Vector2(x,90)),INK,17)
		draw_line(project(Vector2(x,-90)),project(Vector2(x,90)),Color("cba66a"),14)
	draw_line(project(Vector2(-10,0)),project(Vector2(-10,0))+Vector2(0,1),Color("82a7b9"),20)
	if campaign:
		_draw_stops()
	else:
		for pair in [[Vector2(-13,22),"Почта"],[Vector2(-10,0),"Брод"],[Vector2(0,0),"Мост"],[Vector2(-3,12),"Заправка"]]:
			point(pair[0],pair[1])
		for i in 2:
			var pos:Vector3=RangeMap.DEST[i]
			point(Vector2(pos.x-10,pos.z+20),Depot.ADDRESS[i])
	for m in markers:
		var pos:=project(m)
		draw_circle(pos,10,RED,false,3,true)
		draw_line(pos-Vector2(7,7),pos+Vector2(7,7),RED,3)
	draw_circle(project(cursor),5,INK,false,2)
	if campaign:_legend()
	draw_string(font,Vector2(30,43),"КАРТА РАЙОНА",HORIZONTAL_ALIGNMENT_LEFT,-1,28,INK)
	draw_rect(Rect2(Vector2.ZERO,size).grow(-7),INK,false,2)

func point(p:Vector2,title:String)->void:
	var pos:=project(p)
	draw_circle(pos,6,INK)
	if title=="Брод":pos.x-=75
	var font:=get_theme_default_font()
	var extent:=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,18)
	draw_rect(Rect2(pos+Vector2(9,-16),extent+Vector2(10,5)),Color("f7e8c8"))
	draw_string(font,pos+Vector2(13,4),title,HORIZONTAL_ALIGNMENT_LEFT,-1,18,INK)


func _divider()->float:
	return size.x-clampf(size.x*.31,264,370)

func _scale()->float:
	return minf((size.y-64)/156.0,(_divider()-210)/50)*scale_map

func _draw_stops()->void:
	var font:=get_theme_default_font()
	for item in [[-10,0,"Брод",-1,0],[0,0,"Мост",1,0],[-13,22,"Почта",-1,-8],
			[-14,27,"Дом",-1,8],[-3,12,"АЗС",1,-4],[-6,24,"Мотопарк",1,0],[-16,82,"Остановка",-1,0]]:
		var dot:=project(Vector2(item[0],item[1]))
		var edge:=dot+Vector2(item[3]*97,item[4])
		var label:String=item[2]
		var width:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+14
		var origin:=edge+Vector2(-width if item[3]<0 else 0,-12)
		draw_line(dot,edge,INK,1.5,true)
		draw_circle(dot,4,INK)
		draw_rect(Rect2(origin,Vector2(width,24)),Color("fff0cf"))
		draw_string(font,origin+Vector2(7,18),label,HORIZONTAL_ALIGNMENT_LEFT,-1,16,INK)
	for i in campaign.run.orders.size():
		var pos:Vector3=campaign.sites.positions[i]
		var dot:=project(Vector2(pos.x-10,pos.z+20))
		var badge:=dot+Vector2(23*signf(pos.x),0)
		draw_line(dot,badge,RED,2,true)
		draw_circle(dot,4,RED)
		_number(badge,i)

func _number(at:Vector2,index:int)->void:
	draw_circle(at,12,RED,true,-1,true)
	draw_string(get_theme_default_font(),at+Vector2(-12,6),str(index+1),HORIZONTAL_ALIGNMENT_CENTER,24,16,Color("fff4db"))

func _legend()->void:
	var edge:=_divider()
	var font:=get_theme_default_font()
	draw_rect(Rect2(edge,0,size.x-edge,size.y),Color("f7e8c8"))
	draw_line(Vector2(edge,9),Vector2(edge,size.y-9),INK,2)
	draw_string(font,Vector2(edge+22,44),"АДРЕСА  /  День %d"%campaign.run.day,HORIZONTAL_ALIGNMENT_LEFT,-1,21,INK)
	var step:=minf((size.y-76)/6,109)
	for i in campaign.run.orders.size():
		var order:Dictionary=campaign.run.orders[i]
		var y:float=64+i*step
		var state:String=campaign.run.status(order.id)
		var status:String={"available":"К выдаче","accepted":"В пути","delivered":"Доставлено"}[state]
		if campaign.run.closed and state!="delivered":status="Смена закрыта"
		draw_line(Vector2(edge+20,y),Vector2(size.x-22,y),Color("c7b898"))
		_number(Vector2(edge+32,y+step*.5),i)
		var start:=Vector2(edge+55,y+step*.5)
		draw_string(font,start+Vector2(0,-2),order.address,HORIZONTAL_ALIGNMENT_LEFT,size.x-edge-70,17,INK)
		draw_string(font,start+Vector2(0,19),status,HORIZONTAL_ALIGNMENT_LEFT,-1,15,RED if state=="accepted" else INK)
