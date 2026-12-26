extends RefCounted
const VERSION:=1
static func checkpoint(data:Array,path:String,validator:=Callable())->bool:
	var raw:=var_to_bytes([VERSION,data])
	var f:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f:return false
	f.store_buffer(raw)
	f.store_buffer(hash_data(raw))
	f.flush()
	var ok:=f.get_error()==OK
	f.close()
	if not ok or read(path+".tmp",validator).is_empty():return false
	if FileAccess.file_exists(path):
		if read(path,validator).is_empty():
			# Keep the last valid backup when recovering a damaged current save.
			if DirAccess.remove_absolute(path)!=OK:return false
		elif DirAccess.rename_absolute(path,path+".bak")!=OK:return false
	if DirAccess.rename_absolute(path+".tmp",path)!=OK:
		if FileAccess.file_exists(path+".bak"):DirAccess.rename_absolute(path+".bak",path)
		return false
	return true
static func hash_data(raw:PackedByteArray)->PackedByteArray:
	var h:=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(raw)
	return h.finish()
static func read(path:String,validator:=Callable())->Array:
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<40 or f.get_length()>200000:return []
	var raw:=f.get_buffer(f.get_length()-32)
	if hash_data(raw)!=f.get_buffer(32):return []
	var record:Variant=bytes_to_var(raw)
	if not record is Array or record.size()!=2 or record[0]!=VERSION:return []
	if not record[1] is Array:return []
	var a:Array=record[1]
	if validator.is_valid():return a if validator.call(a) else []
	if a.size()!=4 or a[0].size()!=14 or a[1].size()!=14 or a[2].size()!=17 or a[3].size()!=6:return []
	for i in 2:
		if not a[i][0] is Transform3D or not a[i][0].is_finite():return []
	for k in range(3,17):
		var item:Array=a[2][k]
		if item.size()!=8 or not item[0].is_finite() or item[1] not in [-2,-1,0,1,2]:return []
		if item[1]>=0 and (item[2]<0 or item[2]>=(3 if item[1]==2 else 11)):return []
	return a