"""Semyonych. Coordinates measured on docs/art/references/chapter_00_npcs/semyonych_v001.png.
Origin at front x=286. Depth follows the right-facing profile. Run inside the portrait builder.
"""
# Fur planes: center blaze and jaw, charcoal mantle, inner ear and nose.
s_cream='ffe3bb'; s_cheek='f5d4ae'; s_chin='c89875'; s_ink='403033'; s_coal='332529'
s_wool='824929'; s_rib='68351e'; s_cable='693820'; s_shirt='f4d3a9'
s_pants='48322b'; s_sole='39251e'; s_hide='824829'
s_copper='68381d'
# The two seams bounding the blaze, the mask border and the cheek ridge are
# edges of the face itself. Each half contains the tip and the nape only once.
part('Head',1)
s_sections=[
 # Z, front center, stripe X/Y, mask X/Y, ridge X/Y, back, rear stripe x
 (152,802,30,799,38,794,46,778,745,29),
 (163,852,40,846,59,835,76,768,715,38),
 (192,883,33,880,86,833,106,753,694,33),
 (231,913,26,909,117,812,144,729,657,28),
 (249,924,23,918,112,821,155,722,646,26),
 (268,932,20,924,105,837,168,711,634,24),
 (277,938,19,928,101,851,173,706,636,23),
 (288,947,20,934,92,869,160,696,651,20),
 (301,957,22,942,73,895,141,690,682,17),
 (311,965,24,946,57,911,121,719,702,16),
 (322,969,27,950,41,925,96,760,737,13),
 (338,956,25,945,37,917,55,795,775,11),
 (350,912,17,902,22,885,29,830,803,9),
 (356,871,7,868,10,863,14,851,834,5)]
s_rows=[]
for j,(z,f,bx,by,mx,my,rx,ry,back,rstripe) in enumerate(s_sections):
    # Cheeks angle down to chin and split at the snout. The longer profile
    # forms naturally from the last three stations under the eye.
    d=0.61 if j<4 else 0.56
    mid=(bx+(mx-bx)*d,by-(by-my)*(.34 if j<5 else .55))
    stripe_back=back+(ry-back)*.06
    half=[(0,f),(bx,by),mid,(mx,my),((mx+rx)*.5,my-(my-ry)*.39),
          (rx,ry),(.79*rx,back+.41*(ry-back)),(.53*rx,back+.16*(ry-back)),(rstripe,stripe_back),(0,back)]
    s_rows.append([(x,y,z) for x,y in half]+[(-x,y,z) for x,y in half[-2:0:-1]])

def s_fur(j,i):
    k=min(i,17-i)
    if k==0:return s_cream if j<10 else s_cheek
    if k<3:return s_ink if j<9 else s_cheek
    if k<5:return s_ink if j<3 else (s_cream if j<7 else s_cheek if j<9 else s_chin)
    if k==5:return s_coal if j<6 else s_cheek if j<8 else s_chin
    if k==6 and j>=6:return s_cheek if j<8 else s_chin
    if k==8 and j<6:return s_cream
    return s_ink if j<6 else s_coal
loft(s_rows,s_fur)
part('Mask',2)
oval([(0,972,315,19,18),(0,975,321,27,25),(0,973,328,23,24),
      (0,966,342,11,13),(0,931,346,3,7)],lambda j,i:'493537' if j==0 else '2a1e20',10,.78)
# Shallow bowls, each curled toward one temple. Cream piping forms the
# outward rim, with darker fur inset into the bowl of each ear.
part('Head',3)
for s in [-1,1]:
    ear=[]
    for w,r,y,z in [(28,32,666,181),(46,50,685,177),(48,47,708,177),(37,36,723,179),(28,28,716,182),(10,10,708,184)]:
        row=[]
        for i in range(12):
            a=i*pi/6
            x=w*signed(sin(a),.87)
            row.append((s*(99+x),y-.32*x,z-r*signed(cos(a),.87)+x*.18))
        ear.append(row)
    loft(ear,lambda j,i:s_cheek if j<2 else s_cream if j==2 else s_ink if j==3 else s_coal)

# Curved spine and high sloped shirt collar.
part('Body',4)
oval([(0,755,291,51,63),(0,754,330,58,62),(0,731,366,52,57),
      (0,706,411,45,40)],s_coal,12)
# Cable vest panels. Knit lines are integral narrow color faces on the
# shell; they add no floating ribbons, extra material slots or z-fighting.
s_vest=[
 (345,46,695,754,667),(361,62,701,769,650),(385,94,699,768,623),
 (398,96,698,769,614),(412,92,695,766,607),(426,88,690,764,602),
 (441,85,688,763,597),(456,84,684,761,593),(471,84,683,761,591),
 (486,85,682,761,589),(501,87,681,763,588),(516,90,680,764,588),
 (531,93,680,767,587),(546,96,680,770,587),(561,99,680,773,586),
 (576,102,681,775,587),(588,100,682,773,591),(596,97,682,770,593),
 (619,96,682,768,597),(624,92,682,764,601)]
# Alternate serpentine stitches distributed around front and back.
s_rows=[]
for j,(z,w,y,f,r) in enumerate(s_vest):
    wave=sin((j-3)*pi/2)*.088 if 3<=j<=16 else 0
    row=[]
    for side in [1,-1]:
        for k in range(12):
            a=pi*(k//2+.5)/6-pi/2+wave*(-1 if k%4<2 else 1)+(.022 if k%2 else -.022)
            row.append((side*w*sin(a),y+(f-y if side>0 else r-y)*cos(a),z))
        row.append((side*w,y,z))
    s_rows.append(row)
def s_knit(j,i):
    if j==16 or j==18:return '502919'
    if j==17:return s_rib if i%13 in (0,2,4,6,8,10) else '79432a'
    return s_cable if i%13 in (0,2,4,6,8,10) else s_wool
loft(s_rows,s_knit)
# Shirt triangular inset and turned points. Each nested band follows
# the vest curvature to the point of the V.
def s_bib(z,w,base,deep,c):
    edge=[(-w,base,z),(0,776,z+6),(w,base,z),(0,deep,458+(0 if c==s_shirt else 32))]
    slab(edge,53,c)
s_bib(361,59,749,769,s_rib)
s_bib(370,48,758,773,s_shirt)
for s in [-1,1]:
    slab([(s*x,y,z) for x,y,z in [(50,754,345),(63,744,363),(42,779,414),(21,789,386),(2,791,410)]],32,s_shirt)
# Sloping wrap follows the posture visible in the side view.
loft([[(x,y,z+.36*(y-730)+7) for x,y,_ in ring(0,730,z,w,r,r,16,.86)]
      for z,w,r in [(346,56,59),(349,60,63),(368,63,65),(373,60,61)]],s_shirt)
oval([(0,681,589,83,70),(0,681,620,81,68),(0,683,640,86,75),
      (0,686,656,62,55)],s_pants,12,.72)

# A triangular gap between the turned-down points shows his dark neck.
slab([(-42,795,353),(0,803,348),(42,795,353),(0,796,410)],39,s_coal)
for s in (-1,1):
    part('Arm'+str(s),5)
    tube([(s*x,y,z) for x,y,z in [(68,708,405),(87,708,419),(105,705,449),(132,699,495),
          (137,698,507),(144,700,521),(161,704,558),(169,708,581)]],
         [25,35,36,38,40,39,36,31],lambda j,i:'d7af8e' if j==5 else s_shirt,12)
    tube([(s*x,y,z) for x,y,z in [(152,705,544),(155,705,549),(170,709,585),(171,710,588)]],
         [38,44,44,41],lambda j,i:'d6ac89' if j==2 else s_shirt,12)
    # Palm and three folded fingers with a separate opposing thumb.
    oval([(s*x,y,z,w,d) for x,y,z,w,d in [(170,709,568,21,21),(176,711,590,24,26),
          (185,715,610,29,30),(189,717,635,27,29),(192,715,651,20,25)]],s_ink,10,.81)
    for x,y,z,dx,dy,dz in [(172,734,616,158,745,657),(179,698,634,194,687,687),
                           (190,718,634,201,711,693),(203,732,630,212,735,680)]:
        tube([(s*x,y,z),(s*((x+dx)*.5+2),.5*(y+dy),.5*(z+dz)),
              (s*dx,dy,dz-6),(s*dx,dy+2,dz)],[12.4,10.8,9.7,5.2],s_ink,7)
    part('Leg'+str(s),5)
    oval([(s*x,y,z,w,d) for x,y,z,w,d in [(42,682,601,35,49),(46,684,636,44,65),
          (46,692,689,40,57),(46,692,735,37,50),(46,687,757,35,45),
          (46,684,811,31,40),(46,683,829,31,38),(46,683,832,29,36)]],
         lambda j,i:'382725' if j==6 else s_pants,12,.77)
    part('Leg'+str(s),6)
    oval([(s*x,y,z,w,d) for x,y,z,w,d in [(46,685,819,27,32),(46,685,837,28,34),
          (46,691,845,32,42),(49,708,852,39,59),(51,716,858,45,70),
          (52,717,867,48,73),(53,718,879,49,74),(53,718,892,49,74)]],
         lambda j,i:s_sole if j==6 else '4b2b20' if j<2 else '704027' if j==3 else s_hide,14,.65)
# Wire pince-nez with tilted oval lenses seen edge-on.
part('Mask',7)
for s in (-1,1):
    vs=[];fs=[]
    for j in range(20):
        a=pi*j/10
        for i in range(6):
            wire_angle=pi*i/3
            xx=43+(20+2.9*cos(wire_angle))*sin(a)
            zz=296+(22+2.9*cos(wire_angle))*cos(a)
            vs.append((s*xx,960-.58*xx+.20*(zz-296)+3.2*sin(wire_angle),zz))
            nxt=6*((j+1)%20)
            fs.append([j*6+i,j*6+(i+1)%6,nxt+(i+1)%6,nxt+i])
    patch(vs,fs,s_copper)
    # Bridge feet set into the tapered ridge of the muzzle.
    tube([(s*23,947,294),(s*18,939,296),(s*13,930,297)],[3.6,3.4,3.5],s_copper,7)
tube([(x,950-abs(x)*.32,z) for x,z in [(-24,286),(-19,280),(-10,276),(0,275),
      (10,276),(19,280),(24,286)]],[3.1]*7,s_copper,7)
# Chest pocket and fountain pen on the character's left.
part('Body',8)
slab([(32,765,476),(75,737,476),(75,741,536),(32,769,536)],30,'61311d')
slab([(35,766,480),(71,743,480),(71,747,532),(35,770,532)],9,'89482a')
slab([(32,768,476),(75,740,476),(75,741,492),(32,769,492)],10,'763a1e')
oval([(59,744,442,2,2),(59,744,446,6,6),(59,746,486,6,6)],'354a61',8)
tube([(59,745,464),(59,754,466),(59,756,474),(59,756,502),(59,756,505)],
     [3.1,3.7,3.8,3.6,2.5],'edb45d',7)
joints={'hips':(0,682,613),'neck':(0,745,328),
        'shoulder':(86,708,418),'elbow':(137,698,508),'wrist':(173,708,586),
        'hip':(45,682,627),'knee':(46,692,734),'ankle':(46,685,833)}
