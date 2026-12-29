extends Node3D
## Short, world-anchored gusts. One transparent batch, no frame-by-frame mesh rebuild.
## Palette and open slopes: docs/art/references/rural_valley/v001/02_slope.png.
const TRAVEL := 1.36*22. # Path head travel over its lifetime, in metres.
const COUNT := 3
const STEPS := 54
var world
var rng:=RandomNumberGenerator.new()
var batch:=MultiMesh.new()
var trails:=MultiMeshInstance3D.new()
var age:=[.42,-.22,-.79]
var seed:=[.85,.21,.56]
var last_eye:=Vector3.INF

func setup(v):
	world=v
	rng.seed=45191
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	var vertices:=PackedVector3Array()
	var indices:=PackedInt32Array()
	# Two strokes share each path. The smaller accent occupies its middle third.
	for stroke in 2:
		var steps:=STEPS if stroke==0 else STEPS/3
		var first:=vertices.size()
		for i in steps+1:
			var u:=float(i)/steps
			vertices.append(Vector3(u,-1,stroke))
			vertices.append(Vector3(u,1,stroke))
			if i==steps:continue
			var a:=first+2*i
			indices.append_array(PackedInt32Array([a,a+1,a+2,a+1,a+3,a+2]))
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://campaign/valley/wind_trails.gdshader")
	batch.mesh=mesh
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.instance_count=COUNT
	trails.multimesh=batch
	trails.material_override=mat
	trails.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trails.extra_cull_margin=23.
	trails.visible=false
	add_child(trails)

func _place(i:int,cam:Camera3D):
	var forward:Vector3=-cam.global_basis.z
	forward.y=0.
	forward=forward.normalized()
	var p:Vector3=cam.global_position+forward*rng.randf_range(16.,32.)+cam.global_basis.x*rng.randf_range(-7.,7.)
	var flow:Vector2=world.effects.field.velocity
	var wind:=Vector3(flow.x,0.,flow.y).normalized().rotated(Vector3.UP,rng.randf_range(-.1,.1))
	# Turn nearly end-on eddies slightly across the view so they read as arcs.
	if absf(wind.dot(forward))>.9:
		wind=wind.rotated(Vector3.UP,.51*signf(wind.cross(forward).y*-wind.dot(forward)))
	# Follow the grade and clear the crest before a gust is born. Leave its
	# transform alone during flight so it never drifts along with the camera.
	var slope:float=(maxf(0.,world.elevation(p+wind*13.))-maxf(0.,world.elevation(p-wind*13.)))/26.
	var base:=0.
	for offset in [-13.,-6.,0.,6.,13.]:
		base=maxf(base,maxf(0.,world.elevation(p+wind*offset))-slope*offset)
	p.y=base+rng.randf_range(1.25,3.8)
	var axis:=(wind+Vector3.UP*slope).normalized()
	var side:=axis.cross(Vector3.UP).normalized()
	batch.set_instance_transform(i,Transform3D(Basis(axis,side.cross(axis),side),p))

func _process(dt):
	if not is_instance_valid(world):return
	var cam:Camera3D=world.camera
	if world.chart.visible or world.distance>75.:
		trails.visible=false
		last_eye=Vector3.INF
		return
	var jump:=last_eye.distance_squared_to(cam.global_position)>2025.
	last_eye=cam.global_position
	var m:Vector3=world.effects.blend
	var strength:float=(1.-.53*m.y-.62*m.z)*(1.-smoothstep(42.,75.,world.distance))
	var speed:float=world.effects.field.velocity.length()
	var active:=false
	for i in COUNT:
		if jump:
			age[i]=.42-i*.64
			if i==0:seed[i]=.85
			_place(i,cam)
		var prev:float=age[i]
		age[i]+=dt*speed*(1.22+.26*seed[i])/TRAVEL
		if age[i]>=1.:
			age[i]=-rng.randf_range(.85,2.4)
			seed[i]=rng.randf()
		if prev<0. and age[i]>=0.:_place(i,cam)
		if age[i]>=0.:active=true
		batch.set_instance_custom_data(i,Color(maxf(0.,age[i]),seed[i],strength,0.))
	trails.visible=active
