extends Node3D

# Vertical slice: existing village kit, one persistent entrance per address.
const PLACES = {
	"Центральная, 8":Vector3(6,0,14), "Лесная, 14":Vector3(-6,0,-44),
	"Мастерская":Vector3(20,0,15), "Соседняя деревня":Vector3(6,0,-67),
	"Магазин":Vector3(6,0,-6), "Частный дом":Vector3(-6,0,24),
	"Ферма":Vector3(26,0,-55), "Лесничество":Vector3(15,0,-76),
	"Дом у реки":Vector3(18,0,-32), "Северная окраина":Vector3(-6,0,-74),
	"Деревня за рекой":Vector3(15,0,-44), "Насосная станция":Vector3(-6,0,-32),
	"Жилой дом":Vector3(6,0,36), "Библиотека":Vector3(-6,0,37),
	"Фельдшерский пункт":Vector3(-6,0,50), "Удалённая деревня":Vector3(6,0,-89)
}
const Sign = preload("res://shape.gd")
var session
var signs := Node3D.new()
var hostess
var actors := {}
var positions := {}
var by_address := {}

func setup(world):
	session = world
	add_child(signs)
	for n in world.field.get_children():
		if n is Label3D and (n.text.contains("ЛЕСНАЯ") or n.text.contains("ПОЛЕВАЯ")):
			n.hide()
	hostess = actor("zina",Vector3(-4.5,0,1.5))
	world.field.landscape.timber_house(Vector3(-10,0,9),PI/2,false)
	for address in PLACES:
		if address in ["Лесная, 14","Ферма"]: continue
		var p:Vector3=PLACES[address]
		var side := -1 if p.x<0 or p.x==6 else 1
		if p.x==6:side=1 if p.z>0 else -1
		if p.x==6 and p.z<0:continue
		world.field.landscape.timber_house(p+Vector3(side*5,0,0),-side*PI/2,false)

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
		Sign.signpost(signs,p+Vector3(1.2,0,-1.7),address)

func portrait(address:String)->String:
	match address:
		"Мастерская","Ферма","Лесничество","Насосная станция":return "borya"
		"Центральная, 8","Северная окраина","Библиотека","Фельдшерский пункт":return "semyonych"
	return "zina"
