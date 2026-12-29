extends SceneTree
func _initialize():call_deferred("run")
func run():
	var v=load("res://campaign/valley/Valley.tscn").instantiate()
	root.add_child(v)
	v.jump(v.places[0])
	v.pitch=-.22
	v.distance=14
	v.heading=-.56
	for n in 3:
		var times=[]
		for i in 36:
			var start=Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			if i>5:times.append((Time.get_ticks_usec()-start)*.001)
		times.sort()
		print("p50 ",times[15]," p95 ",times[28]," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," prim ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
