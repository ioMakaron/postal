class_name RangeMap extends Node3D
const S=preload("res://shape.gd")
const Rural=preload("res://environment/rural_environment.gd")
var landscape=Rural.new()
const WATER_LEVEL:=-.06
var flow:=2.4
# Additional crosswind in m/s, in world coordinates.
var wind:=Vector3.ZERO
var rainfall:=0.0
var sun:=DirectionalLight3D.new()
const DEST:=[Vector3(0,0,-39),Vector3(24,0,-48)]
func block(p:Vector3,d:Vector3,c:String,angle:=0.0)->void:
	var b:=StaticBody3D.new()
	add_child(b)
	b.position=p
	b.rotation.x=angle
	S.hit(b,d)
	if c not in ["9f4939","905735","926442"]:
		S.piece(b,Vector3.ZERO,d,c).material_override=landscape.ground_material(c)

func is_inside_post(p:Vector3)->bool:
	return p.x>-17.0 and p.x<-12.0 and p.z>-8.65 and p.z<-.96 and p.y>=.25 and p.y<3.2

func can_order(p:Vector3)->bool:
	return p.distance_to(Vector3(-3,0,2))<=4.5 or is_inside_post(p)

func surface(p:Vector3)->String:
	if absf(p.z+20)<6 and absf(p.x-10)>3:
		return "Брод" if absf(p.x)<4 else "Река"
	if absf(p.x)<4:return "Асфальт"
	if absf(p.x-10)<3:return "Грунт"
	if absf(p.z)<9:
		if absf(p.x+10)<4:return "Грязь"
		if absf(p.x+19)<4:return "Мокрая трава"
		if absf(p.x+28)<4:return "Камни"
	return "Луг"

func grip(p:Vector3)->float:
	return {"Грязь":.24,"Мокрая трава":.46,"Брод":.52,"Камни":.76,"Грунт":.83}.get(surface(p),1.0)

func _ready()->void:
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("a3cada")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("ffeacd")
	env.environment.ambient_light_energy=.68
	add_child(env)
	add_child(sun)
	add_child(landscape)
	sun.rotation_degrees=Vector3(-48,-32,0)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=48
	sun.light_color=Color("ffe0ac")
	for z:float in [55.5,-75.5]:
		var length:=139.0 if z>0 else 99.0
		block(Vector3(0,-.5,z),Vector3(250,1,length),"879757")
		block(Vector3(0,-.039,z),Vector3(8,.1,length),"62666b")
		block(Vector3(10,-.04,z),Vector3(6,.1,length),"bd9059")
		for k in range(-125,125,5):
			if absf(k-z)<length/2-1:S.piece(self,Vector3(0,.016,k),Vector3(.12,.01,2),"b6af94")
	block(Vector3(0,-3.5,-20),Vector3(250,1,12),"59574c")
	block(Vector3(0,-1.2,-20),Vector3(8,1,12),"88785c")
	for i in [-1,1]:
		block(Vector3(0,-.52,-20+i*5),Vector3(8,.38,2.25),"88785c",-i*.34)
		block(Vector3(0,-1.77,-20+i*3),Vector3(250,.42,6.9),"746b4f",-i*.47)
	block(Vector3(10,-.21,-20),Vector3(6,.46,12.4),"926442")
	for i in range(3):
		var x:float=-10-i*9
		block(Vector3(x,-.04,0),Vector3(8,.12,18),["684637","577e56","837e7a"][i])
		S.signpost(self,Vector3(x,0,-8),surface(Vector3(x,0,0)))
	for i in range(9):
		block(Vector3(17,.09*i,6-i*.65),Vector3(2,.18*(i+1),.65),"ae9279")
		block(Vector3(-29+i%3,.17,i*1.6-6),Vector3(.7,.45,.7),"766b63",i*.3)
		block(Vector3(-6,0,12+i*2),Vector3(4,.4,.4),"74543a",.6)
	for i in range(2):
		block(DEST[i],Vector3(7,.05,7),"af5141")
		S.signpost(self,DEST[i]+Vector3(0,0,-3),["ЛЕСНАЯ  4","ПОЛЕВАЯ  7"][i])
	for entry:Array in [[-3,2,"ПОЧТА  •  E"],[5,3,"МОТОПАРК"],[-4,7,"ОТДЫХ"],[7,-8,"АЗС"],[4,-13,"БРОД   /   МОСТ →"],[-6,-4,"СКЛАД"],[18,8,"ИСПЫТАНИЯ"]]:
		S.signpost(self,Vector3(entry[0],0,entry[1]),entry[2])
	block(Vector3(-3,.5,2),Vector3(1.8,1,1),"9f4939")
	block(Vector3(-4,.24,7),Vector3(2,.48,.7),"905735")
	block(Vector3(7,.75,-8),Vector3(.6,1.5,.6),"c04b34")
	landscape.build(WATER_LEVEL)

func configure_world_light()->void:
	landscape.configure_environment(get_child(0).environment,sun)

func apply_graphics_quality(quality:int)->void:
	landscape.apply_quality(quality,get_child(0).environment,sun)

func update_water_visuals(dt:float,players:Array,parcels:Array,vehicle:Node3D)->void:
	if is_instance_valid(landscape.water_effects):landscape.water_effects.advance(dt,players,parcels,vehicle,flow)
