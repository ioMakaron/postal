extends SceneTree
# Tileable cumulus density. Z slices represent altitude, XY span the valley.
const N=256
const H=48
var density=PackedByteArray()
func puff(center:Vector3,r:float,stretch:Vector3):
	var size=stretch*r
	for z in range(maxi(1,floori(center.z-size.z)),mini(H-1,ceili(center.z+size.z)+1)):
		for y in range(floori(center.y-size.y),ceili(center.y+size.y)+1):
			var row=(z*N+posmod(y,N))*N
			var d=1.-pow((z-center.z)/size.z,2)-pow((y-center.y)/size.y,2)
			if d<=0:continue
			for x in range(floori(center.x-size.x),ceili(center.x+size.x)+1):
				var i=row+posmod(x,N)
				var a=(x-center.x)/size.x
				density[i]=maxi(density[i],int(minf(255.,(d-a*a)*430.)))
func _initialize():
	seed(7324)
	density.resize(N*N*H)
	for bank in 19:
		var c=Vector3(randf()*N,randf()*N,randf_range(5,9))
		var r=randf_range(10,24)
		puff(c,r,Vector3(1.7,.86,.27))
		for k in 15:
			var p=c+Vector3(randfn(0,.84),randfn(0,.44),0)*r
			var s=r*randf_range(.27,.78)*exp(-.19*p.distance_squared_to(c)/(r*r))
			p.z+=s*.66
			puff(p,s,Vector3(1.14,1,1.08))
			for j in 6:
				var q=Vector3(randfn(0,1),randfn(0,1),randf_range(-.4,1)).normalized()
				puff(p+q*s*.94,s*randf_range(.23,.49),Vector3.ONE)
	var slices:Array[Image]=[]
	for i in H:
		slices.append(Image.create_from_data(N,N,false,Image.FORMAT_R8,density.slice(i*N*N,(i+1)*N*N)))
	if DisplayServer.get_name()=="headless":
		push_error("Bake needs a rendering device")
		quit(1)
		return
	var volume=ImageTexture3D.new()
	var result=volume.create(Image.FORMAT_R8,N,N,H,false,slices)
	if result==OK:result=ResourceSaver.save(volume,"res://campaign/valley/cumulus.res",ResourceSaver.FLAG_COMPRESS)
	print("Volume bake ",error_string(result))
	quit(result)
