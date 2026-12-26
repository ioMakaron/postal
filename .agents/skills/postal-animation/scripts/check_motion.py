"""Read the evaluated Blender timeline. Never save or modify the source file."""
import bpy, argparse, json, sys, math
from mathutils import Vector
p=argparse.ArgumentParser()
p.add_argument("--rig",required=True)
p.add_argument("--frames",nargs=2,type=int,required=True)
p.add_argument("--velocity",type=float,nargs=3,default=(0,0,0))
p.add_argument("--contact",nargs=3,action="append",default=[],metavar=("BONE","START","END"))
p.add_argument("--loop",action="store_true")
p.add_argument("--exclude",action="append",default=[])
p.add_argument("--limit",type=float,default=0.02)
p.add_argument("--degrees",type=float,default=2)
a=p.parse_args(sys.argv[sys.argv.index("--")+1:])
s=bpy.context.scene
o=s.objects[a.rig]
start,end=a.frames
fps=s.render.fps/s.render.fps_base
if not (o.type=='ARMATURE' and end>start and (a.loop or a.contact)):
    raise ValueError("Require armature, increasing range, contacts or loop")
names=[b.name for b in o.data.bones if b.use_deform and b.name not in a.exclude]
if a.loop and not names: raise ValueError("No deform bones for seam check")
spans=[]
for b,i,j in a.contact:
    i,j=int(i),int(j)
    if b not in o.pose.bones or not start<=i<j<=end: raise ValueError((b,i,j))
    spans.append((b,i,j,[]))
old=s.frame_current,s.frame_subframe
v=Vector(a.velocity)
poses=[]
try:
    for f in range(start,end+1):
        s.frame_set(f)
        rig=o.evaluated_get(bpy.context.evaluated_depsgraph_get())
        def world(b):return rig.matrix_world @ rig.pose.bones[b].matrix
        if a.loop and f in (start,end):
            poses.append({b:world(b).copy() for b in names})
        for b,i,j,points in spans:
            if i<=f<=j:points.append(world(b).translation+v*((f-start)/fps))
finally:
    s.frame_set(old[0],subframe=old[1])
out=dict(rig=o.name,frames=[start,end],fps=fps,contacts=[],loop_flags=[])
bad=False
for b,i,j,pts in spans:
    drift,k=max(((pt-pts[0]).length,k) for k,pt in enumerate(pts))
    bad |= drift>a.limit
    out['contacts'].append(dict(bone=b,interval=[i,j],max_drift=drift,worst_frame=i+k))
if a.loop:
    for b in names:
        x,y=[pose[b] for pose in poses]
        d=(x.translation-y.translation).length
        angle=math.degrees(x.to_quaternion().rotation_difference(y.to_quaternion()).angle)
        angle=min(angle,360-angle)
        if d>a.limit or angle>a.degrees:
            out['loop_flags'].append(dict(bone=b,distance=d,degrees=angle))
            bad=True
out['review']=bad
print('MOTION_REPORT',json.dumps(out,ensure_ascii=False,allow_nan=False),flush=True)
if bad: raise RuntimeError('Review flagged motion intervals')
