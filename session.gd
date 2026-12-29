extends Node3D
const Paper=preload("res://paper.gd")
const Archive=preload("res://archive.gd")
var save_path:="user://shift_v1.dat"
var balance_assist:=false
var settings_path:="user://graphics_settings.cfg"
var sensitivity:=.003
var graphics_quality:=1
var render_scale:=1.0
const PixelFilter=preload("res://campaign/valley/pixel_filter.gd")
var filter_index:=0
var pixel_filter=PixelFilter.new()
var gameplay_fov:=68.0
var camera_distance:=5.0
var shoulder:=1.0
var photo_mode:=false
var photo_yaw:=0.0
var photo_distance:=5.0
var prior_pitch:=0.0
var selected:=-1
var card:PanelContainer
var orbit:=PI+.3
var debug_on:=false
var bike:=Sidecar.new()
var depot:=Depot.new()
var duo:=false
var field:=RangeMap.new()
var players:Array[Courier]=[]
var local:=0
var active:=false
var guest:=0
var pivot:=Node3D.new()
var arm:=SpringArm3D.new()
var cam:=Camera3D.new()
var yaw:=0.0
var tick:=0
var frames:Array=[]
const SHOP_PRICES:=[120,180,240,300]
const SNAPSHOT_PART:=1100
var incoming_tick:=-1
var incoming:=PackedByteArray()
var smoke:=""
var delivery_test:RefCounted
var last_input:=0
var last_signal:=[-180,-180]
var last_action:=0
var panel:=CanvasLayer.new()
var page:="Главная"
var ui:=VBoxContainer.new()
var ip:=LineEdit.new()
var hud:=Label.new()
var note:=""
var campaign
const STORY_PATH="user://probation_solo_v1.dat"

func start_story(resume:=false)->void:
	play("solo")
	save_path=STORY_PATH
	campaign=preload("res://campaign/shift.gd").new()
	add_child(campaign)
	campaign.setup(self)
	if resume:load_world()
	else:campaign.arrive()

func _ready()->void:
	load_settings()
	add_child(field)
	for i in 2:
		var c:=Courier.new()
		add_child(c)
		c.build(i==1)
		c.position=Vector3(i*1.6,0,5)
		players.append(c)
	add_child(depot)
	depot.setup(players,field)
	add_child(bike)
	bike.setup(depot)
	for i in 2:
		players[i].motion.depot=depot
		players[i].motion.bike=bike
		players[i].motion.role=i
	depot.report.connect(func()->void: note=depot.receipts.back())
	enable_guest(false)
	add_child(pivot)
	pivot.add_child(arm)
	arm.add_child(cam)
	arm.spring_length=5
	arm.rotation.x=-.27
	arm.collision_mask=1
	pivot.position=Vector3(0,1.05,5)
	multiplayer.peer_connected.connect(joined)
	multiplayer.peer_disconnected.connect(left)
	multiplayer.server_disconnected.connect(stop)
	multiplayer.connection_failed.connect(stop)
	add_child(pixel_filter)
	add_child(panel)
	card=Paper.setup(panel,ui,hud)
	pivot.rotation.y=PI-.40
	cam.fov=42
	var environment:Environment=field.get_child(0).environment
	environment.background_color=Color("f3e4ca")
	environment.ambient_light_color=Color("f5ede7")
	environment.ambient_light_energy=.52
	field.visible=false
	field.sun.visible=true
	field.sun.reparent(self)
	field.sun.rotation_degrees=Vector3(-38,155,0)
	field.sun.light_energy=.50
	field.sun.light_color=Color("fff4ed")
	hud.visible=false
	players[0].animate(.016)
	arm.spring_length=3.4
	arm.rotation.x=-.045
	cam.h_offset=-.75
	menu("Главная")
	if ip.text.is_empty():ip.text="127.0.0.1"
	var args:=OS.get_cmdline_user_args()
	if args.size():
		if args[0]=="field":
			play("duo")
			for frame in 20:await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("postal-field.png"))
			get_tree().quit()
			return
		if args[0]=="portrait":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("postal-view.png"))
			get_tree().quit()
			return
		smoke=args[0]
		if smoke in ["d1_solo","d1_host","d1_client"]:
			delivery_test=load("res://delivery_test.gd").new()
			play(smoke.trim_prefix("d1_"))
			if active:print("D1 READY")
			else:get_tree().quit(1)
		else:play(smoke)
func enable_guest(on:bool)->void:
	players[1].visible=on
	players[1].collision_layer=2 if on else 0
func joined(id:int)->void:
	print("joined ",id)
	if multiplayer.is_server():
		guest=id
		enable_guest(true)
func left(id:int)->void:
	if id==guest:
		var guest_player:=players[1]
		if guest_player.seat>=0 or guest_player.carried_by>=0:
			guest_player.stand_at(guest_player.position)
		depot.release(1)
		for b in depot.boxes:
			if b.place==1:depot.discard(1,b)
		guest=0
		enable_guest(false)
func stop()->void:
	active=false
	pixel_filter.hide()
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	guest=0
	local=0
	enable_guest(false)
	get_tree().call_deferred("reload_current_scene")
var is_cat:=false
func select_species(cat:bool)->void:
	if active or cat==is_cat:return
	is_cat=cat
	var c:=players[0]
	c.set_species(cat)
	c.motion.depot=depot
	c.motion.bike=bike
	c.animate(.016)

func play(mode:String)->void:
	if mode!="solo":select_species(false)
	var peer:=ENetMultiplayerPeer.new()
	var err:=OK
	if mode=="host":
		if smoke!="":peer.set_bind_ip("127.0.0.1")
		err=peer.create_server(24580,1)
	if mode=="client":err=peer.create_client(ip.text.strip_edges(),24580)
	print("peer ",mode," ",err," ",ip.text)
	if err!=OK:
		hud.visible=true
		hud.text=error_string(err)
		return
	if mode in ["host","client"]:multiplayer.multiplayer_peer=peer
	local=int(mode=="client")
	duo=mode in ["duo","lab"]
	enable_guest(local==1 or duo)
	bike.freeze=local==1
	if local==1:bike.collision_layer=0
	for b in depot.boxes:
		b.replica=local==1
		b.locate(b.place,b.slot)
	field.visible=true
	field.configure_world_light()
	apply_graphics()
	hud.visible=true
	cam.fov=gameplay_fov
	arm.spring_length=camera_distance
	arm.rotation.x=-.21
	cam.h_offset=0
	active=true
	menu("")
func load_settings()->void:
	var settings:=ConfigFile.new()
	if settings.load(settings_path)!=OK:return
	filter_index=PixelFilter.read_index(settings)
	balance_assist=settings.get_value("gameplay","balance_assist",false)==true
	var quality:Variant=settings.get_value("graphics","quality",1)
	var scale:Variant=settings.get_value("graphics","scale",1.0)
	var fov:Variant=settings.get_value("camera","fov",68.0)
	var mouse:Variant=settings.get_value("camera","sensitivity",.003)
	if quality is int:graphics_quality=clampi(quality,0,3)
	if scale is float and is_finite(scale):render_scale=clampf(scale,.65,1.0)
	if fov is float and is_finite(fov):gameplay_fov=clampf(fov,60.0,84.0)
	if mouse is float and is_finite(mouse):sensitivity=clampf(mouse,.0015,.006)

func save_settings()->void:
	var settings:=ConfigFile.new()
	settings.set_value("gameplay","balance_assist",balance_assist)
	settings.set_value("graphics","quality",graphics_quality)
	settings.set_value("graphics","scale",render_scale)
	settings.set_value("graphics","pixel_filter",filter_index)
	settings.set_value("camera","fov",gameplay_fov)
	settings.set_value("camera","sensitivity",sensitivity)
	if settings.save(settings_path)!=OK:note="Ошибка сохранения настроек"

func renderer_options()->Array:
	var options:=[
		["Vulkan Mobile","mobile","vulkan"],
		["Vulkan Forward+","forward_plus","vulkan"],
		["OpenGL Compatibility","gl_compatibility","opengl3"]]
	if OS.get_name()=="Windows":
		options.append(["DirectX 12 Mobile","mobile","d3d12"])
		options.append(["DirectX 12 Forward+","forward_plus","d3d12"])
	return options

func switch_renderer(index:int)->void:
	if active:return
	var options:=renderer_options()
	if index<0 or index>=options.size():return
	var target:Array=options[index]
	var args:=PackedStringArray(["--rendering-method",target[1],"--rendering-driver",target[2]])
	if OS.has_feature("editor"):args.append_array(["--path",ProjectSettings.globalize_path("res://")])
	OS.set_restart_on_exit(true,args)
	get_tree().quit()

func apply_graphics()->void:
	pixel_filter.configure(filter_index if active or field.visible else 0)
	get_viewport().scaling_3d_scale=render_scale
	get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X,Viewport.MSAA_4X][graphics_quality]
	if active or field.visible:field.apply_graphics_quality(graphics_quality)

func menu(which:String)->void:
	if campaign and which=="Заказы" and campaign.greet():return
	if photo_mode and which!="":set_photo_mode(false)
	card.get_parent().open_page(which)

func set_photo_mode(enabled:bool)->void:
	if enabled and (not active or page!=""):return
	if photo_mode==enabled:return
	photo_mode=enabled
	if enabled:
		clear_controls()
		photo_yaw=yaw
		photo_distance=camera_distance
		prior_pitch=arm.rotation.x
	else:
		arm.rotation.x=prior_pitch
	card.get_parent().gauges.visible=not enabled
	hud.visible=false

func capture_photo(directory:="user://photos")->String:
	if not photo_mode:return ""
	await RenderingServer.frame_post_draw
	if not photo_mode:return ""
	if DirAccess.make_dir_recursive_absolute(directory)!=OK:
		note="Не удалось создать каталог фотографий"
		return ""
	var path:=directory.path_join("postal-%d-%d.png"%[int(Time.get_unix_time_from_system()),Time.get_ticks_msec()])
	var result:=get_viewport().get_texture().get_image().save_png(path)
	note="Фотография сохранена: "+path.get_file() if result==OK else "Ошибка записи фотографии"
	return path if result==OK else ""

func state()->Array:
	return [players[0].state(),players[1].state(),depot.state(),bike.state()]
func save_world()->void:
	if campaign:
		note="Смена сохранена" if campaign.save_game() else "Ошибка записи"
		return
	note="Смена сохранена" if Archive.checkpoint(state(),save_path) else "Ошибка записи"
func load_world()->void:
	var a:Array
	if campaign:
		a=campaign.load_game()
	else:a=Archive.read(save_path)
	if not campaign and not a:a=Archive.read(save_path+".bak")
	if not a:
		note="Нет исправного сохранения"
		return
	for b in depot.boxes:b.grips.clear()
	for i in 2:
		var c:=players[i]
		c.apply(a[i],1)
		c.held=-1
		c.carried_by=-1
		c.collision_layer=2 if c.visible and c.seat<0 else 0
	depot.apply(a[2],1)
	bike.apply(a[3],1)
	bike.last=bike.linear_velocity
	yaw=players[0].rotation.y
	note="Смена восстановлена"
const Focus=preload("res://interaction.gd")
const SECOND_KEYS:={KEY_ENTER:KEY_E,KEY_KP_ENTER:KEY_E,KEY_PERIOD:KEY_F,KEY_COMMA:KEY_G,KEY_SLASH:KEY_T,KEY_P:KEY_SPACE}
var lift_time:=[0.0,0.0]
var balance_buttons:=0

func clear_controls()->void:
	balance_buttons=0
	lift_time.fill(0.0)

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:clear_controls()

func options(i:int)->Focus:
	var pull:=pressed(KEY_S) if i==local else second_pressed(KEY_DOWN)
	var side:=pressed(KEY_CTRL) if i==local else 0
	return Focus.new(self,i,pull!=0,side!=0)

func use_key(i:int,key:int,pressed_now:bool)->void:
	if not pressed_now:
		if key==KEY_E:lift_time[i]=0.0
		return
	var choice:=options(i)
	if key==KEY_E and choice.primary==Focus.LIFT:
		lift_time[i]=.001
		return
	use_choice(i,choice,choice.primary if key==KEY_E else choice.secondary)

func update_lift(i:int,dt:float)->void:
	if lift_time[i]<=0:return
	var choice:=options(i)
	if choice.primary!=Focus.LIFT:
		lift_time[i]=0.0
		return
	lift_time[i]+=dt
	if lift_time[i]>=Focus.LIFT_SECONDS:
		lift_time[i]=0.0
		use_choice(i,choice,Focus.LIFT)

func use_choice(i:int,choice:Focus,command:int)->void:
	if command==Focus.NONE:return
	if command==Focus.ORDERS:
		if i==local:menu("Заказы")
		return
	if local==0:interact(i,command,choice.target)
	elif connected():request_use.rpc_id(1,command,choice.target)

@rpc("any_peer","reliable")
func request_use(command:int,target:int)->void:
	if not multiplayer.is_server() or guest!=multiplayer.get_remote_sender_id() or tick-last_action<3:return
	last_action=tick
	interact(1,command,target)

func interact(i:int,command:int,target:int)->void:
	var choice:=Focus.new(self,i,command==Focus.PULL,target==2)
	if choice.target!=target or command not in [choice.primary,choice.secondary]:return
	var c:=players[i]
	var partner:=players[1-i]
	match command:
		Focus.GRAB,Focus.RELEASE:depot.grab(i)
		Focus.PACK:pack_load(i)
		Focus.LOW_GRIP,Focus.HIGH_GRIP:depot.change_grip(i)
		Focus.REST:action(i,KEY_Z)
		Focus.RIDE:bike.board(c,target)
		Focus.EXIT:bike.exit_seat(c)
		Focus.LOAD,Focus.UNLOAD:bike.interact(i,KEY_C)
		Focus.RIGHT_BIKE:bike.interact(i,KEY_Y)
		Focus.REFUEL:bike.interact(i,KEY_U)
		Focus.PUSH,Focus.PULL:
			if target<0:
				bike.interact(i,KEY_H if command==Focus.PULL else KEY_B)
			else:
				var box:=depot.boxes[target]
				var axis:=(box.position-c.position).slide(Vector3.UP).normalized()
				box.nudge(-axis if command==Focus.PULL else axis,12)
		Focus.SHOVE,Focus.TUG:
			var axis:=(partner.position-c.position).slide(Vector3.UP).normalized()
			partner.force=axis*(-6 if command==Focus.TUG else 8)
		Focus.LIFT:
			partner.reset_movement()
			partner.carried_by=i
			partner.collision_layer=0
		Focus.LOWER:partner.stand_at(partner.position)
		Focus.GET_OFF:c.stand_at(c.position)

func _unhandled_input(e:InputEvent)->void:
	if not active:return
	if campaign and campaign.dialog.is_open():return
	if e.is_action_pressed("ui_cancel"):
		if photo_mode:set_photo_mode(false)
		else:menu("Пауза" if page=="" else "")
		return
	if page!="":
		if page in ["Экипировка","Ведомость"] and e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):orbit-=e.relative.x*.01
		return
	if e is InputEventMouseMotion:
		if photo_mode:photo_yaw-=e.relative.x*sensitivity
		else:yaw-=e.relative.x*sensitivity
		arm.rotation.x=clampf(arm.rotation.x-e.relative.y*sensitivity,-1.2,.45)
	if e is InputEventMouseButton:
		if not photo_mode and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			var bit:=4 if e.button_index==MOUSE_BUTTON_LEFT else 8
			if e.pressed:balance_buttons|=bit
			else:balance_buttons&=~bit
			return
		if not e.pressed:return
		var zoom:=float(int(e.button_index==5)-int(e.button_index==4))*.45
		if photo_mode:photo_distance=clampf(photo_distance+zoom,1.8,18.0)
		else:camera_distance=clampf(camera_distance+zoom,2.0,12.0)
	if e is InputEventKey and not e.echo:
		var key:int=e.physical_keycode
		if campaign and key==KEY_R and e.pressed and not photo_mode:
			campaign.handoff()
			return
		if not photo_mode:
			if key in [KEY_E,KEY_F]:
				use_key(local,key,e.pressed)
				return
			if duo and SECOND_KEYS.has(key):
				var second:int=SECOND_KEYS[key]
				if second in [KEY_E,KEY_F]:use_key(1,second,e.pressed)
				elif e.pressed:action(1,second)
				return
		if not e.pressed:return
		if key==KEY_F5:set_photo_mode(not photo_mode)
		elif photo_mode:
			if e.physical_keycode==KEY_F9:capture_photo()
			return
		elif e.physical_keycode==KEY_F4:shoulder=-shoulder
		elif e.physical_keycode==KEY_N:menu("Блокнот")
		elif e.physical_keycode==KEY_K:menu("Карта")
		elif e.physical_keycode==KEY_L and not duo:menu("Связь")
		elif e.physical_keycode==KEY_F2:menu("Снабжение")
		elif e.physical_keycode==KEY_TAB:menu("Ведомость")
		elif e.physical_keycode==KEY_O:menu("Заказы")
		elif e.physical_keycode==KEY_I:menu("Квитанции")
		elif OS.is_debug_build() and e.physical_keycode==KEY_F1:debug_on=not debug_on
		elif OS.is_debug_build() and local==0 and e.physical_keycode==KEY_F6:bike.recover()
		elif key in [KEY_SPACE,KEY_G,KEY_T,KEY_X,KEY_1,KEY_2]:
			act(key)
func pack_load(i:int)->void:
	if depot.auto_pack(i):return
	var text:="Нет безопасной укладки. Груз остался на месте."
	if i==local:note=text
	elif guest:receive_signal.rpc_id(guest,text)

func act(key:int)->void:
	if local==0:action(0,key)
	elif connected():
		var held:=players[local].held
		var target:=depot.nearest(local) if key==KEY_E and held<0 else held
		request.rpc_id(1,key,target,held>=0)
@rpc("authority","call_remote","reliable")
func receive_signal(text:String)->void:
	note=text

func send_signal(i:int,phone:bool)->void:
	if tick-last_signal[i]<180:return
	last_signal[i]=tick
	var channel:="Телефон" if phone else "Рация"
	var text:=channel+" • Напарник вызывает вас"
	if not players[1-i].visible:
		note=channel+" • Напарник не в смене"
		return
	if phone and (players[i].position.distance_to(Vector3(-3,0,2))>30 or players[1-i].position.distance_to(Vector3(-3,0,2))>30):
		if i==1 and guest:receive_signal.rpc_id(guest,"Телефон • Нет сети")
		else:note="Телефон • Нет сети"
		return
	if i==0 and guest:receive_signal.rpc_id(guest,text)
	else:receive_signal(text)

func action(i:int,key:int)->void:
	var c:=players[i]
	if c.down>0 or c.carried_by>=0:return
	var other:=players[1-i]
	if other.carried_by==i:
		if key==KEY_T:
			other.stand_at(other.position)
			other.force=-c.basis.z*6+Vector3.UP*4
		return
	if key in [800,801] and depot.jobs[key-800]==1:depot.jobs[key-800]=3
	if key in [825,826]:
		send_signal(i,key==826)
		return
	if key>=820 and key<824:
		var item:=key-820
		var price:int=SHOP_PRICES[item]
		if not (c.supplies & (1<<item)) and depot.money>=price:
			depot.money-=price
			if campaign:campaign.run.balance=depot.money
			c.supplies|=1<<item
		return
	if key>=900 and key<900+depot.boxes.size():
		bike.load_box(i,depot.boxes[key-900])
		return
	if key==810:c.gear=1-c.gear
	if key>=811 and key<=814 and c.supplies&(1<<(key-811)):
		c.supplies&=~(1<<(key-811))
		c.boost=[30,50,12,40][key-811]
		c.fatigue=maxf(0,c.fatigue-[4,0,8,12][key-811])
		c.stamina=minf(100-c.fatigue,c.stamina+30)
	if key==KEY_Z and c.position.distance_to(Vector3(-4,0,7))<3:
		if campaign:
			campaign.rest()
			return
		c.stamina=100
		c.fatigue=0
		save_world()
	if key in [KEY_V,KEY_C,KEY_U,KEY_Y,KEY_H,KEY_B] and (c.seat>=0 or c.position.distance_to(bike.position)<3.3):
		bike.interact(i,key)
		return
	if c.seat>=0:return
	if key==KEY_SPACE:c.jump=true
	if key==KEY_E:
		if field.can_order(c.position) and c.held<0 and depot.nearest(i)<0:
			if i==local:menu("Заказы")
		else:depot.grab(i)
	if key==KEY_F:pack_load(i)
	if key==KEY_T:
		if c.held>=0:c.motion.signal_pose("Toss")
		depot.release(i,true)
	if key==KEY_G:depot.drop(i)
	if key==KEY_X:c.turn+=PI/2
	if campaign and key in [KEY_1,KEY_2]:return
	if key in [KEY_1,KEY_2]:
		var index:=key-KEY_1
		var available:bool=depot.jobs[index]==0
		depot.accept(i,index)
		if i==local and available and depot.jobs[index]==1 and field.is_inside_post(c.position):note="Груз выдан на погрузочной площадке"
	if key>=1000 and key<1200:
		var id:=floori((key-1000)/12.0)
		var s:=(key-1000)%12
		if id<depot.boxes.size():
			if s==11 and depot.boxes[id].place==i:depot.discard(i,depot.boxes[id])
			else:depot.pack(i,id,s)
func connected()->bool:
	return multiplayer.multiplayer_peer.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED
@rpc("any_peer","reliable")
func request(key:int,target:int,holding:bool)->void:
	if multiplayer.is_server() and guest==multiplayer.get_remote_sender_id() and tick-last_action>=3:
		# Do not retarget a delayed grab or turn a repeated pickup into a release.
		if key==KEY_E:
			if holding:
				if target<0 or players[1].held!=target:return
			elif players[1].held>=0 or target<0 or depot.nearest(1)!=target:return
		last_action=tick
		action(1,key)
@rpc("any_peer","call_remote","unreliable_ordered",1)
func control(v:Vector2,r:float,f:int)->void:
	if multiplayer.is_server() and guest==multiplayer.get_remote_sender_id() and v.is_finite() and is_finite(r):
		last_input=tick
		players[1].move=v.limit_length()
		players[1].yaw=wrapf(r,-PI,PI)
		players[1].flags=f&31
# Send small datagrams. Drop incomplete snapshots instead of mixing ticks.
func network_state()->Array:
	# Keep transient contacts out of shift saves. Restoring a shift releases hands.
	var frame:=state()
	for i in 2:
		var c:=players[i]
		var anchor:Vector3=depot.boxes[c.held].anchor(i) if c.held>=0 else Vector3.ZERO
		frame[i].append_array([anchor,c.low_grip,c.grip_fraction,c.pitch_load,c.footing,c.stumble,c.flags,c.is_on_floor(),c.hold_facing])
	return frame

func apply_network_state(frame:Array)->void:
	depot.apply(frame[2],.34)
	bike.apply(frame[3],.34)
	for i in 2:
		var c:=players[i]
		var s:Array=frame[i]
		var old:=c.held
		c.apply(s,.34)
		if old>=0 and old!=c.held:depot.boxes[old].grips.erase(i)
		if s.size()<23:continue
		c.low_grip=s[15]
		c.grip_fraction=s[16]
		c.pitch_load=s[17]
		c.footing=s[18]
		c.stumble=s[19]
		if i!=local:c.flags=s[20]
		c.remote_floor=s[21]
		c.hold_facing=s[22]
		if c.held>=0:
			var box:=depot.boxes[c.held]
			box.grips[i]=s[14]
			box.grip_depth[i]=c.grip_fraction

func send_snapshot()->void:
	var data:=var_to_bytes(network_state())
	for offset in range(0,data.size(),SNAPSHOT_PART):
		var end:=mini(offset+SNAPSHOT_PART,data.size())
		snapshot.rpc_id(guest,tick,offset,end==data.size(),data.slice(offset,end))

@rpc("authority","call_remote","unreliable_ordered",2)
func snapshot(frame:int,offset:int,last:bool,data:PackedByteArray)->void:
	if frame>incoming_tick:
		incoming_tick=frame
		incoming.clear()
	if frame!=incoming_tick or offset!=incoming.size():return
	incoming.append_array(data)
	if last:
		frames=bytes_to_var(incoming)
		incoming.clear()
func second_pressed(key:int)->int:
	return int(page not in ["Блокнот","Пауза"] and Input.is_physical_key_pressed(key))
func pressed(key:int)->int:
	if campaign and campaign.dialog.is_open():return 0
	return int(page=="" and not photo_mode and Input.is_physical_key_pressed(key))
func open_day(resume:bool)->void:
	if active or page!="Долина":return
	var tree:=get_tree()
	tree.set_meta("day1_resume",resume)
	var err:=tree.change_scene_to_file("res://campaign/valley/day1/DayOne.tscn")
	if err!=OK:
		tree.remove_meta("day1_resume")
		hud.text="Не удалось открыть первый день. "+error_string(err)
		hud.show()

func open_valley()->void:
	if active or page not in ["Главная","Долина"]:return
	var err:=get_tree().change_scene_to_file("res://campaign/valley/Valley.tscn")
	if err!=OK:
		hud.text="Не удалось открыть Долину. "+error_string(err)
		hud.show()

func _physics_process(dt:float)->void:
	if not active:
		if page=="Главная":
			players[0].animate(dt)
			if Input.is_action_just_pressed("ui_left"):open_valley()
		return
	if page=="Пауза" and multiplayer.multiplayer_peer is OfflineMultiplayerPeer:return
	tick+=1
	if not delivery_test and smoke!="" and tick%60==0:print("net ",multiplayer.get_unique_id()," ",connected()," ",multiplayer.get_peers())
	var me:=players[local]
	me.move=Vector2(pressed(KEY_D)-pressed(KEY_A),pressed(KEY_S)-pressed(KEY_W)).limit_length()
	me.flags=pressed(KEY_SHIFT)+2*pressed(KEY_CTRL)+int(balance_assist)*Courier.ASSIST
	if page=="" and not photo_mode and me.seat<0:me.flags|=balance_buttons
	update_lift(local,dt)
	me.yaw=yaw
	if duo:
		update_lift(1,dt)
		players[1].flags=4*second_pressed(KEY_Q)+8*second_pressed(KEY_R)+int(balance_assist)*Courier.ASSIST
		players[1].move=Vector2(second_pressed(KEY_RIGHT)-second_pressed(KEY_LEFT),second_pressed(KEY_DOWN)-second_pressed(KEY_UP)).limit_length()
		players[1].yaw+=dt*2*(second_pressed(KEY_J)-second_pressed(KEY_L))
	if delivery_test:delivery_test.step(self)
	elif smoke!="":me.move=Vector2(0,-1) if tick<60 else Vector2.ZERO
	if smoke=="lab" and tick>125:me.move=Vector2(0,-1)
	if local==1:
		if connected() and tick%2==0:control.rpc_id(1,me.move,yaw,me.flags)
		if frames.size():
			apply_network_state(frames)
	else:
		if not duo and tick-last_input>24:
			players[1].move=Vector2.ZERO
			players[1].flags&=Courier.ASSIST
		for c in players:
			if c.visible:c.step(dt,field)
		# Follow the helper's current pose regardless of player order.
		for c in players:
			if not c.visible or c.carried_by<0:continue
			var helper:=players[c.carried_by]
			if helper.down>0 or not helper.visible:
				c.stand_at(c.position)
			else:
				c.transform=helper.transform.translated_local(Vector3(0,.74,-.85))
				c.stamina=minf(100,c.stamina+dt*6)
		depot.update(dt)
		bike.step(dt)
		if guest and tick%3==0:send_snapshot()
	for c in players:
		if c.visible:c.animate(dt)
	field.update_water_visuals(dt,players,depot.boxes,bike)
	for box in depot.boxes:
		if box.place in [0,1]:
			box.visual.global_transform=players[box.place].motion.pack_pose(Depot.OFF[box.slot],box.spec.size.z*.5)
	var inventory:=page in ["Экипировка","Ведомость"]
	var target_height:=1.35+clampf(me.moment.y/180.0,0.0,.38)
	pivot.position=pivot.position.lerp(me.position+Vector3.UP*target_height,clampf(dt*12.0,0,1))
	var target_yaw:=orbit if inventory else (photo_yaw if photo_mode else yaw)
	pivot.rotation.y=lerp_angle(pivot.rotation.y,target_yaw,clampf(dt*15.0,0,1))
	var side_offset:=-.52 if inventory else (0.0 if photo_mode else shoulder*.38)
	cam.h_offset=lerpf(cam.h_offset,side_offset,clampf(dt*9.0,0,1))
	var target_distance:=3.4 if inventory else (photo_distance if photo_mode else clampf(camera_distance+me.load_kg/65.0+me.moment.y/180.0,2.0,13.4))
	arm.spring_length=lerpf(arm.spring_length,target_distance,clampf(dt*8.0,0,1))
	if me.seat==0 and absf(me.move.y)>.01:yaw=lerp_angle(yaw,bike.rotation.y,dt*2)
	if campaign:campaign.advance(dt)
	card.get_parent().update_hud(dt)
	if photo_mode:hud.visible=false
	if smoke=="lab":
		lab()
		return
	if not delivery_test and smoke!="" and tick==(210 if smoke=="host" else 135):
		var ok:=me.position.z<4 and (smoke=="solo" or (players[1].position.z<4 if smoke=="host" else frames.size()>0))
		print("TEST ",smoke," ",ok," ",me.position," guest ",players[1].position)
		get_tree().quit(0 if ok else 1)
func lab()->void:
	var fridge:=depot.boxes[9]
	if tick==65:
		players[0].position=Vector3(0,.1,-3.45)
		players[1].position=Vector3(0,.1,-6.55)
		players[1].yaw=PI
		players[1].rotation.y=PI
		for i in 2:depot.grab(i)
		assert(fridge.grips.size()==2)
	if tick==120:
		print("fridge ",fridge.position," grips ",fridge.grips)
		assert(fridge.grips.size()==2 and fridge.position.y>1)
		depot.release(1)
		assert(fridge.grips.size()==1)
		depot.release(0)
		players[0].position=Vector3(-1.4,0,3)
		action(0,KEY_1)
		action(0,KEY_E)
		assert(players[0].held==10)
		action(0,KEY_F)
		assert(depot.boxes[10].place==0)
	if tick==125:
		assert(players[0].load_kg==8)
		players[0].position=field.DEST[0]
		depot.drop(0)
		depot.unload(depot.boxes[10])
		assert(depot.money==300 and depot.jobs[0]==1)
		depot.boxes[11].position=field.DEST[0]
		depot.unload(depot.boxes[11])
		assert(depot.money==600 and depot.jobs[0]==2)
		players[0].position=bike.position+Vector3.LEFT*1.5
		players[1].position=bike.position+Vector3.RIGHT*1.8
		action(0,KEY_V)
		action(1,KEY_V)
		assert(players[0].seat==0 and players[1].seat==1)
	if tick==245:
		print("bike ",bike.position," up ",bike.basis.y.y," fuel ",bike.fuel)
		assert(bike.position.z<1 and bike.basis.y.y>.65 and bike.fuel<9)
		save_path=OS.get_environment("TEMP").path_join("postal-lab-"+str(OS.get_process_id())+".dat")
		save_world()
		depot.money=0
		load_world()
		assert(depot.money==600 and depot.boxes[10].place==-2)
		DirAccess.remove_absolute(save_path)
		for name in ["Ведомость","Заказы","Экипировка","Квитанции","Управление","Пауза"]:menu(name)
		print("TEST lab true")
		get_tree().quit()
func _exit_tree()->void:
	if not ip.is_inside_tree():ip.free()
