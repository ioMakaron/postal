extends Node3D
# Run this scene directly. The courier scene and global materials stay untouched.
const MODELS:=[preload("res://courier_fox.glb"),preload("res://characters/eye_lab/fox_socket.glb")]
const Face=preload("res://courier_face.gd")
var portraits:Array[Node3D]=[]
var faces:Array=[]
var socket:MeshInstance3D
var indices:Array[int]=[]
var angle:=0.0
var strength:=.72
var compensate:=true
var age:=0.0
var auto_rotate:=true
var animating:=false
var capture:=""
var caption:=Label.new()
var steps:=0

func _ready()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()>1 and args[0]=="capture_fox":capture=args[1]
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("f3e3c9")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("fff9f1")
	env.environment.ambient_light_energy=.82
	add_child(env)
	var key:=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-37,-31,0)
	key.light_energy=.61
	add_child(key)
	var cam:=Camera3D.new()
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect=Camera3D.KEEP_WIDTH
	cam.size=2.68
	cam.position=Vector3(0,1.57,4)
	for i in 2:
		var holder:=Node3D.new()
		add_child(holder)
		holder.position.x=(i-.5)*1.33
		portraits.append(holder)
		var model:Node3D=MODELS[i].instantiate()
		holder.add_child(model)
		model.name="Fox"
		var face=Face.new()
		face.setup(model)
		faces.append(face)
		for side in ["L","R"]:
			face.set_control("Pupil"+side+"X",0)
			face.set_control("Pupil"+side+"Y",0)
			face.set_control("Lid"+side,0)
		if i==1:
			# Derive a local shader with the same fur, masks, blink and highlight as main.
			var variant:=Shader.new()
			var source:String=face.material.shader.code
			variant.code=source.replace("void fragment() {","uniform float slope_px=0.0;\nvoid fragment() {").replace("p-vec2(pupil_x,", "p+vec2(slope_px*(COLOR.a-0.29),0.0)-vec2(pupil_x,")
			face.material.shader=variant
			socket=model.find_children("*","MeshInstance3D",true,false)[0]
			for name_key in ["FlattenL","FlattenR"]:
				indices.append(socket.find_blend_shape_by_name(name_key))
			print("SOCKET ",indices)
			assert(indices.min()>=0)
			assert(model.find_children("*","Skeleton3D",true,false)[0].get_bone_count()==19)
			assert(model.find_children("*","AnimationPlayer",true,false)[0].get_animation_list().size()>=23)
	var canvas:=CanvasLayer.new()
	add_child(canvas)
	for i in 2:
		var title:=Label.new()
		canvas.add_child(title)
		title.anchor_left=i*.5
		title.anchor_right=(i+1)*.5
		title.offset_top=15
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		title.text=["ИСХОДНАЯ ЛИСА","ВОГНУТЫЕ ГЛАЗА"][i]
		title.add_theme_font_size_override("font_size",21)
		title.add_theme_color_override("font_color",Color("4b352d"))
	var bar:=ColorRect.new()
	canvas.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top=-58
	bar.color=Color("192735")
	bar.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_color_override("font_color",Color("ffedce"))
	caption.add_theme_font_size_override("font_size",18)

func _unhandled_key_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE:auto_rotate=not auto_rotate
			KEY_B:animating=not animating
			KEY_C:compensate=not compensate
			KEY_R:
				angle=0
				auto_rotate=false

func _process(dt:float)->void:
	age+=dt
	steps+=1
	var turn:=float(Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_LEFT))
	if turn!=0:
		auto_rotate=false
		angle=clampf(angle+turn*dt*50,-72,72)
	elif auto_rotate:angle=sin(age*.8)*43
	strength=clampf(strength+dt*(float(Input.is_key_pressed(KEY_UP))-float(Input.is_key_pressed(KEY_DOWN))),0,1)
	if capture!="":
		angle=[0,25,45,-35,60,30][mini(5,steps/5)]
		if steps>=25:animating=true
		if steps==25:
			for face in faces:face.next_blink=age-.04
	for i in 2:
		portraits[i].rotation.y=deg_to_rad(angle)
		var face=faces[i]
		for side in ["L","R"]:
			if animating:
				face.clear_controls()

			else:
				face.set_control("Lid"+side,0)
				face.set_control("Pupil"+side+"X",0)
		face.update(dt,"Idle",age,0,100,0)
	var slope:=clampf(tan(deg_to_rad(angle)),-1.65,1.65)
	faces[1].material.set_shader_parameter("slope_px",slope*strength*23.36*.68 if compensate else 0.0)
	for i in 2:
		var amount:float=faces[1].controls["Lid"+["L","R"][i]]
		socket.set_blend_shape_value(indices[i],1-strength*(1-amount))
	var status:="Поворот %+.0f°   •   %.0f мм   •   %s"%[angle,61*strength,"Мимика" if animating else "Взгляд зафиксирован"]
	status+="   •   UV "+("вкл" if compensate else "выкл")
	caption.text=status if capture!="" else status+"    |    ← →  Поворот    ↑ ↓  Глубина    Пробел  Авто    B  Мимика    C  UV    R  Анфас"
	if capture!="" and steps%5==4:
		RenderingServer.frame_post_draw.connect(save_view.bind(steps/5),CONNECT_ONE_SHOT)
func save_view(index:int)->void:
	var image:=get_viewport().get_texture().get_image()
	image.save_png(capture+"/fox%d.png"%index)
	if index==5:
		print("EYE LAB OK")
		get_tree().quit()
