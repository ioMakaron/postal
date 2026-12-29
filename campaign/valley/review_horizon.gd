extends SceneTree
# Fixed camera run for reviewing streaming, wind and four palettes in Compatibility.
const OUT="res://docs/art/valley_review/horizon_v001/"
const FRAMES="res://.godot/horizon_frames/"
var v
var n=0
func _initialize():call_deferred("run")
func shot(id=""):
	await RenderingServer.frame_post_draw
	var frame=root.get_texture().get_image()
	if id!="":frame.save_png(OUT+id+".png")
	if "--frames" in OS.get_cmdline_user_args():
		frame.save_jpg(FRAMES+"%04d.jpg"%n,.94)
	n+=1
func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FRAMES))
	v=load("res://campaign/valley/Valley.tscn").instantiate()
	root.add_child(v)
	v.hint.hide()
	v.trees.visit_scar(v)
	v.distance=304
	v.pitch=-.205
	v.update_tiles(true)
	v.update_view()
	for step in 9:await RenderingServer.frame_post_draw
	for i in 168:
		v.distance=lerpf(304.,39.,float(i)/167.)
		v.pitch=lerpf(-.205,-.119,float(i)/167.)
		v.update_view()
		await shot({0:"forest",64:"far",89:"blend",115:"near",167:"scar"}.get(i,""))
	v.jump(Vector3(5730,0,3560))
	v.heading=.09
	v.pitch=-.048
	v.distance=6
	v.update_view()
	for i in 72:
		v.heading=.09-.0018*i
		v.update_view()
		await shot({10:"wind",4:"loop",35:"grass"}.get(i,""))
	v.jump(v.bridges[1].position+Vector3(0,0,-12))
	v.heading=.04
	v.distance=14
	v.pitch=-.28
	v.update_view()
	for i in 84:
		if i==16:v.effects.select(1)
		v.heading+=.0012
		v.update_view()
		await shot({10:"river",81:"sunset"}.get(i,""))
	for j in [2,3]:
		v.effects.select(j,true)
		for k in 6:await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT+("rain" if j==3 else "twilight")+".png")
	print("Review frames ",n)
	quit()
