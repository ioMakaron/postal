part='Body'
# split standing collar
for s in [-1,1]:
    rows=[]
    for z,w,d,cut in [(502,41,47,.055),(488,48,49,.10),(464,59,55,.25),(460,58,54,.26)]:
        angles=[cut+(pi+.012-cut)*i/12 for i in range(13)]
        rows.append([(s*r*sin(a),790+t*cos(a),z+cos(a)*5) for r,t,seq in [(w,d,angles),(w-5,d-5,reversed(angles))] for a in seq])
    loft(rows,blue)
    slab([(x*s,y,z) for x,y,z in [(24,864,589),(64,847,589),(68,854,635),(27,872,635)]],13,blue)
    slab([(x*s,y,z) for x,y,z in [(24,867,589),(64,850,589),(60,855,598),(30,868,598)]],8,navy)
tube([(0,840,493),(0,842,509),(0,845,548),(0,856,588),(0,866,646)],[2.6]*5,blue,6)
slab([(12,851,524),(49,840,524),(51,842,556),(13,853,556)],14,ivory)
slab([(12,852,524),(49,841,524),(32,850,546)],4,leather)
slab([(12,854,524),(49,843,524),(32,852,541)],4,ivory)
part='Head'
# Creased cap and visor, raised at the centre front
rows=[]
for z,w,y,d,h in [(282,58,792,65,13),(260,58,791,60,12),(247,63,787,55,13),(219,74,773,59,17),(207,65,775,55,14),(178,3,812,3,0)]:
    rows.append([(x,dep,zz-h*(1-abs(x/w)) ) for x,dep,zz in ring(0,y,z,w,d,d,16,.81)])
loft(rows,lambda j,k:amber if j==1 else navy)
rows=[]
for x in [-59,-50,-30,-10,0,10,30,50,59]:
    f=abs(x)/59
    z=258+18*f
    y=893-56*f*f
    rows.append([(x,815,z+1),(x,y-3,z-2),(x,y,z+2),(x,y-7,z+8),(x,815,z+10)])
loft(rows,blue)