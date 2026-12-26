extends RefCounted
# Small colored mesh builder for original timber structures and foliage.
var surface := SurfaceTool.new()

func _init() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func triangle(a:Vector3,b:Vector3,c:Vector3,color:Color) -> void:
	for p in [a,b,c]:
		surface.set_color(color)
		surface.add_vertex(p)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color) -> void:
	triangle(a,b,c,color)
	triangle(a,c,d,color)

func box(center:Vector3,size:Vector3,color:Color,rotation:=Basis.IDENTITY) -> void:
	var p:Array[Vector3]=[]
	for v in [Vector3(-1,-1,-1),Vector3(1,-1,-1),Vector3(1,1,-1),Vector3(-1,1,-1),Vector3(-1,-1,1),Vector3(1,-1,1),Vector3(1,1,1),Vector3(-1,1,1)]:
		p.append(center+rotation*(v*size*.5))
	surface.set_smooth_group(-1)
	for face in [[0,1,2,3],[5,4,7,6],[4,0,3,7],[1,5,6,2],[3,2,6,7],[4,5,1,0]]:
		quad(p[face[0]],p[face[1]],p[face[2]],p[face[3]],color)
	surface.set_smooth_group(0)

func rounded_box(center:Vector3,size:Vector3,radius:float,color:Color)->void:
	var half:=size*.5
	var core:=half-Vector3.ONE*radius
	for direction in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.FORWARD,Vector3.BACK]:
		var normal:Vector3=direction
		var u:=Vector3.UP if absf(normal.y)<.8 else Vector3.RIGHT
		var v:=u.cross(normal)
		var hu:=half.dot(u.abs())
		var hv:=half.dot(v.abs())
		var depth:=half.dot(normal.abs())
		var u_values:=[-hu,-hu+radius*.4,-hu+radius,0.0,hu-radius,hu-radius*.4,hu]
		var v_values:=[-hv,-hv+radius*.4,-hv+radius,0.0,hv-radius,hv-radius*.4,hv]
		for i in 6:
			for j in 6:
				var corners:Array[Vector3]=[]
				for pair in [Vector2(u_values[i],v_values[j]),Vector2(u_values[i+1],v_values[j]),Vector2(u_values[i+1],v_values[j+1]),Vector2(u_values[i],v_values[j+1])]:
					var p:Vector3=normal*depth+u*pair.x+v*pair.y
					var inside:=p.clamp(-core,core)
					corners.append(center+inside+(p-inside).normalized()*radius)
				quad(corners[0],corners[1],corners[2],corners[3],color)

func tapered(a:Vector3,b:Vector3,r0:float,r1:float,color:Color,segments:=9) -> void:
	var axis:Vector3=(b-a).normalized()
	var u:Vector3=axis.cross(Vector3.FORWARD if absf(axis.z)<.9 else Vector3.RIGHT).normalized()
	var v:Vector3=axis.cross(u)
	for i in segments:
		var angle:=TAU*i/segments
		var next:=TAU*(i+1)/segments
		var m:=u*cos(angle)+v*sin(angle)
		var n:=u*cos(next)+v*sin(next)
		quad(a+m*r0,b+m*r1,b+n*r1,a+n*r0,color.lightened(.045*sin(angle)))

func crown(center:Vector3,radius:Vector3,color:Color,rng:RandomNumberGenerator) -> void:
	var rings:Array[Array]=[]
	for level in 3:
		var ring:Array[Vector3]=[]
		var height:float=[-.54,.02,.57][level]
		var width:float=[.72,1.0,.62][level]
		for i in 9:
			var a:=TAU*i/9.0+level*.24
			var variation:=rng.randf_range(.79,1.18)
			ring.append(center+Vector3(cos(a)*radius.x*width*variation,(height+rng.randf_range(-.13,.14))*radius.y,sin(a)*radius.z*width*variation))
		rings.append(ring)
	var top:=center+Vector3(.1,.83,-.06)*radius
	var bottom:=center-Vector3.UP*radius.y*.78
	for i in 9:
		var n:=(i+1)%9
		triangle(top,rings[2][i],rings[2][n],color.lightened(rng.randf_range(-.04,.10)))
		triangle(bottom,rings[0][n],rings[0][i],color.darkened(rng.randf_range(.12,.25)))
		for level in 2:
			quad(rings[level][i],rings[level+1][i],rings[level+1][n],rings[level][n],color.lightened(rng.randf_range(-.16,.11)))

func finish() -> ArrayMesh:
	surface.generate_normals()
	return surface.commit()
