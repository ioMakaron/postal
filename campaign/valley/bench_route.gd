extends SceneTree
func _initialize():call_deferred("run")
func run():
	var v=load("res://campaign/valley/Valley.tscn").instantiate()
	root.add_child(v)
	for repeat in 3:await measure(v)
	quit()

func measure(v):
	v.jump(v.places[0])
	v.pitch=-.22
	v.distance=10
	v.heading=-1.52
	var times=[]
	var draws=0
	for k in 130:
		var t=Time.get_ticks_usec()
		var p=v.places[0]+Vector3(-110+k*1.1,0,-.4*(110-k*1.1))
		v.focus=v.at_ground(p)+Vector3.UP*1.6
		v.update_tiles()
		v.update_view()
		await RenderingServer.frame_post_draw
		if k>=10:
			times.append((Time.get_ticks_usec()-t)*.001)
			draws+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	times.sort()
	print("route p50 ",times[60]," p95 ",times[113]," worst ",times[-1]," draws ",draws/120)
