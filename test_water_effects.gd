extends SceneTree

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var field:=RangeMap.new()
	root.add_child(field)
	for frame in 5:await physics_frame
	var effects=field.landscape.water_effects
	var ford:float=effects.sampled_depth(Vector2(0,-20))
	var river:float=effects.sampled_depth(Vector2(-12,-20))
	print("water depth ford=",ford," deep=",river)
	var ok:=ford>.48 and ford<.88 and river>2.5
	var actor:=Courier.new()
	root.add_child(actor)
	actor.build(false)
	actor.position=Vector3(10,.02,-20)
	actor.velocity=Vector3(0,0,-2.5)
	effects.advance(.016,[actor],[],null,field.flow)
	ok=ok and effects.active_count()==0
	actor.position=Vector3(0,-.6,-20)
	effects.advance(.25,[actor],[],null,field.flow)
	ok=ok and effects.active_count()==1
	effects.advance(.25,[actor],[],null,field.flow)
	ok=ok and effects.active_count()==2
	effects.advance(2.0,[],[],null,field.flow)
	ok=ok and effects.active_count()==0
	actor.free()
	print("TEST water effects ",ok)
	quit(0 if ok else 1)
