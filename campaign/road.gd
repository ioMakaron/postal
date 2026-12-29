extends RefCounted
# Time windows are fixed before the player sets out. No discovery state.
const START := 76.0
const END := 106.0
const WIDTH := 4.6
var previous := Vector3.ZERO
var tracked := false
var layout_seed := 1
var scheduled_day := 0
var silence_start := -10.0
var loop_start := -10.0

func schedule(day:int):
	if scheduled_day==day:return
	scheduled_day=day
	silence_start=-10
	loop_start=-10
	if day<5:return
	if day==5:
		silence_start=12
		loop_start=21
		return
	var rng:=RandomNumberGenerator.new()
	rng.seed=layout_seed+day*196613
	var wave:=.5+.5*sin(day*.75)
	if rng.randf()<.12+.2*wave:silence_start=rng.randf_range(8,17)
	if rng.randf()<.05+.16*wave:loop_start=rng.randf_range(18,21)

func setup(scene):
	layout_seed=randi()
	var land=scene.field.landscape
	var birches:Array[Transform3D]=[]
	var pines:Array[Transform3D]=[]
	for z in [61,91,121]:
		var t:=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*1.2),Vector3(4.9,0,z-7))
		birches.append(t)
		land.tree_collision(t)
		for offset in [-12,-3,5,12]:
			for side in [-1,1]:
				var tree:=Transform3D(Basis(Vector3.UP,float(offset)),Vector3(-9.5 if side==-1 else 15,0,z+offset))
				pines.append(tree)
				land.tree_collision(tree)
		if z!=61 and ResourceLoader.exists("res://campaign/arrival/shelter.gd"):
			var shelter=load("res://campaign/arrival/shelter.gd").new()
			shelter.landscape=land
			shelter.position=Vector3(-5.9,0,z+3)
			shelter.rotation.y=PI*.5
			scene.field.add_child(shelter)
			shelter.add_sign(Vector3(4,0,.6),"ПОЧТА")
	land.scatter_trees(land.birch,land.birch_lod,birches,115)
	land.scatter_trees(land.evergreen,land.evergreen_lod,pines,110)

func step(scene,hour:float):
	var c:Courier=scene.players[0]
	var now:Vector3=scene.bike.position if c.seat>=0 else c.position
	var last:=previous
	previous=now
	if not tracked:
		tracked=true
		return
	if loop_start<0 or hour<loop_start or hour>=loop_start+2.5:return
	if maxf(absf(now.x),absf(last.x))>WIDTH or now.distance_to(last)>3:return
	if last.z<START or last.z>=END:return
	var distance:=0.0
	if now.z>=END:distance=START-END
	elif now.z<START:distance=END-START
	if distance==0:return
	var offset:=Vector3.BACK*distance
	c.position+=offset
	previous+=offset
	scene.pivot.position+=offset
	if c.seat>=0:scene.bike.position+=offset
	for b:Parcel in scene.depot.boxes:
		if b.grips.has(0) or b.place==0 or (b.place==2 and c.seat>=0):
			b.position+=offset
