extends RefCounted
# Solve in skeleton space. The pole picks a stable plane even near extension.
var rig:Skeleton3D
var previous_poles:Dictionary={}
func aim(id:int,old:Vector3,goal:Vector3,weight:float)->void:
	if old.length_squared()<.000001 or goal.length_squared()<.000001:return
	var current:=rig.get_bone_global_pose(id)
	var q:=Quaternion(old.normalized(),goal.normalized())
	current.basis=Basis(Quaternion.IDENTITY.slerp(q,weight))*current.basis
	rig.set_bone_global_pose(id,current)
func solve(a:int,b:int,end:int,target:Vector3,pole:Vector3,w:float)->void:
	if w<=.001:return
	var start:=rig.get_bone_global_pose(a).origin
	var middle:=rig.get_bone_global_pose(b).origin
	var tip:=rig.get_bone_global_pose(end).origin
	var ab:=start.distance_to(middle)
	var bc:=middle.distance_to(tip)
	var axis:=target-start
	var length:=clampf(axis.length(),absf(ab-bc)+.0001,ab+bc-.00005)
	if axis.length_squared()<.00001:return
	axis=axis.normalized()
	var bend:=pole.slide(axis)
	if bend.length_squared()<.01:bend=previous_poles.get(a,Vector3.RIGHT).slide(axis)
	bend=bend.normalized()
	previous_poles[a]=bend
	var along:=(ab*ab+length*length-bc*bc)/(2*length)
	var elbow:=axis*along+bend*sqrt(maxf(0,ab*ab-along*along))
	aim(a,middle-start,elbow,w)
	middle=rig.get_bone_global_pose(b).origin
	tip=rig.get_bone_global_pose(end).origin
	aim(b,tip-middle,start+axis*length-middle,w)
func foot(s:String,goal:Vector3,up:Vector3,weight:float)->void:
	var end:=rig.find_bone("Boot"+s)
	var old:=rig.get_bone_global_pose(end).basis
	solve(rig.find_bone("Leg"+s),rig.find_bone("Shin"+s),end,goal,Vector3(.11*int(s),0,1),weight)
	var foot_pose:=rig.get_bone_global_pose(end)
	foot_pose.basis=Basis(Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP,up),weight))*old
	rig.set_bone_global_pose(end,foot_pose)
func hand(s:String,palm:Vector3,w:float)->void:
	var end:=rig.find_bone("Hand"+s)
	var a:=rig.find_bone("Arm"+s)
	var b:=rig.find_bone("Forearm"+s)
	var direction:=(palm-rig.get_bone_global_pose(a).origin).normalized()
	var wrist:=palm-direction*.134
	solve(a,b,end,wrist,Vector3(float(s)*.85,-1,-.25),w)
	var pose:=rig.get_bone_global_pose(end)
	aim(end,pose.basis.y,palm-pose.origin,w)