extends RefCounted
# Per-character UV rig. L/R are the left/right sides in the front view.
# Eye opens 0..1.25, Lid closes 0..1, pupil X/Y goes right/up -1..1.
# MouthOpen 0..1, MouthSmile -1 (frown) to 1 (grin).
const FACE_SHADER=preload("res://courier_face.gdshader")
var material:=ShaderMaterial.new()
var controls:={"EyeL":1.0,"EyeR":1.0,"LidL":0.0,"LidR":0.0,
	"PupilLX":0.0,"PupilLY":0.0,"PupilRX":0.0,"PupilRY":0.0,
	"MouthOpen":0.0,"MouthSmile":0.0}
var overrides:Dictionary={}
var releasing:Dictionary={}
var clock:=0.0
var next_blink:=1.15
var blink_index:=0

func setup(model:Node3D)->void:
	var meshes:=model.find_children("*","MeshInstance3D",true,false)
	assert(meshes.size()==1)
	var face:MeshInstance3D=meshes[0]
	material.shader=FACE_SHADER
	var cat:=model.name=="Cat"
	material.set_shader_parameter("cat",cat)
	material.set_shader_parameter("rest_map",preload("res://characters/rest_pixels.gd").rest_map(face.mesh))
	material.set_shader_parameter("uniform_sheet",preload("res://characters/textures/fox_uniform.png"))
	material.set_shader_parameter("fox_eyes",preload("res://characters/textures/fox_eyes.png"))
	material.set_shader_parameter("fox_ink",preload("res://characters/textures/cat_ink.png") if cat else preload("res://characters/textures/fox_ink.png"))
	material.set_shader_parameter("muzzle",preload("res://characters/textures/cat_muzzle.png") if cat else preload("res://characters/textures/fox_muzzle.png"))
	face.material_override=material
	if model.name=="Cat":
		clock=.38
		blink_index=2

func set_control(key:String,value:float)->void:
	if not controls.has(key) or not is_finite(value):return
	var low:=-1.0 if key.begins_with("Pupil") or key=="MouthSmile" else 0.0
	var high:=1.25 if key.begins_with("Eye") else 1.0
	releasing.erase(key)
	overrides[key]=clampf(value,low,high)

func clear_controls()->void:
	for key in overrides:releasing[key]=true
	overrides.clear()

func drive(key:String,target:float,dt:float,rate:float)->float:
	# Manual targets can cross the entire range in one input event.
	# Preserve the brief automatic blink while easing user poses.
	if overrides.has(key) or releasing.has(key):rate=16.0 if key.begins_with("Lid") else 10.0
	var value:=lerpf(controls[key],overrides.get(key,target),1.0-exp(-rate*dt))
	if releasing.has(key) and absf(target-value)<.02:releasing.erase(key)
	controls[key]=value
	return value

func update(dt:float,state:String,age:float,kg:float,stamina:float,turn:float,load_effort:=0.0,lean:=0.0)->void:
	clock+=dt
	if clock>next_blink+.250:
		next_blink+=[3.28,2.67,.34,4.83,2.92,3.57][blink_index%6]
		blink_index+=1
	var t:=clock-next_blink
	var blink:=smoothstep(0,.082,t)*(1-smoothstep(.134,.246,t))
	if state=="Land":
		blink=maxf(blink,smoothstep(0,.083,age)*(1-smoothstep(.13,.248,age)))
	elif state=="Tumble":
		blink=maxf(blink,smoothstep(.39,.48,age)*(1-smoothstep(1.06,1.18,age)))
	var fright:=state in ["BraceL","BraceR","Air"] or (state=="Tumble" and age<.42)
	var effort:=clampf(maxf(kg/39.0,(39-stamina)/39.0),0,1)
	effort=maxf(effort,load_effort)
	fright=fright or absf(lean)>.74
	if state in ["Sprint","Toss","Tumble"]:effort=maxf(effort,.87)
	if state=="Ride":effort=maxf(effort,.38)
	var breath:=fposmod(clock,1.16)
	var pant:=smoothstep(.0,.38,breath)*(1-smoothstep(.54,1.14,breath))
	var glance:=fposmod(clock,5.8)
	var look:=clampf(turn*.82-lean*.56,-1,1)
	if state=="Idle":
		look+=.87*(smoothstep(.32,.43,glance)-smoothstep(1.18,1.31,glance))-.78*(smoothstep(2.38,2.54,glance)-smoothstep(3.44,3.58,glance))
	var up:=-.72 if state in ["Take","Place"] else (.36 if fright else 0.0)
	for side:String in ["L","R"]:
		var eye:=drive("Eye"+side,1.25 if fright else 1.0-.51*effort,dt,14)
		var lid:=drive("Lid"+side,maxf(blink,clampf(1-eye*2,0,1)),dt,48)
		var x:=drive("Pupil"+side+"X",clampf(look,-1,1),dt,23)
		var y:=drive("Pupil"+side+"Y",up,dt,19)
		material.set_shader_parameter("eye_l" if side=="L" else "eye_r",Vector4(eye,lid,x,y))
	var lips:=drive("MouthOpen",.95 if fright else effort*(.10+.72*pant),dt,16)
	var smile:=drive("MouthSmile",.64 if state=="Idle" else -effort,dt,10)
	material.set_shader_parameter("mouth",Vector2(lips,smile))
