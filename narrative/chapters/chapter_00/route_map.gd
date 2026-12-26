extends Control
## View of actual chapter geometry, with no markers for strange events.
var region: Node3D
var player: Courier
var ground_color := Color("e8d9bf")
var ink := Color("2b4240")

func setup(map: Node3D, courier: Courier) -> void:
	region = map
	player = courier
	custom_minimum_size = Vector2(322, 310)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func point(p: Vector2) -> Vector2:
	# North (+Z) at the top. Keep the route and nearby branches at real relative scale.
	return Vector2(size.x * 0.50 + p.x / 130.0 * size.x * 0.40, 16.0 + (345.0 - p.y) / 700.0 * (size.y - 32.0))

func mark(p: Vector2, text: String, tint: Color) -> void:
	var q := point(p)
	draw_circle(q, 4.0, tint)
	draw_string(get_theme_default_font(), q + Vector2(8, 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)

func _draw() -> void:
	if not is_instance_valid(region) or not is_instance_valid(player): return
	draw_rect(Rect2(Vector2.ZERO, size), ground_color)
	draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2), Color("a79272"), false, 1)
	var north := point(Vector2(-95, 320))
	draw_line(north, north + Vector2(0, -22), ink, 2)
	draw_polygon(PackedVector2Array([north + Vector2(-4,-16), north + Vector2(4,-16), north + Vector2(0,-25)]), PackedColorArray([ink]))
	draw_string(get_theme_default_font(), north + Vector2(-4, 17), "С", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)
	for z in range(-325, 325, 40):
		var y := point(Vector2(0,z)).y
		draw_line(Vector2(1,y), Vector2(size.x-1,y), Color("b9a98b55"))
	for x in [-95,-60,-25,25,60,95]:
		var q := point(Vector2(x,0)).x
		draw_line(Vector2(q,1), Vector2(q,size.y-1), Color("b9a98b55"))
	var woods := Color("83916a88")
	for side in [-1, 1]:
		var outline := PackedVector2Array([point(Vector2(side*100,345)), point(Vector2(side*36,330)), point(Vector2(side*48,80)), point(Vector2(side*40,-50)), point(Vector2(side*65,-200)), point(Vector2(side*100,-225))])
		draw_colored_polygon(outline, woods)
	draw_line(point(Vector2(-115,-20)),point(Vector2(115,-20)),Color("6e8f91"),6)
	var road := PackedVector2Array()
	for z in range(345,-346,-5):road.append(point(Vector2(region.road_x(z),z)))
	draw_polyline(road,Color("988a75"),7,true)
	draw_polyline(road,Color("f1dcb3"),3,true)
	var trail := PackedVector2Array()
	for z in range(120,-1,-3):trail.append(point(Vector2(region.road_x(z,region.TRAIL_POINTS),z)))
	draw_polyline(trail,Color("8c7455"),2,true)
	draw_line(point(Vector2(10,-14)),point(Vector2(10,-26)),Color("805e42"),4)
	for house: Vector2 in region.HOUSES:
		draw_rect(Rect2(point(house)-Vector2(3,3),Vector2(6,6)),Color("967a5c"))
	mark(region.START,"Автобус",ink)
	mark(region.DERELICT,"Лесной дом",ink)
	mark(region.POST,"Почта №17",Color("8e4d3b"))
	mark(region.CROSSING,"Ручей",Color("3a656c"))
	var position := point(Vector2(player.position.x,player.position.z))
	draw_circle(position,6,Color("a94232"))
	draw_arc(position,9,0,TAU,24,Color("a94232"),1.5,true)
