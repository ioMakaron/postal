extends RefCounted

const MeshBuilder=preload("res://environment/rural_mesh.gd")

static func build(body:Node3D)->void:
	var enamel:=MeshBuilder.new()
	var steel:=MeshBuilder.new()
	var brass:=MeshBuilder.new()
	var paper:=MeshBuilder.new()
	var dark:=Color("383a36")
	var cream:=Color("d6c6a9")
	var gold:=Color("ad8447")
	# Postal scale, dial and shallow brass weighing bowl.
	var base:=Vector3(-2.51,1.63,-.43)
	enamel.rounded_box(base+Vector3(0,.045,0),Vector3(.51,.09,.38),.025,Color("42636a"))
	enamel.rounded_box(base+Vector3(-.06,.22,0),Vector3(.24,.35,.29),.045,Color("42636a"))
	enamel.rounded_box(base+Vector3(-.04,.37,0),Vector3(.18,.22,.40),.043,Color("42636a"))
	paper.rounded_box(base+Vector3(.056,.37,0),Vector3(.018,.165,.33),.007,cream)
	for i in 11:
		var angle:float=lerpf(-1.0,1.0,i/10.0)
		var start:=base+Vector3(.069,.325+cos(angle)*.095,sin(angle)*.145)
		steel.box(start,Vector3(.012,.017,.007),dark,Basis(Vector3.RIGHT,-angle))
	steel.tapered(base+Vector3(.078,.31,0),base+Vector3(.078,.404,-.028),.008,.003,Color("923e2f"),6)
	brass.tapered(base+Vector3(.16,.095,0),base+Vector3(.16,.20,0),.08,.14,gold,20)
	brass.tapered(base+Vector3(.16,.20,0),base+Vector3(.16,.24,0),.14,.18,gold,24)
	brass.tapered(base+Vector3(.16,.24,0),base+Vector3(.16,.195,0),.17,.085,gold.darkened(.17),24)
	# Desk bell and stacked envelopes on the counter.
	var bell:=Vector3(-2.08,1.625,1.37)
	steel.tapered(bell,bell+Vector3.UP*.035,.118,.106,dark,24)
	brass.tapered(bell+Vector3.UP*.03,bell+Vector3.UP*.095,.093,.076,gold,24)
	brass.tapered(bell+Vector3.UP*.095,bell+Vector3.UP*.132,.076,.027,gold,24)
	brass.tapered(bell+Vector3.UP*.128,bell+Vector3.UP*.157,.014,.025,gold,16)
	for i in 5:
		paper.box(Vector3(-2.59,1.635+i*.012,.76),Vector3(.36,.012,.24),cream.darkened(i*.025),Basis(Vector3.UP,sin(i*1.3)*.10))
	# Articulated lamp with metal shade, sitting behind the scale.
	var lamp:=Vector3(-2.83,1.63,-.98)
	steel.tapered(lamp,lamp+Vector3.UP*.04,.12,.10,dark,16)
	var elbow:=lamp+Vector3(-.10,.42,0)
	var neck:=lamp+Vector3(.20,.61,.02)
	steel.tapered(lamp+Vector3.UP*.04,elbow,.016,.016,dark,10)
	steel.tapered(elbow,neck,.016,.016,dark,10)
	steel.tapered(neck,neck+Vector3(.05,-.16,0),.048,.15,dark,20)
	brass.tapered(neck+Vector3(.05,-.16,0),neck+Vector3(.042,-.13,0),.145,.10,gold,20)
	# Reading table, enamel kettle, cup and radio with grille and antenna.
	var kettle:=Vector3(2.04,1.15,-1.15)
	enamel.tapered(kettle,kettle+Vector3.UP*.20,.15,.115,cream,24)
	enamel.tapered(kettle+Vector3.UP*.20,kettle+Vector3.UP*.24,.115,.045,cream,24)
	steel.tapered(kettle+Vector3.UP*.24,kettle+Vector3.UP*.26,.025,.027,dark,12)
	for i in 12:
		var a:=PI*i/12.0
		var b:=PI*(i+1)/12.0
		steel.tapered(kettle+Vector3(cos(a)*.12,.16+sin(a)*.18,0),kettle+Vector3(cos(b)*.12,.16+sin(b)*.18,0),.015,.015,dark,8)
	enamel.tapered(kettle+Vector3(.11,.075,0),kettle+Vector3(.23,.18,0),.048,.024,cream,12)
	var cup:=Vector3(2.15,1.15,-.73)
	enamel.tapered(cup,cup+Vector3.UP*.105,.064,.071,cream,20)
	steel.tapered(cup+Vector3.UP*.105,cup+Vector3.UP*.112,.072,.072,dark,20)
	steel.tapered(cup+Vector3.UP*.109,cup+Vector3.UP*.09,.065,.060,Color("60422b"),20)
	for i in 9:
		var a:=TAU*i/9.0
		var b:=TAU*(i+1)/9.0
		enamel.tapered(cup+Vector3(.069+cos(a)*.040,.054+sin(a)*.040,0),cup+Vector3(.069+cos(b)*.040,.054+sin(b)*.040,0),.009,.009,cream,6)
	var radio:=Vector3(2.65,1.26,-1.07)
	steel.rounded_box(radio,Vector3(.31,.22,.26),.018,dark)
	paper.box(radio+Vector3(-.159,.062,0),Vector3(.012,.038,.21),Color("a9946c"))
	for i in 9:steel.box(radio+Vector3(-.165,-.027,-.085+i*.014),Vector3(.012,.08,.005),Color("777569"))
	brass.box(radio+Vector3(-.168,-.032,.078),Vector3(.014,.055,.036),gold.darkened(.3))
	steel.tapered(radio+Vector3(.09,.11,.08),radio+Vector3(.14,.43,.20),.009,.005,Color("999b91"),8)
	for entry in [[enamel,.52,.06],[steel,.48,.42],[brass,.31,.72],[paper,.91,0.0]]:
		var material:=StandardMaterial3D.new()
		material.vertex_color_use_as_albedo=true
		material.roughness=entry[1]
		material.metallic=entry[2]
		var instance:=MeshInstance3D.new()
		instance.name="PostalInteriorDetail"
		instance.mesh=entry[0].finish()
		instance.material_override=material
		body.add_child(instance)
