extends RefCounted

# The HUD and input use the same choice. The host resolves it again before use.
enum { NONE, GRAB, RELEASE, PACK, ORDERS, REST, RIDE, EXIT, LOAD, UNLOAD,
	PUSH, PULL, RIGHT_BIKE, REFUEL, LIFT, LOWER, GET_OFF, SHOVE, TUG, LOW_GRIP, HIGH_GRIP }

const LIFT_SECONDS:=.45
var primary:=NONE
var secondary:=NONE
var target:=-1
var label:=""
var extra:=""
var offer_sidecar:=false

func choose(a:int,text:String,b:=NONE,more:="")->void:
	primary=a
	label=text
	secondary=b
	extra=more

func _init(scene,i:int,pull:bool,sidecar:bool)->void:
	var c:Courier=scene.players[i]
	var partner:Courier=scene.players[1-i]
	var bike:Sidecar=scene.bike
	var depot:Depot=scene.depot
	if c.down>0:return
	if c.carried_by>=0:
		choose(GET_OFF,"Спуститься")
		return
	if partner.carried_by==i:
		choose(LOWER,"Поставить напарника")
		return
	if c.seat>=0:
		target=c.seat
		choose(EXIT,"Выйти")
		return
	var near_bike:=c.position.distance_to(bike.position)<3.3
	var cargo_free:=not bike.occupied(2)
	var cargo_count:=0
	if near_bike:
		for b in depot.boxes:
			if b.place==2:cargo_count+=1
	if c.held>=0:
		target=c.held
		var item:=depot.boxes[target]
		choose(RELEASE,"Отпустить")
		if item.kind>=8:
			secondary=HIGH_GRIP if c.low_grip else LOW_GRIP
			extra="Хват выше" if c.low_grip else "Хват ниже"
		else:
			if near_bike and cargo_free and cargo_count<3:
				secondary=LOAD
				extra="Загрузить в коляску"
			else:
				secondary=PACK
				extra="В рюкзак"
		return

	var index:=depot.nearest(i)
	var distance:=INF
	
	if index>=0:
		var offset:=depot.boxes[index].position-c.position-Vector3.UP*.95
		distance=offset.length()+maxf(0,offset.dot(c.basis.z))
	var bike_offset:=bike.position-c.position
	var bike_score:=bike_offset.length()+maxf(0,bike_offset.dot(c.basis.z))
	var rel:=partner.position-c.position
	var can_lift:=partner.visible and partner.seat<0 and partner.carried_by<0 and rel.length()<2.5
	if can_lift and partner.held<0 and (partner.down>0 or (rel.normalized().dot(c.basis.z)<-.25 and rel.length()<minf(distance,bike_score))):
		choose(LIFT,"Поднять напарника")
		if partner.down<=0 and rel.length()<2.1:
			secondary=TUG if pull else SHOVE
		return
	if index>=0 and (not near_bike or distance<=bike_score):
		target=index
		var box:=depot.boxes[index]
		var verb:="Помочь нести" if partner.held==index else ("Взять край" if box.kind>=8 else "Взять")
		choose(GRAB,"%s · %s, %d кг"%[verb,box.spec.title,int(box.mass)])
		if box.grips.is_empty() and partner.held!=index:
			secondary=PULL if pull else PUSH
			extra="Тянуть" if pull else "Толкнуть"
		return
	if near_bike:
		offer_sidecar=cargo_free and cargo_count==0
		var seats:=[2,0,1] if sidecar else [0,1,2]
		for seat in seats:
			if bike.occupied(seat) or (seat==2 and cargo_count>0):continue
			target=seat
			choose(RIDE,["За руль","Сесть сзади","В коляску"][seat])
			break
		if bike.basis.y.y<.5:
			secondary=RIGHT_BIKE
			extra="Перевернуть"
		elif bike.position.distance_to(Vector3(7,0,-8))<5 and bike.fuel<bike.cfg.tank-.01:
			secondary=REFUEL
			extra="Заправить"
		elif cargo_free and cargo_count>0:
			secondary=UNLOAD
			extra="Выгрузить"
		else:
			secondary=PULL if pull else PUSH
			extra="Тянуть" if pull else "Толкнуть"
		return
	if c.position.distance_to(Vector3(-4,0,7))<3:
		choose(REST,"Отдохнуть и сохранить")
	elif scene.field.can_order(c.position):
		choose(ORDERS,"Заказы")
