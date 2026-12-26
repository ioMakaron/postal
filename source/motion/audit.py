import bpy as b,json,sys,pathlib,collections
root=pathlib.Path(__file__).parent
result={}
for who in ['redfox','feline']:
    b.ops.wm.open_mainfile(filepath=str(root.parent/who/'stage9.blend'))
    rig=next(o for o in b.context.scene.objects if o.type=='ARMATURE')
    r=result[who]=dict(name=rig.name,fps=b.context.scene.render.fps,scale=list(rig.scale),unit=b.context.scene.unit_settings.scale_length,actions=[(a.name,len(a.slots)) for a in b.data.actions],nla=[] if not rig.animation_data else list(rig.animation_data.nla_tracks.keys()),active=str(rig.animation_data.action) if rig.animation_data else None,constraints=sum(len(x.constraints) for x in rig.pose.bones),bones={x.name:[x.parent.name if x.parent else '-',list(x.head_local),list(x.tail_local),x.use_deform] for x in rig.data.bones},weights={})
    for ob in b.context.scene.objects:
        if ob.type!='MESH':continue
        counts=collections.Counter()
        bad=0
        for v in ob.data.vertices:
            bad+=abs(sum(g.weight for g in v.groups)-1)>.0001
            for g in v.groups:counts[ob.vertex_groups[g.group].name]+=1
        r['weights'][ob.name]=[bad,dict(counts)]
    print(who,rig.name,r['fps'],r['scale'],r['actions'],r['nla'],r['constraints'],r['weights'])
(root/'audit.json').write_text(json.dumps(result,indent=2))