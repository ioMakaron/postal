extends RefCounted
## Tree catalog for Valley.tscn. Reuse the same imported meshes in yards and streamed cells.
const CONIFERS=["pine","pine_young","pine_wind","spruce","spruce_young","larch"]
const BROADLEAF=["autumn_tree","aspen","rowan","apple","aspen_bare","rowan_bare","oak_bare","apple_bare","willow_bare","elm_bare"]
const BURNT=["pine_burnt","spruce_burnt","hollow_burnt","oak_burnt","split_burnt","orchard_burnt","snag_burnt","birch_burnt"]
const SCAR=Vector2(2642,2756)
const SCAR_RADIUS=24.
const FOREST=["autumn_tree","aspen","rowan","aspen","autumn_tree","aspen","autumn_tree","rowan"]
const BARE=["aspen_bare","rowan_bare","oak_bare","elm_bare"]
const YARD=["apple","rowan","autumn_tree","apple","rowan","apple","autumn_tree","apple_bare"]
var meshes={}
var conifer=ShaderMaterial.new()
var leaf=ShaderMaterial.new()
var charred=ShaderMaterial.new()

func setup(world):
	conifer.shader=preload("res://campaign/valley/birch.gdshader")
	conifer.set_shader_parameter("atlas",preload("res://campaign/valley/pixels/conifer_fans.png"))
	conifer.set_shader_parameter("sway",.46)
	leaf.shader=conifer.shader
	leaf.set_shader_parameter("atlas",preload("res://campaign/valley/pixels/deciduous_fans.png"))
	leaf.set_shader_parameter("sway",.78)
	charred.shader=preload("res://campaign/valley/charred.gdshader")
	charred.set_shader_parameter("bark",preload("res://campaign/valley/pixels/charred_bark.png"))
	meshes.merge(world.birches.meshes)
	meshes.pine=world.resources.pine
	meshes.autumn_tree=world.detail.pieces.autumn_tree
	for id in CONIFERS+BROADLEAF+BURNT:
		if id=="birch_burnt":continue
		if not meshes.has(id):
			var model=load("res://campaign/valley/"+id+".glb").instantiate()
			meshes[id]=model.find_children("*","MeshInstance3D",true,false)[0].mesh
			model.free()
		var mat:Material=charred
		if id in CONIFERS:mat=conifer
		elif id in BROADLEAF:mat=leaf
		meshes[id].surface_set_material(0,mat)
	world.detail.pieces.merge(meshes)

func wind(strength:float):
	conifer.set_shader_parameter("gust",strength)
	leaf.set_shader_parameter("gust",strength)

func broadleaf(key:Vector2i,p:Vector3,n:int)->String:
	if p.y<4.2:return "willow_bare" if n%3==0 else "aspen"
	var seed=hash(key)
	if seed%13==0:return BARE[(seed>>5)%BARE.size()]
	return FOREST[seed%FOREST.size()]

func conifers(tile:Node3D,key:Vector2i,transforms:Array[Transform3D],detail):
	# Vary the dominant species by stand. Preserve the existing road and water masks,
	# terrain heights, orientations and RNG sequence. Never allocate one node per tree.
	var groups={}
	var seed=hash(key)
	var main="spruce" if (seed>>4)%5<2 else "pine"
	var accent=CONIFERS[(seed>>8)%CONIFERS.size()]
	# A second draw is useful only in dense stands.
	if transforms.size()<48:
		main=accent if seed%3==0 else main
		accent=main
	var near_scar=key==Vector2i(floori(SCAR.x/128.),floori(SCAR.y/128.))
	var burnt_count=0
	for i in transforms.size():
		var t=transforms[i]
		var id=accent if (seed+i)%4==0 else main
		if near_scar:
			var p=tile.position+t.origin
			if Vector2(p.x,p.z).distance_squared_to(SCAR)<SCAR_RADIUS*SCAR_RADIUS:
				id=BURNT[burnt_count%BURNT.size()]
				burnt_count+=1
		if not groups.has(id):groups[id]=[]
		groups[id].append(t)
	detail.display(groups,tile,620.,true)

func visit_scar(world):
	world.jump(Vector3(SCAR.x,0,SCAR.y))
	world.heading=1.18
	world.pitch=-.22
	world.distance=32.
	world.view_lift=2.3
	world.focus.y+=world.view_lift
	world.update_view()
