"""Contact and loop review of a fresh import, in Blender metres."""
import bpy as b,sys,json,math
from pathlib import Path
from mathutils import Vector
src=Path(sys.argv[-1]).resolve()
b.ops.wm.read_factory_settings(use_empty=True)
b.context.scene.render.fps=60
b.ops.import_scene.gltf(filepath=str(src))
rig=next(o for o in b.context.scene.objects if o.type=='ARMATURE')
report={}
for t in rig.animation_data.nla_tracks:t.mute=True
for a in b.data.actions:
    rig.animation_data.action=a
    rig.animation_data.action_slot=a.slots[0]
    f0,f1=map(round,a.frame_range)
    key=a.name.split('|')[-1]
    cyc={'Walk':(1.06666667,.51),'Haul':(.92,.545),'Run':(1.62,.314),'Sprint':(2.16,.24),'Carry':(1.18,.415),'Together':(.88,.555)}
    poses=[]
    for frame in range(f0,f1+1):
        b.context.scene.frame_set(frame)
        poses.append({p.name:rig.matrix_world@p.matrix for p in rig.pose.bones})
    r=report[key]={'frames':[f0,f1],'intervals':f1-f0}
    if key in cyc or key in ['Idle','Burden','Hold','Ride','Passenger','Sidecar']:
        r['loop_mm']=round(max((p.translation-poses[0][k].translation).length for k,p in poses[-1].items())*1000,3)
        r['loop_deg']=round(max(math.degrees(2*math.acos(min(1,abs(p.to_quaternion().dot(poses[0][k].to_quaternion()))))) for k,p in poses[-1].items()),3)
    if key in cyc:
        travel,duty=cyc[key]
        for s,base in [('1',0),('-1',.5)]:
            k='Boot'+s
            rest=rig.data.bones[k].matrix_local
            point=rest.inverted()@Vector((rest.translation.x,rest.translation.y,0))
            values=[]
            for j,f in enumerate(poses):
                u=j/(f1-f0)-base
                if .15*duty<=u<=.78*duty:
                    v=f[k]@point+Vector((0,-travel*u,0))
                    values.append((v,j+f0))
            r[k]=dict(drift_mm=round(1000*max((v-values[0][0]).length for v,i in values),3),height_mm=round(max(abs(v.z) for v,i in values)*1000,3),frames=[values[0][1],values[-1][1]])
    print("MOTION_REPORT",key,r)
src.with_suffix('.json').write_text(json.dumps(report,indent=2))
assert all(r.get('loop_mm',0)<20 and r.get('loop_deg',0)<2 and all(r.get(k,{}).get('drift_mm',0)<20 for k in ['Boot1','Boot-1']) for r in report.values())