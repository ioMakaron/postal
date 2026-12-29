extends "res://ui/art.gd"
## Local postal sheet. Coordinates are fixed for the whole shift. Input belongs
## to the day controller, and the atlas never moves a body or changes a stop.
const RED := Color("973827")
const GOLD := Color("edb454")
const GREEN := Color("456348")
const BLUE := Color("116892")
const FIELD := Rect2(26, 78, 593, 390)
const CODES := {"mail":"1", "food":"2", "workshop":"3", "stop":"О", "post":"П", "home":"Д", "garage":"Г", "shop":"М", "fuel":"Б"}
const NAMES := {"mail":"Центральная, 8", "food":"Лесная, 14", "workshop":"Мастерская", "stop":"Остановка", "post":"Почта", "home":"Служебный дом", "garage":"Гараж", "shop":"Магазин", "fuel":"Заправка"}

var _sites: Dictionary = {}
var _names: Dictionary = {}
var _pins: Dictionary = {}
var _roads: Array[PackedVector2Array] = []
var _lots: Array[PackedVector2Array] = []
var _origin := Vector2.ZERO
var _ratio := 1.0
var _player := Vector2.ZERO
var _bike := Vector2.ZERO
var _target := ""
var _done: Array = []

func _ready() -> void:
	page="Карта"
	theme=preload("res://paper.gd").style()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

func _xz(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)

func _project(point: Vector2) -> Vector2:
	return FIELD.get_center() + (point - _origin) * _ratio

func configure_route(v, locations: Dictionary, labels: Dictionary) -> void:
	_names = labels.duplicate()
	_sites.clear()
	_pins.clear()
	_roads.clear()
	_lots.clear()
	var centre: Array = v.network.towns[0]
	_origin = Vector2(centre[0], centre[1])
	var bounds := Rect2(_origin - Vector2(83, 62), Vector2(166, 124))
	for key in CODES:
		if not locations.has(key): continue
		var pos := _xz(locations[key])
		_sites[key] = pos
		bounds = bounds.expand(pos)
	_origin = bounds.get_center()
	_ratio = minf((FIELD.size.x - 94.) / bounds.size.x, (FIELD.size.y - 76.) / bounds.size.y)
	# Intersect once. Keeping separate road pieces prevents lines between
	# unrelated exits when a road curves back into the sheet.
	var frame := FIELD.grow(-4.)
	var clip := PackedVector2Array([frame.position, Vector2(frame.end.x, frame.position.y), frame.end, Vector2(frame.position.x, frame.end.y)])
	for path in v.network.roads:
		var points := PackedVector2Array()
		for pair in path:
			points.append(_project(Vector2(pair[0], pair[1])))
		if points.size() > 1:
			for part in Geometry2D.intersect_polyline_with_polygon(points, clip):
				if part.size() > 1: _roads.append(part)
	for group in v.network.lots:
		for lot in group:
			_lot(Vector2(lot[0], lot[1]), Vector2(8, 6), -lot[2])
	_lot(Vector2(centre[0], centre[1]) + Vector2(0,-19.5), Vector2(18,7), 0.)
	for key in _sites:
		_pins[key] = _free_pin(_project(_sites[key]), _pins.values())
	queue_redraw()

func _lot(pos: Vector2, metres: Vector2, angle: float) -> void:
	var center := _project(pos)
	var half := metres * .5 * _ratio
	if not FIELD.grow(-half.length()).has_point(center): return
	var block := PackedVector2Array()
	for corner in [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)]:
		block.append(center + (half * corner).rotated(angle))
	_lots.append(block)

func _free_pin(at: Vector2, taken: Array) -> Vector2:
	for radius in [0, 28, 49, 72]:
		for i in (1 if radius == 0 else 12):
			var candidate := at + Vector2.UP.rotated(i * TAU / 12.) * float(radius)
			if not FIELD.grow(-15).has_point(candidate): continue
			var clear := true
			for other in taken:
				if candidate.distance_squared_to(other) < 27. * 27.:
					clear = false
					break
			if clear: return candidate
	return at

func update_route(player: Vector3, bike: Vector3, target: String, delivered: Array) -> void:
	if _player == _xz(player) and _bike == _xz(bike) and target == _target and delivered == _done:
		return
	_player = _xz(player)
	_bike = _xz(bike)
	_target = target
	_done = delivered.duplicate()
	queue_redraw()

func _text(p: Vector2, label: String, px: int, color: Color, width: float = -1.) -> void:
	var font := get_theme_default_font()
	while px > 12 and width > 0. and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	draw_string(font, p, label, HORIZONTAL_ALIGNMENT_LEFT, width, px, color)

func _name(key: String) -> String:
	return str(_names.get(key, NAMES.get(key, key)))

func _stamp(key: String, p: Vector2) -> void:
	var color := GREEN if key in _done else (RED if key == _target else INK)
	var delivery := key in ["mail", "food", "workshop"]
	if key == _target: draw_circle(p, 15., GOLD)
	draw_circle(p, 12., PAPER)
	draw_circle(p, 10.5, color)
	if not delivery and key != _target: draw_circle(p, 9., PAPER)
	if key in _done:
		draw_polyline(PackedVector2Array([p+Vector2(-5,0),p+Vector2(-1,4),p+Vector2(6,-4)]), PAPER, 2.5, true)
	else:
		draw_string(get_theme_default_font(), p+Vector2(-10,5), CODES[key], HORIZONTAL_ALIGNMENT_CENTER, 20, 14, PAPER if delivery or key==_target else INK)

func _position(pos: Vector2) -> Vector2:
	# The page stays still if the courier leaves the district.
	var frame := FIELD.grow(-12.)
	var p := _project(pos)
	return p.clamp(frame.position, frame.end)

func _courier(p: Vector2) -> void:
	draw_circle(p, 8., PAPER)
	draw_circle(p, 6., BLUE)
	draw_circle(p, 2., PAPER)

func _ride(p: Vector2) -> void:
	for x in [-6,6]:
		draw_circle(p + Vector2(x,2), 5., PAPER)
		draw_circle(p + Vector2(x,2), 3.6, INK)
	draw_line(p + Vector2(-6,0), p + Vector2(6,0), GOLD, 5.)
	draw_line(p + Vector2(6,0), p + Vector2(2,-6), INK, 2., true)

func _draw() -> void:
	if size.x <= 0 or size.y <= 0: return
	draw_rect(Rect2(Vector2.ZERO, size), Color("14212bee"))
	var zoom := minf(size.x/960., size.y/540.)
	draw_set_transform((size-Vector2(960,540)*zoom)*.5, 0., Vector2.ONE*zoom)
	stationery(Rect2(8,8,944,524))
	patch("02_editor",Rect2(36,24,86,29),Rect2(61,25,139,50))
	draw_line(Vector2(140,21),Vector2(140,55),INK,1)
	_text(Vector2(157,48),"ДОЛИНА",27,INK)
	_text(Vector2(282,47),"Почтовый участок   /   День 1",18,RED)
	_text(Vector2(650,49), "МАРШРУТНЫЙ ЛИСТ", 19, INK)
	draw_line(Vector2(26,65),Vector2(934,65),RED,2.)
	draw_rect(FIELD,Color("ecdbb6"))
	var spacing := 50. * _ratio
	for i in range(1, ceili(FIELD.size.x/spacing)):
		var x := FIELD.position.x + spacing*i
		draw_line(Vector2(x,78),Vector2(x,468),Color("767f643d"))
	for i in range(1, ceili(FIELD.size.y/spacing)):
		var y := FIELD.position.y + spacing*i
		draw_line(Vector2(26,y),Vector2(619,y),Color("767f643d"))
	for border in [true, false]:
		for road in _roads:
			draw_polyline(road,Color("ac885d") if border else Color("fff3d5"),7. if border else 4.,true)
	for block in _lots:
		draw_colored_polygon(block,Color("ae7254"))
		draw_line((block[0]+block[3])*.5,(block[1]+block[2])*.5,Color("794d3c"),1.5,true)
	draw_rect(FIELD,INK,false,1.5)
	_text(Vector2(42,103),"С",15,INK)
	draw_colored_polygon(PackedVector2Array([Vector2(47,107),Vector2(41,126),Vector2(47,122),Vector2(53,126)]),RED)
	for key in _pins:
		var point := _project(_sites[key])
		draw_line(point,_pins[key],INK,1.4,true)
		draw_circle(point,3.,INK)
	for key in _pins: _stamp(key,_pins[key])
	var occupied := _pins.values()
	for moving in [_player,_bike]:
		var point := _position(moving)
		var pin := _free_pin(point,occupied)
		draw_line(point,pin,BLUE,2.,true)
		draw_circle(point,3.,BLUE)
		if occupied.size() == _pins.size(): _courier(pin)
		else: _ride(pin)
		occupied.append(pin)
	for i in CODES.size():
		var key: String = CODES.keys()[i]
		if not _sites.has(key): continue
		var y := 98. + i*35. + (10. if i>2 else 0.)
		if key==_target: draw_rect(Rect2(636,y-16,294,32),Color("efd1a3"))
		_stamp(key,Vector2(655,y))
		_text(Vector2(677,y+6),_name(key),16,GREEN if key in _done else (RED if key==_target else INK),246.)
	draw_line(Vector2(639,186), Vector2(929,186), Color("ae7254"))
	draw_rect(Rect2(637,414,295,54),INK)
	var goal := "Свободное время"
	if _sites.has(_target):
		goal = "%s   •   %d м" % [_name(_target),roundi(_player.distance_to(_sites[_target]))]
	_text(Vector2(649,433),"СЕЙЧАС",13,GOLD)
	_text(Vector2(649,456),goal,17,PAPER,271.)
	_courier(Vector2(44,497))
	_text(Vector2(60,503),"Вы",15,INK)
	_ride(Vector2(112,497))
	_text(Vector2(130,503),"Мотоцикл",15,INK)
	var bar := 50.*_ratio
	draw_line(Vector2(244,497),Vector2(244+bar,497),INK,2.)
	for x in [244.,244.+bar]: draw_line(Vector2(x,493),Vector2(x,501),INK,2.)
	_text(Vector2(253+bar,503),"50 м",15,INK)
	_text(Vector2(503,503),"1–3   Выбрать адрес при доставке",15,INK,277.)
	_text(Vector2(815,503),"М   Закрыть",16,RED)
