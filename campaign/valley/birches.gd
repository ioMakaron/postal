extends RefCounted
# Per 128 m cell, keep a main cohort and one local variation. No changes to placement RNG.
const MODELS=["birch","birch_young","birch_twin","birch_bare","birch_bare_twin","birch_burnt"]
const MIX=["birch_twin","birch_young","birch_twin","birch_young","birch_bare","birch_bare_twin"]
var meshes={}
var record_trees:Callable
var material=ShaderMaterial.new()

func setup(base:Mesh):
	material.shader=preload("res://campaign/valley/birch.gdshader")
	material.set_shader_parameter("atlas",preload("res://campaign/valley/pixels/birch_fans.png"))
	meshes["birch"]=base
	for id in MODELS:
		if id!="birch":
			var model=load("res://campaign/valley/"+id+".glb").instantiate()
			meshes[id]=model.find_children("*","MeshInstance3D",true,false)[0].mesh
			model.free()
		meshes[id].surface_set_material(0,material)

func plant(tile:Node3D,key:Vector2i,transforms:Array[Transform3D]):
	var variant=MIX[hash(key)%MIX.size()]
	var main:Array[Transform3D]=[]
	var other:Array[Transform3D]=[]
	var stride=12 if variant.begins_with("birch_bare") else 3
	for i in transforms.size():
		if (i+hash(key))%stride==0:other.append(transforms[i])
		else:main.append(transforms[i])
	batch(tile,"birch",main)
	batch(tile,variant,other)

func batch(tile:Node3D,id:String,transforms:Array[Transform3D]):
	if transforms.is_empty():return
	if record_trees.is_valid():record_trees.call(tile.position,id,transforms,true)
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=meshes[id]
	mm.instance_count=transforms.size()
	for i in transforms.size():mm.set_instance_transform(i,transforms[i])
	var group=MultiMeshInstance3D.new()
	group.name=id
	group.multimesh=mm
	group.visibility_range_end=325
	group.extra_cull_margin=.75
	if id in ["birch","birch_twin","birch_young"]:
		group.set_meta("birch_transforms",transforms)
		group.set_meta("crown_scale",.71 if id=="birch_young" else 1.)
	tile.add_child(group)
