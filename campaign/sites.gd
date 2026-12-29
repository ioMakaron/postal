extends Node3D

# Vertical slice: existing village kit, one persistent entrance per address.
const PLACES = {
	"Центральная, 8":Vector3(16,0,20), "Лесная, 14":Vector3(-6,0,-44),
	"Мастерская":Vector3(21,0,9), "Соседняя деревня":Vector3(16,0,-65),
	"Магазин":Vector3(16,0,31), "Частный дом":Vector3(-6,0,24),
	"Ферма":Vector3(26,0,-55), "Лесничество":Vector3(15,0,-76),
	"Дом у реки":Vector3(18,0,-32), "Северная окраина":Vector3(-6,0,-74),
	"Деревня за рекой":Vector3(17,0,-42), "Насосная станция":Vector3(-6,0,-32),
	"Жилой дом":Vector3(16,0,42), "Библиотека":Vector3(-6,0,37),
	"Фельдшерский пункт":Vector3(16,0,54), "Удалённая деревня":Vector3(16,0,-89)
}
const Sign = preload("res://shape.gd")
var session
var signs := Node3D.new()
var hostess
var actors := {}
var positions := {}
var by_address := {}

func configure_sign(tag: Label3D) -> void:
	tag.pixel_size = .0032
	tag.position.y = 2.08
	tag.visibility_range_begin = 2.5
	tag.visibility_range_end = 31.0

func setup(world):
	session = world
	add_child(signs)
	for n in world.field.get_children():
		if n is Label3D:
			configure_sign(n)
			if n.text.contains("ЛЕСНАЯ") or n.text.contains("ПОЛЕВАЯ"):
				n.hide()
	hostess = actor("zina",Vector3(-4.5,0,1.5))
	var land = world.field.landscape
	land.timber_house(Vector3(-10,0,9),PI/2,false)
	var clearings: Array[Rect2] = [
		Rect2(-15,3,13,12), Rect2(-20,-11,19,14),
		Rect2(-10,57,8,10), Rect2(-10,89,8,10), Rect2(-10,119,8,10)
	]
	for address in PLACES:
		var p:Vector3=PLACES[address]
		var side := -1 if p.x<0 else 1
		var center := p+Vector3(side*5,0,0)
		clearings.append(Rect2(minf(p.x,center.x)-4,p.z-5.5,13,11))
		if address not in ["Лесная, 14","Ферма"]:
			land.timber_house(center,-side*PI/2,false)
	clear_trees(land, clearings)

func clear_trees(land, clearings: Array[Rect2]) -> void:
	# Filter both LODs identically. Poles share the tree collider class,
	# so only remove collisions at a confirmed tree origin.
	var removed := {}
	for batch in land.vegetation_batches:
		var mm: MultiMesh = batch.multimesh
		if mm.mesh not in [land.evergreen,land.evergreen_lod,land.birch,land.birch_lod]:
			continue
		var keep := 0
		for i in mm.instance_count:
			var t := mm.get_instance_transform(i)
			var pos := Vector2(t.origin.x,t.origin.z)
			for area in clearings:
				if area.has_point(pos):
					removed[t.origin] = true
					break
			if not removed.has(t.origin):
				if keep != i:
					mm.set_instance_transform(keep,t)
				keep += 1
		mm.visible_instance_count = keep
	for body in land.get_children():
		if body is StaticBody3D and removed.has(body.position) and body.get_child_count()==1:
			var hit = body.get_child(0)
			if hit is CollisionShape3D and hit.shape is CylinderShape3D:
				land.remove_child(body)
				body.queue_free()

func actor(key:String,p:Vector3):
	var a=load("res://characters/chapter00/"+key+".tscn").instantiate()
	add_child(a)
	a.position=p
	return a

func refresh(orders:Array):
	for n in signs.get_children():
		signs.remove_child(n)
		n.queue_free()
	for n in actors.values():
		n.queue_free()
	actors.clear()
	positions.clear()
	by_address.clear()
	for i in orders.size():
		var address:String=orders[i].address
		var p:Vector3=PLACES[address]
		positions[i]=p
		if by_address.has(address):
			actors[i]=by_address[address]
			continue
		var key := portrait(address)
		var npc=actor(key,p+Vector3(0,0,-1.45))
		by_address[address]=npc
		actors[i]=npc
		Sign.signpost(signs,p+Vector3(signf(p.x)*1.2,0,-1.7),address)
		configure_sign(signs.get_child(-1))

func portrait(address:String)->String:
	match address:
		"Мастерская","Ферма","Лесничество","Насосная станция":return "borya"
		"Центральная, 8","Северная окраина","Библиотека","Фельдшерский пункт":return "semyonych"
	return "zina"
