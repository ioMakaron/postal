extends SceneTree
# Run headlessly or supply --capture-dir=<absolute directory> before --.
var scene
var output:=""
var ok:=true

func _initialize()->void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--capture-dir="):output=arg.trim_prefix("--capture-dir=")
	run.call_deferred()

func expect(success:bool,title:String)->void:
	if success:return
	ok=false
	push_error(title)

func show_page(title:String,index:int)->void:
	scene.menu(title)
	for n in 4:await process_frame
	var screen=scene.card.get_parent()
	var bounds:=Rect2(Vector2.ZERO,root.get_visible_rect().size)
	for bar:Control in [screen.card,screen.footer]:
		if bar.is_visible_in_tree():
			expect(bounds.grow(1).encloses(bar.get_global_rect()),title+" outside "+str(bounds)+" "+str(bar.get_global_rect()))
	print("PAGE ",index," ",title," ",bounds.size)
	if output!="":
		await RenderingServer.frame_post_draw
		var file:=output.path_join("%02d.png"%index)
		expect(root.get_texture().get_image().save_png(file)==OK,file)

func run()->void:
	scene=load("res://TestGround.tscn").instantiate()
	var scratch:=OS.get_environment("TEMP").path_join("postal-test-notes-%d.txt"%OS.get_process_id())
	scene.set_meta("notes_path",scratch)
	var settings_path:="user://postal-settings-test-%d.cfg"%OS.get_process_id()
	scene.settings_path=settings_path
	root.add_child(scene)
	scene.card.get_parent().notes_path=scratch
	await show_page("Главная",1)
	await show_page("Личное дело",2)
	scene.select_species(true)
	expect(scene.players[0].skin.get_child(0).name=="Cat","cat selection")
	scene.select_species(false)
	expect(scene.players[0].skin.get_child(0).name=="Fox","fox selection")
	scene.play("duo")
	var c:Courier=scene.players[0]
	var d:Depot=scene.depot
	c.position=Vector3(-1.45,0,3)
	await show_page("Заказы",3)
	scene.action(0,KEY_1)
	scene.action(1,KEY_1)
	expect(d.jobs[0]==1 and d.boxes[10].order==0,"order")
	scene.action(0,KEY_E)
	scene.action(0,KEY_F)
	await physics_frame
	await show_page("Экипировка",4)
	await show_page("Ведомость",5)
	await show_page("Карта",6)
	await show_page("",7)
	c.position=scene.bike.position+Vector3.RIGHT*1.7
	scene.players[1].seat=2
	scene.action(0,910)
	expect(d.boxes[10].place==0,"occupied cargo seat")
	scene.players[1].seat=-1
	scene.action(1,910)
	expect(d.boxes[10].place==0,"ownership")
	scene.action(0,910)
	expect(d.boxes[10].place==2,"load box")
	scene.action(0,KEY_V)
	await show_page("",8)
	scene.action(0,KEY_V)
	await show_page("Связь",9)
	await show_page("Блокнот",10)
	d.money=120
	for i in 2:scene.action(i,811)
	await show_page("Снабжение",11)
	for i in 2:scene.action(i,820)
	expect(d.money==0 and scene.players[0].supplies==15 and scene.players[1].supplies==14,"shared budget")
	scene.action(0,KEY_C)
	d.boxes[10].position=scene.field.DEST[0]+Vector3.UP
	d.unload(d.boxes[10])
	var paid:int=d.money
	await show_page("Квитанции",12)
	await show_page("Квитанции",13)
	expect(paid>0 and d.money==paid and d.receipts.size()==1,"read-only receipt")
	await show_page("Пауза",14)
	await show_page("Управление",15)
	var settings=scene.card.get_parent()
	settings.graphics_change()
	expect(scene.graphics_quality==2 and root.msaa_3d==Viewport.MSAA_4X,"graphics preset")
	settings.scale_change()
	expect(is_equal_approx(root.scaling_3d_scale,.65),"render scale")
	settings.fov_change()
	expect(is_equal_approx(scene.cam.fov,76.0),"camera FOV")
	scene.graphics_quality=0
	scene.render_scale=1.0
	scene.gameplay_fov=68.0
	scene.load_settings()
	expect(scene.graphics_quality==2 and is_equal_approx(scene.render_scale,.65) and is_equal_approx(scene.gameplay_fov,76.0),"settings persistence")
	DirAccess.remove_absolute(settings_path)
	scene.menu("")
	scene.set_photo_mode(true)
	expect(scene.photo_mode and not settings.gauges.visible,"photo mode")
	scene.set_photo_mode(false)
	expect(not scene.photo_mode and settings.gauges.visible,"photo mode exit")
	c.position=Vector3(-14.35,.42,-4.8)
	scene.action(0,KEY_2)
	expect(d.jobs[1]==1 and d.boxes[12].place==-1,"indoor order counter")
	if FileAccess.file_exists(scratch):DirAccess.remove_absolute(scratch)
	print("TEST interface ",ok)
	quit(0 if ok else 1)
