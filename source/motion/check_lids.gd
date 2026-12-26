extends SceneTree
func _initialize()->void:
	for fps in [30,60,120]:
		for state in ["Land","Tumble","Idle"]:
			var face=preload("res://courier_face.gd").new()
			face.material.shader=preload("res://courier_face.gdshader")
			if state!="Idle":face.next_blink=50
			var prev:=0.0
			var peak:=0.0
			var jump:=0.0
			for i in range(fps*2):
				face.update(1.0/fps,state,float(i)/fps,0,100,0)
				var value:float=face.controls.LidL
				peak=maxf(peak,value)
				jump=maxf(jump,absf(value-prev))
				prev=value
			print(fps," ",state," peak=",peak," max_step=",jump)
			assert(peak>.96 and jump<.56)
	quit()
