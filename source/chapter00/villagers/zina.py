"""Aunt Zina. Landmarks from zina_v001.png, x origin 287, profile facing +y.
The Head surface carries the eye and mouth projection. Mask is the rigid trim.
"""

tan, cream, pink = 'E0A776','FFD6A4','EB9374'
grey, grey_shadow, silver = 'A28573','876955','E5CEB4'
bark, snout, nose_light = '8B593F','A44D37','D17459'
wool, olive, edging = '786232','806A37','594623'
scarf, plum, wine = '7F3840','602B32','4B242B'
linen, shade, pleat = 'DCAB80','B67F57','C79468'
belt, satin, wood = '74452F','FFE1B3','B67B38'
shoe, leather, sole = '764328','63371F','432715'

part('Head',1)
# Transverse skull stations defined by brow width, profile and nape.
# Station at 345 is sculpted into the two whisker pads, with a saddle for the nose.
z_skull = [(222,10,772,739),(230,41,789,706),(247,70,807,682),
           (276,91,827,666),(311,103,845,658),(345,120,869,651),
           (362,127,864,654),(379,106,856,666),(397,77,840,683),
           (410,38,808,701),(418,10,778,734)]
def z_face(x,z):
    for (a,w,f,_),(b,w1,f1,_) in zip(z_skull,z_skull[1:]):
        if a<=z<=b:
            k=(z-a)/(b-a)
            return 748+(f+(f1-f)*k-748)*max(0,1-(abs(x)/(w+(w1-w)*k))**2.3)**(1/2.3)
    return 748
z_head=[]
for z,w,front,rear in z_skull:
    row=[]
    for i,(x,y,h) in enumerate(ring(0,748,z,w,front-748,748-rear,24,2/2.3)):
        t=min(i,24-i)
        if z==345 and t<=5:
            h=[323,341,348,340,355,363][t]
            y-=[1,4,7,5,7,0][t]
        if z==362 and t<=5:
            h=[358,360,365,362,368,366][t]
        if z==397 and t<5:
            h-=[0,0,2,4,4][t]
        row.append((x,y,h))
    z_head.append(row)
def z_coat_color(j,i):
    k=min(i,23-i)
    if k>=8:return grey_shadow if j>=7 else grey
    if k==7 and j>=4:return grey
    if j>=5 and k<=3:return cream
    return tan
loft(z_head,z_coat_color)

part('Mask',2)
# Nose with single pale top plane, darker underside and tapered philtrum.
oval([(0,862,328,7,6),(0,866,331,15,6.8),(0,866,335,12,7.2),
      (0,866,343,2.5,4)],lambda j,i:nose_light if j<1 else snout,8,.76)
# Arched silver brows were projected back onto the profile, so they stand
# proud of the brow ridge in side view without intersecting the lash line.
for side in (-1,1):
    rows=[]
    for x,top,base in [(25,249,253),(31,238,252),(42,232,252),
                       (54,233,254),(65,241,260),(76,254,268),(82,266,273)]:
        row=[]
        for frac,offset in [(0,5),(.46,10),(1,8),(1,-13),(0,-13)]:
            h=top+(base-top)*frac
            row.append((x*side,z_face(x,h)+offset,h))
        rows.append(row)
    loft(rows,lambda j,i:silver if i!=2 else grey_shadow)
    # Side rolls are swept upward, ending just behind the cheekbone.
    oval([(side*x,y,h,w,d) for x,y,h,w,d in [
        (86,703,308,10,13),(94,694,316,25,22),(99,686,335,41,33),
        (100,682,353,47,35),(98,684,378,36,31),(91,692,396,21,20),
        (86,695,401,7,10)]],lambda j,i:grey_shadow if j>=4 else grey,10)
# Single bun low on the back of the head.
oval([(0,650,299,11,10),(0,652,308,34,34),(0,650,332,53,49),
      (0,649,355,60,52),(0,650,379,53,46),(0,651,400,37,34),
      (0,654,413,14,12)],lambda j,i:grey if j<4 else grey_shadow,12)

part('Mask',3)
# Upright right ear, recessed warm inner ear. The front rim twists outward.
ear=[]
for h,x,y,w,d in [(78,-44,741,2,2),(85,-56,730,17,13),
                  (104,-76,711,36,29),(126,-88,696,48,43),
                  (156,-90,687,53,48),(182,-90,683,52,45),
                  (211,-90,686,47,41),(249,-78,700,36,34),(281,-68,712,20,22)]:
    row=[]
    for xx,yy in [(-1,0),(-.86,.61),(-.69,.88),(-.57,.78),(0,.64),(.57,.78),
                  (.69,.88),(.86,.61),(1,0),(.66,-.68),(0,-1),(-.66,-.68)]:
        row.append((x+xx*w,y+yy*d+.18*w*xx,h))
    ear.append(row)
loft(ear,lambda j,i:pink if 3<=i<=4 and 0<j<7 else ('B4714C' if i in (2,5,9,10) else tan))
# The left ear arches above the forehead, turns over and widens before
# narrowing into its tip. Stations rotate continuously through the bend.
fold=[]
for x,y,h,w,d,angle in [(15,716,243,23,30,0),(22,723,208,21,29,10),
                        (31,731,188,16,28,32),(47,740,176,14,25,74),
                        (66,756,179,16,27,111),(91,780,198,21,33,133),
                        (118,803,224,28,39,139),(135,819,252,26,37,142),
                        (149,831,280,16,25,145),(154,835,295,7,13,147),
                        (153,834,300,2,6,149)]:
    a=math.radians(angle)
    fold.append([(x+w*cos(a)*cos(t),y+d*sin(t),h+w*sin(a)*cos(t))
                 for t in [i*2*pi/10 for i in range(10)]])
loft(fold,lambda j,i:('B97152' if j<4 else 'B77A52') if i in (0,9,1) else tan)

part('Body',4)
# Dress, cardigan and pleats share stations. The opening has its own
# thickness and the hem steps inward onto the continuous skirt surface.
body=[]
bodice=[(382,36,789,703),(419,43,792,700),(444,59,801,696),
        (462,82,813,694),(488,86,827,690),(524,83,838,686),
        (561,83,840,680),(565,84,841,678),(581,90,842,674),
        (585,92,843,673),(613,106,841,665),(658,119,837,652),
        (682,123,835,648),(689,121,832,647),(692,111,818,656),
        (727,122,821,649),(794,144,831,635),(809,145,832,634)]
for h,w,front,back in bodice:
    row=[]
    for i in range(32):
        k=min(i,32-i)
        a=2*pi*i/32
        xx=signed(sin(a),.9)
        yy=signed(cos(a),.9)
        u,v=xx*w,744+yy*(front-744 if yy>0 else 744-back)
        hh=h
        if h<=689 and k<=2:
            u=math.copysign(w*[0,.33,.39][k],xx)
            v=front-[3,6,0][k]
        if h>=692:
            # alternating broad and narrow folds, denser near the side seams
            recess=8 if k%4==1 else (3 if k%4==2 else 0)
            u-=recess*xx
            v-=recess*yy
            if h>=794:hh+=(10 if h==809 else 4)*abs(yy)**2-(4 if h==809 else 0)*abs(xx)**4
        if h in (682,689):hh-=11*abs(xx)**3
        row.append((u,v,hh))
    body.append(row)
def z_outfit(j,i):
    k=min(i,31-i)
    if j>=14:return [linen,pleat,linen,linen][k%4]
    if k==0 and j<=13:
        if 6<=j<=8:return belt
        return satin if j<6 else linen
    if k==1 or j==13:return edging
    if j==12:return '665127'
    return olive if k in (3,4,6,9) else wool
loft(body,z_outfit)

part('Body',5)
# Sleeves in relaxed A stance, knitted cuffs, four articulated silhouettes.
for side in (-1,1):
    part('Arm'+str(side),5)
    arm=[(48,744,475,22),(68,746,481,36),(92,746,502,37),
         (122,743,536,36),(132,742,548,38),(146,743,564,40),
         (153,744,572,38),(156,744,575,31),(158,744,578,33),
         (173,746,597,33),(174,746,600,29)]
    tube([(side*x,y,h) for x,y,h,r in arm],[r for x,y,h,r in arm],
         lambda j,i:edging if j in (5,6,9) else (wool if j<8 else olive),12)
    # Palm tapers into the finger roots, allowing a distinct thumb gap.
    tube([(side*x,y,h) for x,y,h in [(161,744,586),(177,745,605),
          (188,746,615),(192,745,621)]],[16,22,24,20],tan,10)
    # Thumb splays out from the base of the palm. Stagger finger length
    # and depth so the fingertips separate in both orthographic views.
    for x,y,h,dx,dy,dh,r in [(173,753,607,-17,19,36,10),(180,756,617,17,-2,55,10),
                            (190,744,616,25,-10,51,10),(200,735,613,28,-20,35,9)]:
        tube([(side*(x+dx*t+2*sin(pi*t)),y+dy*t-2*sin(pi*t),h+dh*t) for t in (0,.48,.85,.96,1)],
             [r,r*.97,r*.82,r*.57,r*.26],tan,8)
    part('Leg'+str(side),5)
    oval([(side*x,y,h,w,r) for x,y,h,w,r in [
        (42,744,768,22,27),(45,745,821,23,27),(46,742,857,21,26),
        (46,743,871,23,27),(48,749,888,24,28)]],belt,10)
    part('Leg'+str(side),6)
    # Contrasting instep and low shoes with a narrow heel and broad toe.
    shoe_rows=[]
    for x,y,h,w,f,b in [(46,742,857,19,25,22),(47,744,865,24,35,24),
                        (49,746,874,33,54,38),(56,752,882,43,77,47),
                        (61,753,890,47,85,50),(63,754,903,49,90,51),
                        (63,754,909,49,90,51),(63,754,913,48,88,50)]:
        row=[]
        for j,(u,v,z) in enumerate(ring(0,y,h,w,f,b,14,.73)):
            t=(v-y)/f
            z+=(7*t-4*abs(u)/w) if h==874 else 0
            row.append((side*(x+u*(1-.21*max(0,-t))+5*t),v,z))
        shoe_rows.append(row)
    loft(shoe_rows,lambda j,i:sole if j>=5 else (tan if j==1 and i in (0,1,2,11,12,13) else (leather if i in (5,6,7,8) else shoe)))

part('Body',7)
# Folded scarf, swept downward across the chest, with two unequal tails.
wrap=[]
for h,w,fr,ba,offset in [(394,65,797,704,9),(403,76,806,698,12),
                         (423,80,828,691,21),(430,84,833,698,23),
                         (446,91,836,688,30),(452,88,829,691,30),(460,78,820,706,31)]:
    row=[]
    for i,(x,y,z) in enumerate(ring(0,748,h,w,fr-748,748-ba,18,.85)):
        front=max(0,(y-748)/(fr-748))
        dip=max(0,1-abs(x/w-.19))
        z+=front*(offset*dip+6*x/w)+(1-front)*4*cos(i*.7)
        row.append((x,y,z))
    wrap.append(row)
loft(wrap,lambda j,i:[wine,scarf,plum,scarf,plum,wine][j])
oval([(x,y,h,w,d) for x,y,h,w,d in [
    (38,805,453,20,12),(45,819,476,22,12),(51,830,520,23,15),
    (57,834,558,24,14),(57,833,562,23,13)]],scarf,8,.36)
oval([(x,y,h,w,d) for x,y,h,w,d in [
    (-32,715,425,26,15),(-37,696,454,31,17),(-41,677,504,34,16),
    (-47,669,536,36,14)]],scarf,8,.42)
for k in range(4):
    x=-73+17*k
    oval([(x,668,528,6.9,9),(x-2,661,569+(k%2)*5,6.2,7)],
         plum if k in [0,3] else scarf,6,.5)

part('Body',8)
# Curved patch pockets follow the flanks rather than floating over them.
for side in (-1,1):
    rows=[]
    for h,x,w,front in [(611,78,29,853),(617,79,31,855),
                        (653,86,32,856),(659,86,27,855)]:
        row=[]
        for k,depth in [(-1,-45),(-1,0),(0,0),(1,0),(1,-45),(0,-45)]:
            u=x+k*w
            y=front-.0050*u*u+depth
            row.append((side*u,y,h-3*k))
        rows.append(row)
    loft(rows,lambda j,i:olive if j==1 and i in (1,2) else edging)
# Horn buttons with dark turned rims on the knit, pearl buttons underneath.
for x,y,h,r,col in [(-34,838,557,10,wood),(-37,839,603,10,wood),
                    (7,831,505,7,satin),(8,837,540,7,satin)]:
    tube([(x,y-13,h),(x,y+3,h),(x,y+5,h),(x,y+6,h)],
         [r*.82,r,r*.9,r*.6],lambda j,i:bark if j==0 else col,10)

joints={'hips':(0,744,629),'neck':(0,744,423),'shoulder':(70,746,481),
        'elbow':(128,743,544),'wrist':(174,746,597),'hip':(42,744,639),
        'knee':(43,748,756),'ankle':(46,742,857)}
