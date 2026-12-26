teal='28616a';iron='4c4541';rubber='24232a';steel='ab9780';hide='76402b';light='ffdda3';yellow='ec982a'
# axis conversion relative to Godot body origin. Blender -Y, Godot -Z after yaw flip
def hoop(x,y,z,r1,r2,w,start,stop,n,c):
    rows=[]
    for j in range(n+1):
        a=start+(stop-start)*j/n
        rows.append([(x+dx,y+r*sin(a),z+r*cos(a)) for dx,r in [(-w*.5,r1),(-w*.5,r2-.022),(-w*.35,r2),(w*.35,r2),(w*.5,r2-.022),(w*.5,r1)]])
    if stop-start>6:
        faces=[]
        for j in range(n):
            for k in range(6):
                a=6*j+k;d=6*j+(k+1)%6
                faces.append([a,d,(d+6)%(6*n),(a+6)%(6*n)])
        solid(sum(rows[:-1],[]),faces,c)
    else:loft(rows,c)
for k,(x,y) in enumerate([(.39,-.88),(.39,.88),(-1.13,.24)]):
    z=.345
    part='Wheel'+str(k)
    pivots[part]=(x,y,z)
    hoop(x,y,z,.23,.345,.15,0,2*pi,20,rubber)
    tube([(x-.12,y,z),(x+.12,y,z)],[.087,.087],steel,10)
    if detail:
        hoop(x,y,z,.209,.239,.107,0,2*pi,20,steel)
        for j in range(5):
            a=pi*j/5
            tube([(x,y+i*cos(a),z+i*sin(a)) for i in (-.22,.22)],[.014,.014],iron,5)
    part='Frame'
    hoop(x,y,z,.371,.42,.2,-1.09,1.24,12,teal)
for y in [-.11,.47]:
    oval([(.39,y,.92,.18,.205),(.39,y,.99,.211,.232),(.39,y,1.035,.176,.203)],hide,10,.67)
    tube([(.39,y,.56),(.39,y,.93)],[.076,.067],iron)
oval([(.39,-.49,.714,.18,.261),(.39,-.49,.84,.228,.315),(.39,-.49,1.02,.171,.238),(.39,-.51,1.054,.09,.114)],teal,12,.8)
for s in [-1,1]:
    x=.39+s*.123
    tube([(x,-.88,.345),(x,-.654,1.22)],[.035,.046],iron)
    tube([(x,-.7,.822),(x,-.53,.314),(x,.33,.32),(x,.88,.345)],[.035]*4,iron)
    tube([(x,.89,.345),(x,.432,.805),(x,-.712,.839)],[.034]*3,iron)
tube([(.39,-.74,1.05),(.39,-.93,1.05)],[.146,.153],steel,14)
tube([(.39,-.928,1.05),(.39,-.97,1.05)],[.121,.103],light,14)
tube([(-.12,-.54,1.28),(.39,-.68,1.22),(.9,-.54,1.28)],[.028]*3,iron,8)
# actual hollow sidecar with stepped nose
tube([(-1.18,.24,.345),(.41,.24,.43)],[.055,.055],iron)
loft([[(x,y,z) for x,z in [(-.62-w,bottom),(-.62+w,bottom),(-.62+w+.045,top),(-.62+w-.011,top),(-.62+w-.054,bottom+.064),(-.62-w+.054,bottom+.064),(-.62-w+.011,top),(-.62-w-.045,top)]] for y,w,bottom,top in [(-.79,.26,.529,.677),(-.61,.369,.361,.83),(-.31,.395,.33,.91),(.352,.395,.333,.88),(.69,.355,.41,.84)]],teal)
for y,w,lo,hi in [(-.76,.297,.515,.684),(.68,.38,.41,.833)]:
    slab_points=[(-.62-w,y,lo),(-.62+w,y,lo),(-.62+w,y,hi),(-.62-w,y,hi)]
    loft([slab_points,[(x,d+.05,z) for x,d,z in slab_points]],teal)
if detail:
    for y in [-.11,.47]:
        for s in [-1,1]:
            tube([(.39+s*.104,y,.786),(.39+s*.104,y,.939)],[.04,.04],steel,8)
    tube([(-1.134,.06,.683),(-1.134,.01,.694)],[.058,.061],yellow)
    for i in range(6):
        oval([(.39,-.222,.466+i*.044,.229,.164),(.39,-.222,.495+i*.044,.23,.16)],steel,8,.75)
    tube([(.13,0,.476),(.65,0,.476)],[.146,.146],iron,10)
    for s in [-1,1]:
        x=.39+s*.316
        tube([(x,-.71,1.03),(x,-.82,1.03)],[.049,.056],yellow)
        tube([(.39+s*.16,-.682,1.22),(.39+s*.24,-.68,1.39),(x,-.682,1.42)],[.014]*3,iron,6)
        tube([(x,-.69,1.42),(x,-.64,1.42)],[.069,.073],iron)
        tube([(.39+s*.19,-.252,.517),(.39+s*.26,-.33,.34),(.39+s*.26,.1,.271),(.39+s*.26,.84,.316)],[.03,.032,.033,.055],steel)
    for x,y in [(-.62,-.791)]:
        a=[(x-.14,y,.57),(x+.14,y,.57),(x+.14,y,.692),(x-.14,y,.692)]
        loft([a,[(i,j+.02,k) for i,j,k in a]],light)
        tube([(x-.14,y-.003,.692),(x,y-.003,.61),(x+.14,y-.003,.692)],[.007]*3,hide,4)