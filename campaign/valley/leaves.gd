extends Node3D
## Tiny, opaque birch leaves. One batch; motion stays on the GPU between cell updates.
const TREES := 12
const PER_TREE := 7
const SHADER := """
shader_type spatial;
render_mode cull_disabled;
global uniform vec4 valley_wind;
varying vec3 tint;
void vertex() {
	float seed = INSTANCE_CUSTOM.x;
	float k = seed*6.283185;
	float t = TIME*(.14+.078*INSTANCE_CUSTOM.y);
	float age = fract(t+seed);
	float swing = k*3.+t*11.+dot(valley_wind.xy,vec2(.24,.07));
	float tumble = k+t*10.+sin(swing)*.91;
	float bank = sin(swing)*1.24;
	mat2 roll = mat2(vec2(cos(bank),sin(bank)),vec2(-sin(bank),cos(bank)));
	mat2 spin = mat2(vec2(cos(tumble),sin(tumble)),vec2(-sin(tumble),cos(tumble)));
	VERTEX.xy = roll*VERTEX.xy;
	VERTEX.xz = spin*VERTEX.xz;
	NORMAL.xy = roll*NORMAL.xy;
	NORMAL.xz = spin*NORMAL.xz;
	float d = distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
	float fade = smoothstep(0.,.07,age)*(1.-smoothstep(.88,1.,age))*(1.-smoothstep(25.,44.,d));
	VERTEX *= (1.05+.43*INSTANCE_CUSTOM.w)*fade;
	VERTEX.y += (1.-age)*12.*INSTANCE_CUSTOM.z+.33+.12*sin(swing);
	// Return to the sampled landing point as the leaf settles on the slope.
	vec2 drift = vec2(1.9,.47)+.14*valley_wind.zw*(1.-age);
	VERTEX.xz += drift*age+vec2(.55*sin(swing),.38*cos(k+t*16.))*(1.-smoothstep(.78,1.,age));
	tint = COLOR.rgb*mix(vec3(1.,.51,.3),vec3(1.,1.,.94),INSTANCE_CUSTOM.w);
}
void fragment() {
	ALBEDO=tint;
	ROUGHNESS=.88;
	EMISSION=tint*.065;
}
"""
var valley
var batch:=MultiMesh.new()
var group:=MultiMeshInstance3D.new()
var last:=Vector3.INF
var elapsed:=0.

func setup(world):
	valley=world
	var model=preload("res://campaign/valley/leaf.glb").instantiate()
	batch.mesh=model.find_children("*","MeshInstance3D",true,false)[0].mesh
	model.free()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.instance_count=TREES*PER_TREE
	batch.visible_instance_count=0
	var mat=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code=SHADER
	group.multimesh=batch
	group.material_override=mat
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.extra_cull_margin=12.
	add_child(group)

func _process(dt):
	if valley==null:return
	var eye:Vector3=valley.camera.global_position
	if valley.chart.visible or eye.distance_squared_to(valley.focus)>3600.:
		group.visible=false
		return
	group.visible=true
	elapsed+=dt
	var center:Vector3=eye.lerp(valley.focus,.45)
	if center.distance_squared_to(last)<160. and (elapsed<.38 or center.distance_squared_to(last)<2.):return
	last=center
	elapsed=0.
	var nearby:Array[Transform3D]=[]
	for cell in valley.tiles.values():
		var delta:Vector3=center-cell.position
		if absf(delta.x-64)>107 or absf(delta.z-64)>107:continue
		for child in cell.get_children():
			if not child is MultiMeshInstance3D or not child.has_meta("birch_transforms"):continue
			var cached=child.get_meta("birch_transforms",[])
			for i in child.multimesh.instance_count:
				var tree:Transform3D=cached[i] if i<cached.size() else child.multimesh.get_instance_transform(i)
				tree.origin+=cell.position
				tree.basis=tree.basis.scaled(Vector3.ONE*child.get_meta("crown_scale",1.))
				if tree.origin.distance_squared_to(center)<42.*42.:nearby.append(tree)
	nearby.sort_custom(func(a,b):return a.origin.distance_squared_to(center)<b.origin.distance_squared_to(center))
	var rng=RandomNumberGenerator.new()
	var index:=0
	group.position=center
	for tree in nearby.slice(0,TREES):
		rng.seed=hash(tree.origin)
		for j in PER_TREE:
			var a=rng.randf()*TAU
			var p=tree.origin+Vector3(sin(a),0,cos(a))*rng.randf_range(.8,2.1)
			p.y=valley.elevation(p+Vector3(1.9,0,.47))
			batch.set_instance_transform(index,Transform3D(Basis.IDENTITY,p-center))
			batch.set_instance_custom_data(index,Color(rng.randf(),rng.randf(),tree.basis.y.length()*rng.randf_range(4.5,8.4)/12.,rng.randf()))
			index+=1
	batch.visible_instance_count=index
