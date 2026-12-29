extends Node3D

# The GLB remains usable by itself. Attach this controller for live expressions.
@export_enum("Боря","Семёныч","Зина") var character:=0
@export var talking:=false
var face:=ShaderMaterial.new()
var player:AnimationPlayer
var elapsed:=0.0
var controls:Dictionary={}
var overrides:Dictionary={}
var last_clip:=""

func _ready()->void:
	var mesh:MeshInstance3D=find_children("*","MeshInstance3D",true,false)[0]
	var surface:=mesh.mesh.surface_get_material(0) as StandardMaterial3D
	face.shader=load(get_script().resource_path.get_base_dir()+"/face.gdshader")
	face.set_shader_parameter("atlas",surface.albedo_texture)
	face.set_shader_parameter("rest_map",preload("res://characters/rest_pixels.gd").rest_map(mesh.mesh))
	face.set_shader_parameter("coat_pixels",preload("res://characters/textures/coat_pixels.png"))
	face.set_shader_parameter("stitches",preload("res://characters/textures/stitch_pixels.png"))
	face.set_shader_parameter("character",character)
	mesh.material_override=face
	player=find_children("*","AnimationPlayer",true,false)[0]
	for key in ["Idle","Talk"]:
		player.get_animation(key).loop_mode=Animation.LOOP_LINEAR
	_process(0.0)

# Same names and front-view convention as courier_face.gd.
func set_control(key:String,value:float)->void:
	if not controls.has(key) or not is_finite(value):return
	var low:=-1.0 if key.begins_with("Pupil") or key.begins_with("Mouth") else 0.0
	overrides[key]=clampf(value,low,1.2 if key.begins_with("Eye") else 1.0)

func clear_controls()->void:
	overrides.clear()

func drive(key:String,target:float,dt:float,rate:float=14.0)->float:
	var k:=rate
	if overrides.has(key):
		target=overrides[key]
		k=12.0
	var result:=lerpf(controls.get(key,target),target,1.0-exp(-k*dt))
	controls[key]=result
	return result

func _process(dt:float)->void:
	if not player:return
	var clip:="Talk" if talking else "Idle"
	if clip!=last_clip:
		player.play(clip,.22)
		last_clip=clip
	elapsed+=dt
	var clock:=elapsed+character*.89
	var t:=fposmod(clock,3.81+.22*character)-1.3
	var blink:=smoothstep(0,.07,t)*(1.0-smoothstep(.104,.215,t))
	var glance:=sin(clock*1.52)*.46
	for side in ["L","R"]:
		var opening:=drive("Eye"+side,1.0,dt)
		var lid:=drive("Lid"+side,blink,dt,63)
		var x:=drive("Pupil"+side+"X",glance,dt)
		var y:=drive("Pupil"+side+"Y",sin(clock*.87)*.18,dt)
		face.set_shader_parameter("left_eye" if side=="L" else "right_eye",Vector4(opening,lid,x,y))
	var syllable:=(.54+.46*sin(elapsed*19.0))*(.7+.3*sin(elapsed*7.0))
	var jaw:=drive("MouthOpen",syllable if talking else 0.0,dt,24)
	var smile:=drive("MouthSmile",.4 if talking else 0.0,dt)
	face.set_shader_parameter("lips",Vector2(jaw,smile))
