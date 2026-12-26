# Cat proportions from art/couriers.png. Preserve joint origins.
for key,(bm,palette) in meshes.items():
    if key=='Head':
        for v in bm.verts:
            p=(v.co+xyz(piv[key]))*383
            x=p.x;z=893-p.z;y=790-p.y
            if z<325 and abs(x)>69:
                f=max(0,min(1,(320-z)/180))
                z+=f*48
                x*=1-.115*f
            if y>895:y=895+(y-895)*.28
            if z>358 and abs(x)>140:x=math.copysign(140+(abs(x)-140)*.65,x)
            v.co=xyz((x,y,z))-xyz(piv[key])
        for f in bm.faces:
            if palette[f.material_index]==ivory and 303<463-f.calc_center_median().z*383<387 and f.calc_center_median().y<-.02:
                f.material_index=palette.index(amber) if amber in palette else f.material_index
    if key=='Tail':bm.free()
if 'Tail' in meshes:
    del meshes['Tail']
    part='Tail'
    tube([(0,750,660),(-60,688,706),(-133,640,718),(-192,617,682),(-223,610,612),(-221,611,552)],[21,19,17,18,19,22],fur,10)
    oval([(-221,611,569,17,18),(-223,612,545,32,31),(-224,616,521,35,32),(-225,613,498,16,15)],ivory,10)
part='Head'
for s in [-1,1]:
    for i in [0,1]:
        tube([(s*108,825,395),(s*148,839,393+i*14),(s*211,856,373+i*58)],[5,6,4],coal,6)
if stage>=8:
    for key,(bm,palette) in meshes.items():
        palette[:]=[{fur:'5c5866',ivory:'f7cb94','da541e':'5c5866','a83718':'413b4b','c64417':'3d3c47'}.get(c,c) for c in palette]
        if key=='Head':
            for f in bm.faces:
                if palette[f.material_index]=='f7cb94' and 303<463-f.calc_center_median().z*383<387 and f.calc_center_median().y<-.02:
                    f.material_index=palette.index('ed9512')