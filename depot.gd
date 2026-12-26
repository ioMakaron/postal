class_name Depot extends Node3D
const SLOTS:=["Спина","Рама I","Рама II","Левое плечо","Правое плечо","Грудь","Пояс","Левое бедро","Правое бедро","Левая рука","Правая рука"]
const OFF:=[Vector3(0,.91,.53),Vector3(0,1.51,.62),Vector3(0,2.11,.62),Vector3(-.73,1.18,0),Vector3(.73,1.18,0),Vector3(0,.87,-.47),Vector3(0,.45,-.33),Vector3(-.51,.4,0),Vector3(.51,.4,0),Vector3(-.6,.77,-.5),Vector3(.6,.77,-.5)]
const ADDRESS:=["Лесная, 4","Полевая, 7"]
var boxes:Array[Parcel]=[]
var people:Array[Courier]
var money:=0
var jobs:=[0,0]
var receipts:Array=[]
var field:RangeMap
signal report
func setup(p:Array[Courier],map:RangeMap)->void:
	people=p
	field=map
	for i in 2:
		p[i].fallen.connect(drop.bind(i))
	for k:int in [0,1,2,3,4,5,6,7,8,9,1,3,6,7]:
		var b:=Parcel.new()
		add_child(b)
		b.build(k)
		var id:=boxes.size()
		boxes.append(b)
		b.position=Vector3(-5-id%4*1.45,1,-2-floorf(id/4.0)*2)
		if id==8:b.position=Vector3(-7,1,5)
		if id==9:b.position=Vector3(0,1,-5)
		if id>=10:b.locate(-2)
func accept(i:int,j:int)->void:
	if jobs[j]!=0 or not field.can_order(people[i].position):return
	jobs[j]=1
	for k in 2:
		var b:=boxes[10+j*2+k]
		b.locate(-1)
		b.order=j
		b.position=Vector3(-1.5+k,1.1,1.8-j*1.1)
func unload(b:Parcel)->void:
	var j:=b.order
	if b.place!=-1 or not b.grips.is_empty():return
	if j<0 or jobs[j]!=1 or b.position.distance_to(delivery_destination(j))>3.5:return
	var pay:=roundi(b.condition*(3+j*2))
	b.locate(-2)
	money+=pay
	var left:=0
	for other in boxes:
		if other.order==j and other.place!=-2:left+=1
	if not left:jobs[j]=2
	receipts.append("%s   •   %s   %d%%   +%d ₽   /   осталось %d"%[delivery_address(j),b.spec.title,b.condition,pay,left])
	report.emit()
func delivery_destination(j:int)->Vector3:
	return field.DEST[j]
func delivery_address(j:int)->String:
	return ADDRESS[j]
func release(i:int,toss:=false)->void:
	var c:=people[i]
	if c.held<0:return
	var b:=boxes[c.held]
	var shared:=b.grips.size()==2
	b.grips.erase(i)
	c.held=-1
	c.low_grip=false
	c.grip_fraction=0
	c.reach_error=Vector3.ZERO
	c.hold_facing=Vector3.ZERO
	if shared:
		var partner:=people[1-i]
		# Only an unbalanced handoff generates a sideways jolt.
		var arm:=partner.to_local(b.position)
		partner.lean+=clampf(arm.x*b.mass*.009,-.4,.4)
		partner.stamina=maxf(0,partner.stamina-b.mass*.055)
	if toss and b.grips.is_empty():b.apply_central_impulse((-c.basis.z+Vector3.UP*.34)*minf(75,b.mass*10))
	if b.grips.is_empty():unload(b)
func nearest(i:int)->int:
	var c:=people[i]
	var best:=2.6
	var result:=-1
	for k in boxes.size():
		var b:=boxes[k]
		if b.place!=-1:continue
		if b.grips.size()==1:
			if b.kind<8:continue
			if b.to_local(c.position).dot(b.grips.values()[0])>0:continue
		var rel:=b.position-c.position-Vector3.UP*.95
		var d:=rel.length()+maxf(0,rel.dot(c.basis.z))
		if d<best:
			result=k
			best=d
	return result
func grab(i:int)->void:
	var c:=people[i]
	if c.held>=0:
		release(i)
		return
	var id:=nearest(i)
	if id<0:return
	var b:=boxes[id]
	if b.grips.size() and b.kind<8:return
	var point:=Vector3.ZERO
	if b.kind>=8:
		var axis:=Vector3.RIGHT if b.kind==8 else Vector3.BACK
		point=axis*(b.spec.size.x*.5 if b.kind==8 else b.spec.size.z*.5)*signf(b.to_local(c.position).dot(axis)+.001)
		if b.grips.size():
			if point.dot(b.grips.values()[0])>0:return
			point=-b.grips.values()[0]
	c.held=id
	c.turn=0
	c.low_grip=false
	b.grip_depth[i]=0.0
	b.grips[i]=point
	b.sleeping=false
func change_grip(i:int)->void:
	var c:=people[i]
	if c.down>0 or c.held<0:return
	var box:=boxes[c.held]
	if box.kind>=8 and box.grips.has(i):c.low_grip=not c.low_grip

func fits(b:Parcel,s:int,plan:Dictionary)->bool:
	if b.kind>=8 or s<0 or s>=OFF.size() or plan.has(s):return false
	if b.spec.size.x>.55 and s>2:return false
	if s>5 and b.mass>10:return false
	var weight_above:=0.0
	for slot:int in plan:
		var other:Parcel=plan[slot]
		var gap:Vector3=OFF[slot]-OFF[s]
		var extent:=(b.spec.size+other.spec.size)*.5
		if absf(gap.x)<extent.x and absf(gap.y)<extent.y and absf(gap.z)<extent.z:return false
		if slot<3 and s<3:
			if slot>s:weight_above+=other.mass
			elif other.spec.fragile or b.mass>other.spec.top_limit:return false
	if s<3 and weight_above>b.spec.top_limit:return false
	# Inserting a middle parcel must also respect the bottom parcel.
	if s<3 and plan.has(0):
		var base:Parcel=plan[0]
		var top:float=plan[1].mass+0.0 if plan.has(1) else 0.0
		if plan.has(2):top+=plan[2].mass
		if top+b.mass>base.spec.top_limit:return false
	return true

func permitted(b:Parcel,i:int,s:int)->bool:
	var plan:Dictionary={}
	for other in boxes:
		if other!=b and other.place==i:plan[other.slot]=other
	return fits(b,s,plan)
func pack(i:int,id:int,s:int)->void:
	if id<0 or id>=boxes.size():return
	var b:=boxes[id]
	if b.place!=i and people[i].held!=id:return
	if not permitted(b,i,s):return
	if people[i].held==id:people[i].held=-1
	b.locate(i,s)
func auto_pack(i:int)->bool:
	# Plan before changing ownership, transforms or grips. An unsuccessful
	# placement must leave the entire load exactly as the player arranged it.
	var items:Array[Parcel]=[]
	for b in boxes:
		if b.place==i or (b.grips.has(i) and b.kind<8):items.append(b)
	items.sort_custom(func(a:Parcel,b:Parcel)->bool:
		if a.spec.fragile!=b.spec.fragile:return not a.spec.fragile
		return a.mass>b.mass)
	var plan:Dictionary={}
	var moment:=Vector3.ZERO
	for b in items:
		var score:=INF
		var pick:=-1
		for s in OFF.size():
			if not fits(b,s,plan):continue
			var m:Vector3=moment+OFF[s]*b.mass
			var cost:=absf(m.x)*3+absf(m.z)+m.y*.54+float(s>2)*b.mass*.56
			if cost<score:
				score=cost
				pick=s
		if pick<0:return false
		plan[pick]=b
		moment+=OFF[pick]*b.mass
	for slot:int in plan:
		var b:Parcel=plan[slot]
		if b.grips.has(i):people[i].held=-1
		b.locate(i,slot)
	return true
func discard(i:int,b:Parcel)->void:
	b.locate(-1)
	b.transform=people[i].transform.translated_local(Vector3(0,1,-1.25))
	b.linear_velocity=people[i].velocity
	unload(b)
func drop(i:int)->void:
	release(i)
	for b in boxes:
		if b.place==i:
			discard(i,b)
			break
func update(dt:float)->void:
	for c in people:
		c.load_kg=0
		c.moment=Vector3.ZERO
		c.reach_error=Vector3.ZERO
		c.hold_facing=Vector3.ZERO
		c.grip_fraction=0
		if c.held<0:c.low_grip=false
	for b in boxes:
		if b.place==-2:continue
		b.step(dt,field)
		if b.place in [0,1]:
			var c:=people[b.place]
			b.transform=c.avatar.global_transform.translated_local(OFF[b.slot])
			c.load_kg+=b.mass
			c.moment+=OFF[b.slot]*b.mass
			if b.slot<2:
				for above in boxes:
					if above.place==b.place and above.slot>b.slot and above.slot<3 and above.mass>b.mass*2:b.condition=maxf(0,b.condition-dt)
		elif b.place==-1:
			for i:int in b.grips.keys():
				if b.to_global(b.anchor(i)).distance_to(people[i].position)>3.2:release(i)
			for i:int in b.grips.keys():
				var c:=people[i]
				if b.grips.size()==2:
					var to_helper:Vector3=(people[1-i].position-c.position).slide(Vector3.UP)
					if to_helper.length_squared()>.04:
						c.hold_facing=to_helper.normalized()
				b.grip_depth[i]=move_toward(b.grip_depth[i],float(c.low_grip),dt*2.6)
				var kg:=b.share(i)
				c.load_kg+=kg
				var arm:=c.to_local(b.position)
				if b.kind>=8:
					arm=c.to_local(b.to_global(b.anchor(i)))
					arm.y+=b.spec.size.y*.15
				c.moment+=arm*kg
				if not b.pull(i,c,dt):release(i)
			if b.grips.is_empty() and b.order>=0:unload(b)
func state()->Array:
	var a:=[money,jobs.duplicate(),receipts.duplicate()]
	for b in boxes:a.append(b.data())
	return a
func apply(a:Array,t:float)->void:
	money=a[0]
	jobs=a[1]
	var changed:bool=receipts.size()<a[2].size()
	receipts=a[2]
	for k in boxes.size():boxes[k].restore(a[k+3],t)
	if changed:report.emit()
