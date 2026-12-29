extends Control

var chart=preload("res://campaign/valley/atlas.png")
var target:Node3D
var rect:Rect2
var labels:Array[Rect2]=[]

func _draw():
	var s=minf(size.x/1536.,size.y/1024.)
	rect=Rect2((size-chart.get_size()*s)*.5,chart.get_size()*s)
	draw_rect(Rect2(Vector2.ZERO,size),Color("171e19"))
	draw_texture_rect(chart,rect,false)
	var font=ThemeDB.fallback_font
	labels.clear()
	for i in 9:
		var p=project(target.places[i])
		var title=target.landmarks.TITLES[i]
		var fs=clampi(int(size.x/65),12,17)
		var width=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x+14
		var left=p.x+17 if p.x<size.x*.68 else p.x-17-width
		var box=Rect2(clampf(left,3,size.x-width-3),p.y-13,width,26)
		labels.append(box.grow(2))
		draw_rect(box,Color(.09,.12,.09,.88))
		draw_string(font,box.position+Vector2(7,18),title,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color("fff1c8"))
		if i==2:
			var dock=project(target.landmarks.bodies[i].position)
			draw_line(p,dock,Color("f7ce78"),2)
			draw_circle(dock,4,Color("f7ce78"))
		draw_circle(p,12,Color("422c20"))
		draw_string(font,p+Vector2(-5,6),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("fff2cb"))
	var here=project(target.focus)
	draw_arc(here,17,0,TAU,48,Color.BLACK,5,true)
	draw_arc(here,17,0,TAU,48,Color.WHITE,3,true)

func project(point:Vector3)->Vector2:
	return rect.position+rect.size*Vector2(point.x/12000.,point.z/8000.)

func _gui_input(e):
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT :
		for i in labels.size():
			if labels[i].has_point(e.position):
				target.landmarks.visit(i)
				accept_event()
				return
		if not rect.has_point(e.position):return
		var uv=(e.position-rect.position)/rect.size
		target.jump(Vector3(uv.x*12000,0,uv.y*8000))
		accept_event()
