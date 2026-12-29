"""Local lanes and yards, executed after regional splines in build_region.py.
The nine plans follow the junctions in v003/map and the staggered, street-facing
house and garden plots in v001/05_village. Coordinates relative to each town.
"""
import math
import random

# Each line begins on an existing road and returns to a different bend, except
# short dead ends marked with None. No extra through road behind the post office.
_lanes = [
    [[(-86,-34),(-71,12),(-44,52),(-9,69),(43,57)],
     [(34,-29),(72,-14),(91,16),(70,55),(42,54)]],
    [[(-94,33),(-84,-10),(-61,-52),(-17,-70),(21,-49),(39,-21)],
     [(-16,6),(5,47),(43,64),(84,51),(115,56),None]],
    [[(-104,-8),(-86,-56),(-44,-83),(-2,-78),(36,-42),(32,13),(27,44)],
     [(-48,-4),(-63,30),(-60,67),(-30,84),(15,78),(42,70)]],
    [[(-103,-29),(-59,-60),(-32,-93),(7,-102),(54,-88),(74,-43),(57,-1),(26,32)],
     [(-46,-14),(-68,31),(-58,61),(-18,77),None]],
    [[(-100,18),(-68,-18),(-64,-56),(-29,-84),(19,-75),(38,-49)],
     [(28,57),(68,36),(96,-3),(102,-42),None]],
    [[(-1,-82),(-36,-73),(-83,-38),(-85,8),(-47,46),(-11,44),(23,19)],
     [(-2,-21),(38,-42),(76,-43),(100,-19),(93,26),(70,54)]],
    [[(-104,38),(-101,-14),(-81,-57),(-44,-69),(-1,-59),(36,-11)],
     [(-41,16),(-40,58),(-12,87),(40,75)]],
    [[(-86,14),(-65,-25),(-69,-68),(-49,-96),(-7,-80),(16,-45),(48,-8)],
     [(3,0),(12,42),(-21,81),(-13,116),None]],
    [[(-90,19),(-92,-15),(-67,-52),(-29,-68),(20,-61)],
     [(27,-84),(67,-63),(84,-28),(74,11),(39,37),(6,57)],
     [(-49,11),(-65,58),(-43,96),(-5,94),None]],
]

def _make_villages():
    result=[]
    for index,(cx,cz) in enumerate(towns):
        rng=random.Random(3107+index)
        trunk=[(x,z) for path in routes for x,z in path if math.hypot(x-cx,z-cz)<165]
        for lane in _lanes[index]:
            pts=[(cx+x,cz+z) for x,z in (lane[:-1] if lane[-1] is None else lane)]
            for k in ([0] if lane[-1] is None else [0,-1]):
                pts[k]=min(trunk,key=lambda p:math.dist(p,pts[k]))
            curve=[]
            padded=[pts[0]]+pts+[pts[-1]]
            for a,b,c,d in zip(padded,padded[1:],padded[2:],padded[3:]):
                n=max(1,math.ceil(math.dist(b,c)/4))
                for j in range(n):
                    t=j/n
                    curve.append([round(y+.5*t*(z-x+t*(2*x-5*y+4*z-w+t*(3*y-x-3*z+w))),2)
                                  for x,y,z,w in zip(a,b,c,d)])
            routes.append(curve+[list(pts[-1])])

        # Project onto the nearest segment so the front gate opens to the lane.
        segments=[]
        for path in routes:
            for (x,z),(u,v) in zip(path,path[1:]):
                if math.hypot(cx-x,cz-z)>190:continue
                dx,dz=u-x,v-z
                length2=dx*dx+dz*dz
                if length2>0:segments.append((x,z,dx,dz,length2))
        yards=[]
        target=[20,14,16,19,17,21,15,16,22][index]
        for attempt in range(2200):
            if len(yards)>=target:break
            theta=rng.random()*math.tau
            radius=rng.uniform(29,111 if attempt<100 else 140)
            x=round(cx+radius*math.cos(theta),2)
            z=round(cz+radius*math.sin(theta),2)
            if index==0 and abs(x-cx)<27 and -41<z-cz<13:continue
            if math.dist((x,z),farm)<43:continue
            if any(math.hypot(x-p,z-q)<23.5 for p,q,_,_ in yards):continue
            nearest=1e8
            for u,v,dx,dz,den in segments:
                t=max(0,min(1,((x-u)*dx+(z-v)*dz)/den))
                fx,fz=u+t*dx-x,v+t*dz-z
                dist=fx*fx+fz*fz
                if dist<nearest:
                    nearest=dist
                    yaw=math.atan2(fx,fz)
            if 15.1**2<nearest<21**2:
                yards.append([x,z,round(yaw+rng.uniform(-.13,.13),4),rng.randrange(3)])
        assert len(yards)==target, (index,len(yards))
        result.append(yards)
    return result

lots=_make_villages()
