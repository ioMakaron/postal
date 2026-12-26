extends RefCounted

const TerrainShader = preload("res://environment/terrain.gdshader")
const StructureShader = preload("res://environment/timber.gdshader")
const TEXTURE_ROOT := "res://environment/textures/"
var terrain_cache:Dictionary={}
var structure_cache:Dictionary={}
var texture_cache:Dictionary={}

func texture(asset:String,suffix:String)->Texture2D:
	var key:=asset+"_"+suffix
	if not texture_cache.has(key):
		texture_cache[key]=load(TEXTURE_ROOT+key+".jpg")
	return texture_cache[key]

func terrain(color:String)->ShaderMaterial:
	if terrain_cache.has(color):return terrain_cache[color]
	var colors:Dictionary={
		"879757":"626843", "62666b":"555653", "bd9059":"8b7959", "59574c":"55544b",
		"88785c":"80725b", "746b4f":"68624d", "926442":"75624d", "684637":"675344",
		"577e56":"526348", "837e7a":"76716a", "a98865":"95816a", "ae9279":"8c795f",
		"766b63":"77736a", "74543a":"695037", "af5141":"766959", "c04b34":"8d5743"}
	var asset:String={"62666b":"asphalt","bd9059":"gravel","59574c":"stone","88785c":"gravel","746b4f":"mud","684637":"mud","837e7a":"gravel","766b63":"stone","74543a":"wood","af5141":"gravel","a98865":"gravel","ae9279":"stone","c04b34":"roof"}.get(color,"forest")
	var kind:int={"62666b":1,"bd9059":2,"879757":0,"577e56":5,"684637":5,"837e7a":5}.get(color,4)
	var scale:float={"asphalt":2.6,"forest":2.0,"mud":2.0,"gravel":2.5,"stone":1.5,"wood":1.5,"roof":1.4}.get(asset,2.0)
	var material:=ShaderMaterial.new()
	material.shader=TerrainShader
	material.set_shader_parameter("base_color",Color(colors.get(color,color)))
	material.set_shader_parameter("surface_kind",kind)
	if kind==5:
		material.set_shader_parameter("patch_center",Vector2({"684637":-10,"577e56":-19,"837e7a":-28}.get(color,0),0.0))
	material.set_shader_parameter("meters_per_tile",scale)
	for pair in [["albedo_map","albedo"],["normal_map","normal"],["arm_map","arm"]]:
		material.set_shader_parameter(pair[0],texture(asset,pair[1]))
	for overlay in ["forest","mud"]:
		for suffix in ["albedo","normal","arm"]:
			material.set_shader_parameter(overlay+"_"+suffix,texture(overlay,suffix))
	terrain_cache[color]=material
	return material

func structure(asset:String)->ShaderMaterial:
	if structure_cache.has(asset):return structure_cache[asset]
	var material:=ShaderMaterial.new()
	material.shader=StructureShader
	var map_asset:="bark" if asset=="birch" else asset
	material.set_shader_parameter("birch_bark",asset=="birch")
	material.set_shader_parameter("texture_scale",{"painted_wood":.82,"wood":.74,"roof":.9,"bark":1.1,"concrete":.68,"stone":.88}.get(asset,.8))
	material.set_meta("normal_strength",{"painted_wood":.42,"wood":.62,"roof":.78,"bark":.60,"birch":.48,"concrete":.64,"stone":.75}.get(asset,.65))
	material.set_shader_parameter("palette_mix",{"painted_wood":.78,"wood":.60,"roof":.50,"bark":.15,"concrete":.22,"stone":.28}.get(asset,.50))
	for pair in [["albedo_map","albedo"],["normal_map","normal"],["arm_map","arm"]]:
		material.set_shader_parameter(pair[0],texture(map_asset,pair[1]))
	structure_cache[asset]=material
	return material

func apply_quality(quality:int)->void:
	var strength:float=[.38,.65,.82,1.0][quality]
	for material:ShaderMaterial in terrain_cache.values():material.set_shader_parameter("normal_strength",strength)
	for material:ShaderMaterial in structure_cache.values():material.set_shader_parameter("normal_strength",strength*float(material.get_meta("normal_strength")))
