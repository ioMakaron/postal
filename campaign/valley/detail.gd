extends Node3D
## Reuse the Blender kit, keep small ground cover local to the observer.
const KIT=["home3","home4","home5","grasses","daisies","fern","autumn_tree","windfall","hayroll","wire","pole","rail","sunflowers","logs","signpost"]
const PATCH=48
const TUFT_GRID=36
var valley
var record_trees:Callable
var pieces={}
var patches={}
var last=Vector2i(-200,-200)

func setup(world):
	valley=world
	var meadow=ShaderMaterial.new()
	meadow.shader=preload("res://campaign/valley/meadow.gdshader")
	meadow.set_shader_parameter("tufts",preload("res://campaign/valley/pixels/tufts.png"))
	for id in KIT:
		var model=load("res://campaign/valley/"+id+".glb").instantiate()
		var mesh=model.find_children("*","MeshInstance3D",true,false)[0].mesh
		var m=StandardMaterial3D.new()
		m.vertex_color_use_as_albedo=true
		m.roughness=.95
		if id in ["grasses","daisies","fern","sunflowers"]:m.cull_mode=BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(0,meadow if id in ["grasses","fern","daisies"] else m)
		pieces[id]=mesh
		model.free()
		if id.begins_with("home"):valley.resources[id]=mesh

func add_item(groups:Dictionary,id:String,point:Vector3,yaw=0.,size=1.):
	if not groups.has(id):groups[id]=[]
	groups[id].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),point))

func display(groups:Dictionary,parent:Node3D,limit:float,local_space=false):
	for id in groups:
		var transforms=groups[id]
		if transforms.is_empty():continue
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=pieces[id]
		mm.instance_count=transforms.size()
		for i in transforms.size():
			var t=transforms[i]
			if not local_space:t.origin-=parent.position
			mm.set_instance_transform(i,t)
		if record_trees.is_valid() and valley.trees.meshes.has(id):
			record_trees.call(parent.position,id,transforms,local_space)
		var group=MultiMeshInstance3D.new()
		group.name=id
		if valley.trees.meshes.has(id):group.extra_cull_margin=.75
		group.multimesh=mm
		group.visibility_range_end=limit if id not in ["logs","sunflowers"] else 220.
		if valley.trees.meshes.has(id):group.visibility_range_end=325.
		if id in ["daisies","grasses","fern","wire"]:
			group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(group)

var pending:Array[Vector2i]=[]
func update(at:Vector3,teleport=false):
	var cell=Vector2i(floori(at.x/PATCH),floori(at.z/PATCH))
	if last==cell:
		if not pending.is_empty():scatter(pending.pop_back())
		return
	pending.clear()
	last=cell
	for key in patches.keys():
		if absi(key.x-cell.x)>2 or absi(key.y-cell.y)>2:
			patches[key].queue_free()
			patches.erase(key)
	for x in range(maxi(0,cell.x-2),mini(250,cell.x+3)):
		for z in range(maxi(0,cell.y-2),mini(167,cell.y+3)):
			var key=Vector2i(x,z)
			if not patches.has(key):
				if teleport:scatter(key)
				else:pending.append(key)
	if not pending.is_empty():scatter(pending.pop_back())

func scatter(key:Vector2i):
	var patch=Node3D.new()
	patch.position=Vector3(key.x*PATCH,0,key.y*PATCH)
	add_child(patch)
	patches[key]=patch
	var groups={}
	var rng=RandomNumberGenerator.new()
	rng.seed=401001+key.x*1049+key.y
	var yards=[]
	for i in 9:
		var p=valley.places[i]-patch.position
		if absf(p.x)>185 or absf(p.z)>185:continue
		for lot in valley.network.lots[i]:
			if absf(lot[0]-patch.position.x-24)<36 and absf(lot[1]-patch.position.z-24)<36:
				yards.append(Vector2(lot[0],lot[1]))
	for c in valley.landmarks.centers:
		if c.distance_to(patch.position)<85:yards.append(Vector2(c.x,c.z))
	# Jittered cells keep broad gaps intentional. Each patch reuses three batches.
	var step=float(PATCH)/TUFT_GRID
	for n in TUFT_GRID*TUFT_GRID:
		var x=(n%TUFT_GRID+rng.randf())*step
		var z=(floorf(float(n)/TUFT_GRID)+rng.randf())*step
		var p=patch.position+Vector3(x,0,z)
		if p.z>=8000:continue
		var c=valley.sample_at(p)
		if c.r>.22 or c.g>.3:continue
		if valley.fields.get_pixel(int(p.x/4),int(p.z/4)).r>.3:continue
		var skip=false
		for center in yards:
			if center.distance_squared_to(Vector2(p.x,p.z))<88:skip=true
		for j in [0,9]:
			var delta=p-valley.places[j]
			if absf(delta.x)<(11 if j==0 else 18) and delta.z<0 and delta.z> -31:skip=true
		if skip:continue
		var wave=sin(p.x*.41+sin(p.z*.53))*cos(p.z*.34)+.5*sin(p.z*.94+p.x*.72)
		if wave<-.46 and rng.randf()<.55:continue
		p.y=valley.elevation(p)
		if p.y<.03:continue
		var id="grasses"
		if c.b>.48 and rng.randf()<.24:id="fern"
		elif wave>.24 and rng.randf()<.22:id="daisies"
		add_item(groups,id,p,rng.randf()*TAU,rng.randf_range(.74,1.18)+wave*.15)
	display(groups,patch,129)

func woodland(tile:Node3D,key:Vector2i,yards:Array):
	var groups={}
	var rng=RandomNumberGenerator.new()
	rng.seed=8192+key.x*100+key.y
	for n in 105:
		var p=tile.position+Vector3(rng.randf()*128,0,rng.randf()*128)
		if p.x>=12000 or p.z>=8000:continue
		var c=valley.sample_at(p)
		if c.r>0 or c.g>0:continue
		var field=valley.fields.get_pixel(int(p.x/4),int(p.z/4))
		var id="autumn_tree"
		if field.r>.75:
			id="hayroll"
		elif c.b>.43:
			if n%5==0:id="windfall"
			elif n>18:continue
		elif n>10 or sin(p.x*.04+p.z*.03)<.35:continue
		var skip=false
		for center in yards:
			if p.distance_squared_to(center)<148:skip=true
		for j in [0,9]:
			var d=p-valley.places[j]
			if absf(d.x)<25 and absf(d.z)<34:skip=true
		if skip:continue
		p.y=valley.elevation(p)
		if p.y<.6:continue
		if id=="autumn_tree":
			id=valley.trees.broadleaf(key,p,n)
			p.y-=.11
		add_item(groups,id,p,field.g*PI if id=="hayroll" else rng.randf()*TAU,rng.randf_range(.81,1.23))
	display(groups,tile,525)

func grounded(p:Vector3)->Vector3:
	p.y=valley.elevation(p)
	return p

func village(site:Node3D,i:int):
	display(layout(site,i),site,760)

func layout(site:Node3D,i:int)->Dictionary:
	var g={}
	var center=site.position
	if i<9:
		var n=0
		for lot in valley.network.lots[i]:
			var p=valley.xyz(lot)
			var yaw=lot[2]
			var basis=Basis(Vector3.UP,yaw)
			var side=-1 if n%2==0 else 1
			if (n+i)%3!=0:
				add_item(g,"sunflowers",grounded(p+basis*Vector3(4.7*side,0,7.47)),yaw,.95)
			if (n+i)%3==0:
				add_item(g,"logs",grounded(p+basis*Vector3(-5.3,0,7.41)),yaw)
			if n%2==0:
				var fruit=valley.trees.YARD[(int(n/2)+i)%valley.trees.YARD.size()]
				add_item(g,fruit,grounded(p+basis*Vector3(5.5*side,0,-5.24)),n*1.14,.79)
			for k in 6:
				var pos=grounded(p+basis*Vector3(side*(2.84+k*.78),0,7.84+sin(k*3.1+n)*.52))
				add_item(g,"daisies" if k%3==0 else "grasses",pos,yaw+k,1.17)
			n+=1
	if i==0:
		add_item(g,"logs",grounded(center+Vector3(-10,0,-12)),.26)
		for side in [-1,1]:
			for n in 3:
				add_item(g,"sunflowers",grounded(center+Vector3(11*side,0,-10-n*2)),1.57)
			for n in 3:
				add_item(g,"rail",grounded(center+Vector3(12*side,0,-13-n*4)),PI/2)
			add_item(g,"autumn_tree",grounded(center+Vector3(side*14,0,-15)),side,1.35)
	if i==9:
		for n in 5:
			add_item(g,"hayroll",grounded(center+Vector3(10+n%3*2.,0,-7-floori(n/3.)*2)),.24)
		add_item(g,"logs",grounded(center+Vector3(-12,0,-12)),.03)
	if i<9:power_line(g,i)
	return g

func power_line(g:Dictionary,i:int):
	var best=[]
	var center=valley.places[i]
	for path in valley.network.roads:
		var points=[]
		for point in path:
			if absf(point[0]-center.x)>158 or absf(point[1]-center.z)>158:continue
			points.append(Vector3(point[0],0,point[1]))
		if points.size()<4:continue
		if best.is_empty() or points.front().distance_to(points.back())>best.front().distance_to(best.back()):best=points
	if best.is_empty():return
	var previous:Vector3
	var prior_axis:Vector3
	var prior_cross:Vector3
	var placed=0
	var sign=false
	for k in range(1,best.size()-1):
		var tangent=(best[k+1]-best[k-1]).normalized()
		var lateral=tangent.cross(Vector3.UP)
		if lateral.length_squared()<.9:continue
		var point=grounded(best[k]+lateral*6.8)
		if placed>0 and point.distance_to(previous)<23:continue
		if valley.landmarks.blocked(point,9) or valley.sample_at(point).r>.05 or point.y<1:continue
		if i==0 and absf(point.x-center.x)<15 and point.z-center.z<0 and point.z-center.z> -29:continue
		var blocked=false
		for lot in valley.network.lots[i]:
			var d=(point-valley.xyz(lot)).rotated(Vector3.UP,-lot[2])
			if absf(d.x)<8.7 and absf(d.z)<8.3:blocked=true
		if blocked:continue
		var yaw=atan2(-lateral.z,lateral.x)
		if not sign and point.distance_to(center)<65:
			var opposite=grounded(best[k]-lateral*6.8)
			if not valley.landmarks.blocked(opposite,8) and valley.sample_at(opposite).r<.06:
				add_item(g,"signpost",opposite,yaw+PI/2)
				sign=true
		add_item(g,"pole",point,yaw)
		var crossbar=Basis(Vector3.UP,yaw).z
		if placed>0 and previous.distance_to(point)<49:
			if not g.has("wire"):g.wire=[]
			for side in [-1,1]:
				var a=previous+prior_axis*.83*side+prior_cross*.13+Vector3.UP*7.35
				var b=point+lateral*.83*side+crossbar*.13+Vector3.UP*7.35
				var axis=(b-a)/25.
				g.wire.append(Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP).normalized()),a))
		previous=point
		prior_axis=lateral
		prior_cross=crossbar
		placed+=1
