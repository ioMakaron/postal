extends RefCounted
# One cached rest-position lookup per GLB. The two mesh UV sets are occupied
# by the palette and the expression rig. Never project from skinned positions.

static func rest_map(mesh:Mesh)->Texture2D:
	var key=&"_pixel_rest_map"
	if not mesh.has_meta(key):
		var points:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var rows=ceili(points.size()/256.0)
		points.resize(rows*256)
		var data=Image.create_from_data(256,rows,false,Image.FORMAT_RGBF,points.to_byte_array())
		data.convert(Image.FORMAT_RGBAH)
		mesh.set_meta(key,ImageTexture.create_from_image(data))
	return mesh.get_meta(key)
