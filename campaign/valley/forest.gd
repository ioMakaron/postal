extends RefCounted
## A cell contains the same species, transforms and rotations as the local forest.
## Upload the entire MultiMesh buffer in one operation. Keep no separate trees in RAM.
const BLOCK=384
const CELLS=5
var material=ShaderMaterial.new()
var quad=QuadMesh.new()
var blocks={}
var pending:Array[Vector2i]=[]
var center=Vector2i(-200,-200)
var cells:Dictionary
var world
var near_materials:Array[ShaderMaterial]=[]

func setup(v):
	world=v
	# Keep the bake runnable in a clean checkout before the cache exists.
	if not ResourceLoader.exists("res://campaign/valley/forest.res"):return
	cells=load("res://campaign/valley/forest.res").get_meta("cells")
	material.shader=preload("res://campaign/valley/canopy.gdshader")
	material.set_shader_parameter("silhouettes",preload("res://campaign/valley/pixels/tree_views.png"))
	quad.material=material
	near_materials=[v.birches.material,v.trees.leaf,v.trees.conifer,v.trees.charred,material]

func track(p:Vector3):
	for mat in near_materials:mat.set_shader_parameter("tree_focus",p)

func stream():
	if not pending.is_empty():grow(pending.pop_back())

func update(near_cell:Vector2i,teleport:bool):
	var cell=near_cell/3
	if cell==center:
		if teleport:
			while not pending.is_empty():stream()
		return
	center=cell
	pending.clear()
	for key in blocks.keys():
		var delta:Vector2i=(key-cell).abs()
		if maxi(delta.x,delta.y)>CELLS:
			blocks[key].queue_free()
			blocks.erase(key)
	for x in range(maxi(0,cell.x-CELLS),mini(32,cell.x+CELLS+1)):
		for z in range(maxi(0,cell.y-CELLS),mini(21,cell.y+CELLS+1)):
			var key=Vector2i(x,z)
			if not cells.has(key) or blocks.has(key):continue
			if teleport:grow(key)
			else:pending.append(key)
	pending.sort_custom(func(a,b):return a.distance_squared_to(cell)>b.distance_squared_to(cell))

func grow(key:Vector2i):
	var item=cells[key]
	var count:int=item[0]
	var raw:PackedByteArray=item[1].decompress(count*64,FileAccess.COMPRESSION_ZSTD)
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=quad
	batch.instance_count=count
	batch.buffer=raw.to_float32_array()
	var group=MultiMeshInstance3D.new()
	group.position=Vector3(key.x*BLOCK,0,key.y*BLOCK)
	group.multimesh=batch
	group.extra_cull_margin=18.
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.visibility_range_end=2120
	world.add_child(group)
	blocks[key]=group
