extends RefCounted
# Only the starting positions at the counter are fixtures. Travel uses normal physics.
var phase:=0
var changed:=0
var waypoint:=0
# Pass in front of the parked sidecar at (4,4) without moving it.
const ROUTE:=[Vector2(1,1.1),Vector2(10,1.1),Vector2(10,-37.5),Vector2(0,-37.5)]

func advance(s)->void:
	phase+=1
	changed=s.tick
	print("D1 ",s.smoke," phase=",phase," tick=",changed," money=",s.depot.money)

func finish(s,ok:bool)->void:
	print("TEST ",s.smoke," ",ok)
	print("D1 phase=",phase," box=10 place=",s.depot.boxes[10].place," balance=",s.depot.money," receipts=",s.depot.receipts.size()," pos=",s.players[s.local].position)
	s.get_tree().quit(0 if ok else 1)

func step(s)->void:
	var host:bool=s.smoke=="d1_host"
	var client:bool=s.local==1
	var d:Depot=s.depot
	var b:Parcel=d.boxes[10]
	var c:Courier=s.players[s.local]
	var age:int=s.tick-changed
	c.move=Vector2.ZERO
	if age>1800 or d.money>300 or d.receipts.size()>1:
		finish(s,false)
		return
	if phase==0:
		if client:
			if b.order==0 and d.nearest(1)==10:advance(s)
		elif s.tick>=20 and (not host or s.guest):
			c.position=Vector3(-1.65,.02,3.55)
			if host:s.players[1].position=Vector3(-1.28,.02,2.65)
			s.act(KEY_1)
			advance(s)
		return
	if phase==1:
		if host:
			if s.players[1].held!=10:return
			# Compete at the first physics tick after the guest request.
			if d.nearest(0)!=10:
				finish(s,false)
				return
			s.interact(0,s.Focus.GRAB,10)
			if c.held!=-1 or b.grips.keys()!=[1]:
				finish(s,false)
				return
			print("D1 contested box=10 owner=1")
			advance(s)
		elif age>=12 and d.nearest(s.local)==10:
			s.use_key(s.local,KEY_E,true)
			advance(s)
		return
	if phase==2:
		if host:
			if b.place==1:advance(s)
		elif c.held==10 and age>=8:
			s.use_key(s.local,KEY_F,true)
			advance(s)
		return
	if phase==3:
		if b.place==(1 if host else s.local) and d.money==0:advance(s)
		return
	if phase==4:
		if host:
			if d.money:advance(s)
			return
		var offset:Vector2=ROUTE[waypoint]-Vector2(c.position.x,c.position.z)
		if offset.length()>.6:
			c.move=offset.normalized()
		elif waypoint<ROUTE.size()-1:waypoint+=1
		else:
			s.act(KEY_G)
			advance(s)
		return
	if phase==5 and d.money:
		if not client:d.unload(b)
		if not host:s.act(KEY_G)
		advance(s)
	elif phase==6 and age> (50 if host else 20):
		finish(s,b.place==-2 and d.jobs[0]==1 and d.money==300 and d.receipts.size()==1 and d.boxes[11].place==-1 and s.players[0].held==-1 and s.players[1].held==-1)
