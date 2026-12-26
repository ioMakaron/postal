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
	for face in [[0,1,2,3],[5,4,7,6],[4,0,3,7],[1,5,6,2],[3,2,6,7],[4,5,1,0]]:
		quad(p[face[0]],p[face[1]],p[face[2]],p[face[3]],color)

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
