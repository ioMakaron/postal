extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var v=load("res://campaign/valley/Valley.tscn").instantiate()
	root.add_child(v)
	await process_frame
	var failed=false
	var seen_birches={}
	for id in v.birches.MODELS:
		var model=v.birches.meshes[id]
		if model.get_surface_count()!=1 or model.surface_get_material(0)!=v.birches.material:failed=true
	var houses=0
	var variants=[0,0,0,0,0,0]
	var decor={}
	var conflicts=0
	await physics_frame
	var space=v.get_world_3d().direct_space_state
	var mismatch=0.
	var peak=0.
	var wrong=0
	for k in range(1500):
		var q=Vector3((k*137.55)+23,0,(k*275.329)+14)
		q.x=fmod(q.x,11990.)
		q.z=fmod(q.z,7990.)
		var cast=PhysicsRayQueryParameters3D.create(q+Vector3.UP*225,q-Vector3.UP*6,1)
		var hit=space.intersect_ray(cast)
		if hit.is_empty():
			wrong+=1
			continue
		mismatch=maxf(mismatch,absf(hit.position.y-v.elevation(q)))
	print("physics difference ",mismatch," missed ",wrong)
	var flat=false
	for i in 9:
		var low=500.
		var high=-500.
		for lot in v.network.lots[i]:
			low=minf(low,v.xyz(lot).y)
			high=maxf(high,v.xyz(lot).y)
		print("town ",i+1," span ",high-low)
		if high-low<2:flat=true
	var wet=[]
	var gaps=[]
	var length=0.
	for path in v.network.roads:
		for i in range(1,path.size()):
			var a=v.xyz(path[i-1])
			var b=v.xyz(path[i])
			length+=a.distance_to(b)
			var grade=absf(a.y-b.y)/maxf(.001,Vector2(a.x-b.x,a.z-b.z).length())
			if grade>peak and grade>.16:print("hill ",a," ",b," ",grade)
			peak=maxf(peak,grade)
			for k in range(20):
				var p=a.lerp(b,k*.05)
				if not v.dry(p):wet.append(p)
				if v.sample_at(p).r<.2:gaps.append(p)
	print("max grade ",peak)
	print("metres ",length," wet ",wet.size()," ",wet.slice(0,4)," gaps ",gaps.size()," ",gaps.slice(0,4))
	failed=flat or not wet.is_empty() or not gaps.is_empty() or mismatch>.01 or wrong>0 or peak>.16
	var low_count=0
	var high_count=0
	for tile in v.find_children("*","MeshInstance3D",true,false):
		if tile.name.begins_with("Hill_") and tile.visibility_range_end==1050:high_count+=1
		if tile.name.begins_with("Ridge_") and tile.visibility_range_begin==1050:low_count+=1
	print("terrain LOD pairs ",high_count," / ",low_count)
	if high_count!=384 or low_count!=384:failed=true
	for i in 9:
		var b=v.landmarks.bodies[i]
		var mesh=b.find_children("*","MeshInstance3D",true,false)[0]
		var aabb=mesh.get_aabb()
		var delta=0.
		var clearance=INF
		for k in 8:
			var corner=mesh.global_transform*aabb.get_endpoint(k)
			delta=maxf(delta,absf(v.elevation(corner)-b.position.y))
		for path in v.network.roads:
			for k in range(1,path.size()):
				var a=Vector2(path[k-1][0],path[k-1][1])
				var end=Vector2(path[k][0],path[k][1])
				var pos=Vector2(b.position.x,b.position.z)
				if a==end or pos.distance_to(a)>40:continue
				clearance=minf(clearance,pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,a,end)))
		print("mark ",b.name," y spread ",delta," road distance ",clearance)
		if delta>.2 or clearance<7. or mesh.visibility_range_end<2400:failed=true
	for i in 10:
		v.jump(v.places[i])
		for tile in v.tiles.values():
			var groups=0
			for child in tile.get_children():
				if not child is MultiMeshInstance3D:continue
				var id=v.birches.meshes.find_key(child.multimesh.mesh)
				if id==null:continue
				groups+=1
				seen_birches[id]=true
				var leafy=id in ["birch","birch_twin","birch_young"]
				if child.has_meta("birch_transforms")!=leafy:failed=true
				if child.has_meta("birch_transforms") and child.get_meta("birch_transforms").size()!=child.multimesh.instance_count:failed=true
			if groups>2+int(tile.has_node("birch_burnt")):failed=true
		var count=v.sites[i].find_children("*","MeshInstance3D",false,false).size()
		houses+=count
		for node in v.sites[i].get_children():
			if node is MeshInstance3D:
				for n in 6:
					if node.mesh==v.resources["home%d"%n]:variants[n]+=1
			if node is MultiMeshInstance3D:
				var mm=node.multimesh
				decor[node.name]=decor.get(node.name,0)+mm.instance_count
		var positions=v.detail.layout(v.sites[i],i)
		var segments=[]
		for path in v.network.roads:
			for n in range(1,path.size()):
				var a=Vector2(path[n-1][0],path[n-1][1])
				if a.distance_to(Vector2(v.places[i].x,v.places[i].z))>230:continue
				segments.append([a,Vector2(path[n][0],path[n][1])])
		for id in ["pole","signpost","logs","sunflowers","autumn_tree","rowan","apple","apple_bare","rail","hayroll"]:
			for t in positions.get(id,[]):
				var p=Vector2(t.origin.x,t.origin.z)
				var clearance=INF
				for pair in segments:
					if pair[0]==pair[1]:continue
					clearance=minf(clearance,p.distance_to(Geometry2D.get_closest_point_to_segment(p,pair[0],pair[1])))
				if clearance<4.2:
					print("Road conflict ",id," ",t.origin)
					conflicts+=1
		if i<9:
			if count!=v.network.lots[i].size():failed=true
			for lot in v.network.lots[i]:
				var yard=v.xyz(lot)
				for side in [-1,1]:
					for edge in [-1,1]:
						var corner=yard+Vector3(8*side,0,7*edge).rotated(Vector3.UP,lot[2])
						if absf(v.elevation(corner)-yard.y)>.07:
							print("Uneven lot ",i," ",yard," ",v.elevation(corner))
							failed=true
		print(i," sites ",v.sites[i].get_child_count()," tiles ",v.tiles.size())
		await process_frame
	print("variants ",variants," decor ",decor," conflicts ",conflicts)
	if variants.min()<1 or conflicts>0:failed=true
	v.jump(v.places[0])
	var e=InputEventKey.new()
	e.pressed=true
	e.physical_keycode=KEY_V
	v._unhandled_input(e)
	await physics_frame
	print("bike ",v.ride.get_position_world())
	print("houses ",houses)
	var gas=InputEventKey.new()
	gas.physical_keycode=KEY_W
	gas.pressed=true
	Input.parse_input_event(gas)
	for b in v.bridges:
		var p=b.position-b.basis.x*30
		v.ride.reset_at(p)
		v.ride.bike.rotation.y=-PI/2+b.rotation.y
		v.ride.bike.linear_velocity=b.basis.x*11
		v.last_safe=p
		for i in 300:
			await physics_frame
			var pos=b.to_local(v.ride.get_position_world())
			var vel=b.basis.inverse()*v.ride.bike.linear_velocity
			var turn=pos.z*.7+vel.z+v.ride.bike.angular_velocity.y*(-.45)
			for key in [KEY_A,KEY_D]:
				var steer=InputEventKey.new()
				steer.physical_keycode=key
				steer.pressed=turn>.18 if key==KEY_A else turn<-.18
				Input.parse_input_event(steer)
			if b.to_local(v.ride.get_position_world()).x>28:break
		var end=b.to_local(v.ride.get_position_world())
		print("bridge ",end)
		if end.x<28 or absf(end.z)>3:failed=true
	for direction in [1,-1]:
		var start=v.at_ground(Vector3(1960 if direction==1 else 2030,0,1157))
		v.ride.reset_at(start)
		v.ride.bike.rotation.y=-PI/2*direction
		v.ride.bike.linear_velocity=Vector3(8*direction,0,0)
		v.last_safe=start
		var clearance=10.
		for i in 560:
			await physics_frame
			var pos=v.ride.get_position_world()
			var vel=v.ride.bike.linear_velocity
			clearance=minf(clearance,pos.y-v.elevation(pos))
			var turn=((pos.z-1157)*.7+vel.z)*direction-v.ride.bike.angular_velocity.y*.45
			for key in [KEY_A,KEY_D]:
				var steer=InputEventKey.new()
				steer.physical_keycode=key
				steer.pressed=turn>.18 if key==KEY_A else turn<-.18
				Input.parse_input_event(steer)
			if (pos.x-start.x)*direction>58:break
		var travel=v.ride.get_position_world()-start
		print("lake road ",travel," clearance ",clearance)
		if travel.x*direction<58 or clearance<.2:failed=true
	print("Birch variants on route ",seen_birches.keys())
	for id in v.birches.MODELS:
		if id!="birch_burnt" and not seen_birches.has(id):failed=true
	quit(1 if failed else 0)
