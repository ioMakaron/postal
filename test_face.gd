extends SceneTree
# Run with --headless --script res://test_face.gd after importing courier GLBs.
var ok:=true
const TARGET:={"EyeL":.38,"EyeR":1.16,"LidL":1.0,"LidR":0.0,"PupilLX":.75,"PupilLY":-.2,"PupilRX":-.6,"PupilRY":.42,"MouthOpen":.8,"MouthSmile":-.45}

func _initialize()->void:
	run.call_deferred()

func expect(value:bool,reason:String)->void:
	if value:return
	ok=false
	push_error(reason)

func sample(cat:bool,fps:int)->Dictionary:
	var c:=Courier.new()
	root.add_child(c)
	c.build(cat)
	var face=c.motion.expression
	var meshes:=c.skin.find_children("*","MeshInstance3D",true,false)
	expect(meshes.size()==1 and meshes[0].mesh.get_surface_count()==1,"one surface")
	var arrays:Array=meshes[0].mesh.surface_get_arrays(0)
	expect(arrays[Mesh.ARRAY_TEX_UV2]!=null and arrays[Mesh.ARRAY_TEX_UV2].size()==arrays[Mesh.ARRAY_VERTEX].size(),"rest-space material UV")
	expect(c.rig.get_bone_count()==19 and c.motion.clips.size()==23,"skeleton and clips")
	var dt:=1.0/fps
	for i in fps:face.update(dt,"Idle",i*dt,0,100,0)
	var before:Dictionary=face.controls.duplicate()
	for key in TARGET:face.set_control(key,TARGET[key])
	var middle:Dictionary
	var previous:Dictionary=before
	var max_step:=0.0
	for n in fps:
		face.update(dt,"Carry" if n<fps/2 else "Run",n*dt,25,60,0)
		for key in TARGET:
			var v:float=face.controls[key]
			var jump:=absf(v-previous[key])
			max_step=maxf(max_step,jump)
			expect(is_finite(v),"nonfinite "+key)
			if n==0 and absf(before[key]-TARGET[key])>.1:
				expect(absf(v-TARGET[key])>.001,"instant snap "+key)
		previous=face.controls.duplicate()
		if n+1==fps/10:middle=previous
	for key in TARGET:expect(absf(face.controls[key]-TARGET[key])<.02,"target "+key)
	face.clear_controls()
	for i in fps:face.update(dt,"Walk",i*dt,0,100,0)
	expect(face.controls.LidL<.1 and face.controls.MouthOpen<.2,"release overrides")
	print("FACE ", "cat" if cat else "fox"," fps=",fps," max_step=",max_step," at_100ms=",middle)
	c.free()
	return middle

func run()->void:
	for cat in [false,true]:
		var base:=sample(cat,30)
		for fps in [60,120]:
			var values:=sample(cat,fps)
			for key in TARGET:expect(absf(base[key]-values[key])<.03,"frame rate dependence "+key)
	print("TEST face ",ok)
	quit(0 if ok else 1)
