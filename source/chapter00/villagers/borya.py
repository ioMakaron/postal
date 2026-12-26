"""Borya, 1.82 m. Sheet borya_v001.png. Front axis 288, sole 892.
Run from the shared NPC builder, using the portrait.py section convention.
"""
part("Head",1)
fur='a6694a'
shadow='80492f'
beard='c98c66'
ochre='c5805d'
ivory='ffdda3'
coat='796435'
cuff='574526'
leather='5d3524'
pants='44332c'
brass='c48836'
# Width, face and occiput sampled independently on the two projections.
skull=[(193,56,828,680),(219,90,850,647),(242,108,860,634),
       (267,122,871,630),(294,140,881,620),(314,153,884,620),
       (344,164,900,618),(371,161,912,627),(392,140,912,640),
       (409,105,887,676),(424,49,855,719),(430,17,819,744)]
loft([ring(0,763,z,w,y-763,763-r,24,.81) for z,w,y,r in skull],
     lambda j,i: shadow if j==10 else beard if j>=6 and i in (0,1,2,3,20,21,22,23) else fur)

# Each side of the mane forms a single ridged volume. The three planes
# turn back towards the nape and catch the light above each spike.
for side in (-1,1):
    edge=[(104,730,261),(138,674,292),(188,594,319),(159,628,340),
          (192,601,376),(155,649,381),(166,686,410),(112,734,404),
          (77,814,413),(66,861,368),(92,839,310)]
    fan([(side*x,y,z) for x,y,z in edge],(side*132,785,358),(side*78,600,353),
        [fur,fur,shadow,beard,beard,ochre,beard,beard,beard,beard,fur]+
        [fur,fur,shadow,fur,shadow,fur,shadow,fur,fur,fur,fur])

part("Head",2)
# The wide, slanting bridge projects forward between the eyes.
loft([ring(0,853,z,w,y-853,65,16,.85) for z,w,y in [
    (276,15,873),(293,24,884),(306,37,927),(327,57,940),
    (357,79,944),(374,91,946),(395,81,951),(410,68,931),(423,38,886),(427,16,860)]],
    lambda j,i:beard if j>=4 else fur)
part("Mask",2)
# Rounded-triangle snout with a raised rim. XZ boundary in front view.
pad=[(0,297),(14,301),(32,315),(48,336),(59,356),(62,374),(59,388),(52,398),(41,404),(26,405),(0,405)]
pad+= [(-x,z) for x,z in reversed(pad[1:-1])]
def muzzle_section(r,y,lift):
    return [(x*r,y-.00095*(z-350)**2+lift*(350-z),357+(z-357)*r) for x,z in pad]
loft([muzzle_section(.84,897,-.03),muzzle_section(1,947,.06),
      muzzle_section(.95,959,.04),muzzle_section(.84,968,.015)],
     lambda j,i:['af6244','df8a61','c37753'][j])
for side in (-1,1):
    recess=[(15,338),(19,337),(26,343),(33,354),(38,369),
            (38,379),(34,385),(27,387),(20,384),(17,379),(15,367)]
    loft([[(side*(25+(x-25)*r),y,363+(z-363)*r) for x,z in recess]
          for r,y in [(1.01,961),(.995,969),(.86,970)]],
          lambda j,i: '784029' if not j else '44281e')
    tube([(side*x,y,z) for x,y,z in [(55,892,378),(69,902,382),(81,910,379),
          (89,918,367),(94,922,350),(95,923,338)]],[14,19,18,15,8,1.8],ivory,8)
    # Brows wrap around the curved cheek. Front edge drops towards temple.
    brow=[(16,881,234),(52,878,240),(94,859,251),
          (113,847,292),(67,881,280),(19,892,267)]
    loft([[(side*x,y+dy,z+dz) for x,y,z in brow] for dy,dz in [(-69,4),(-1,5),(0,0)]],
         lambda j,i:'4d3021' if j==0 else 'bca58d')

part("Mask",3)
for side in (-1,1):
    rim=[(72,761,199),(104,734,172),(128,711,152),(148,704,192),
         (160,703,230),(146,712,255),(111,743,269),(85,767,248)]
    # Broad inner fold faces the cap, bevel of ear points outwards.
    fan([(side*x,y,z) for x,y,z in rim],(side*125,764,224),(side*122,669,224),
        ['905436','955539','bf7752','c87d56','cf855e','c47a52','8e5136','874629']+
        ['a36342','a36342','ae6c46','bd7951','bc794f','af6745','995638','995638'])

part("Body",4)
# Trouser seat, high ribbed turtleneck and the exposed centre of the jumper.
oval([(0,748,621,123,105),(0,746,657,154,125),(0,738,689,149,100),
      (0,736,705,101,82),(0,732,715,58,56)],pants,16,.67)
rows=[(384,72,808,684),(426,82,833,680),(462,89,851,671),(498,116,858,661),
      (538,133,878,645),(589,142,892,639),(615,143,895,639),
      (624,143,892,637),(661,145,891,637),(672,130,882,646)]
loft([ring(0,739,z,w,y-739,739-b,24,.8) for z,w,y,b in rows],
     lambda j,i: ('594a46' if j in [2,3,4,5] and i%2 else ['433731','4a403d','574b47','635451','675853','695955','382d28','65412a','33241e'][j]))
# Construct the front opening as a notch in each horizontal cross-section,
# leaving a connection behind the sweater and uninterrupted cloth on the back.
def b_coat_row(z,w,front,back,gap,tilt):
    row=[]
    for i in range(21):
        a=.28+(2*pi-.56)*i/20
        x=w*signed(sin(a),.86)
        y=745+(front-745 if cos(a)>0 else 745-back)*signed(cos(a),.82)
        row.append((x,y,z-tilt*(1-cos(a))*.5))
    x,y,h=row[0]
    row[0]=(gap,y,h)
    row[-1]=(-gap,y,h)
    return row+[(-gap+3,791,z),(gap-3,791,z)]
loft([b_coat_row(*q) for q in [(408,99,819,674,52,3),(437,130,848,657,61,5),
      (488,153,877,640,57,6),(530,159,898,628,46,10),
      (585,166,909,615,49,18),(650,173,911,607,57,27),
      (690,178,909,605,60,36)]],lambda j,i:cuff if i>=20 else coat)
# Deep leather collar, rolled down on each side.
loft([b_coat_row(*q) for q in [(397,98,829,677,58,6),(414,120,839,661,62,8),
      (443,139,852,662,67,15)]],'4a3021')
for side in (-1,1):
    slab([(side*x,y,z) for x,y,z in [(73,849,406),(130,811,421),(146,820,475),
                                      (78,856,459),(56,864,482)]],54,'593520')
    slab([(side*x,y,z) for x,y,z in [(78,875,449),(110,868,490),(45,898,533),
                                      (52,883,495)]],58,'866f37')

part("Body",5)
for side in (-1,1):
    part("Leg"+str(side),5)
    oval([(side*x,y,z,w,r) for x,y,z,w,r in [(72,742,660,74,110),(77,743,694,83,102),
          (78,744,724,80,89),(79,742,762,73,79),(77,736,783,63,71),
          (77,735,795,49,56),(77,736,805,47,55)]],pants,14,.76)
    oval([(side*77,736,z,w,r) for z,w,r in [(786,50,61),(791,53,63),(815,53,61),(818,50,59)]],
         lambda j,i:'362723' if j!=1 else '49362d',12,.71)
    part("Arm"+str(side),5)
    # Elliptical sleeves are perpendicular to the working arm axis.
    rows=[]
    for x,z,w,d in [(98,472,34,51),(124,478,46,72),(144,493,49,80),
                      (174,526,51,77),(198,566,46,67),(211,578,44,61),
                      (214,584,46,62),(231,612,43,57),(232,614,40,54)]:
        rows.append([(side*(x+w*.823*sin(a)),746+d*cos(a),z-w*.568*sin(a))
                     for a in [2*pi*i/12 for i in range(12)]])
    loft(rows,lambda j,i:coat if j<5 else cuff if j==6 else '49331e')
    oval([(side*x,y,z,w,d) for x,y,z,w,d in [(229,749,592,29,39),(237,754,613,33,46),
          (244,761,636,31,49),(248,766,656,28,48),(246,767,671,23,42)]],fur,12)
    # Three curled digits and a separate thumb.
    for i in range(3):
        y=737+i*30
        dz=(5,0,7)[i]
        tube([(side*x,y+dy,z-dz) for x,dy,z in [(254,0,644),(258,0,662),
              (254,3,680),(248,6,690),(243,8,695)]],[15,16,15,13,7],fur,7)
    tube([(side*x,y,z) for x,y,z in [(228,779,621),(219,790,642),
          (212,802,662),(211,806,673),(212,808,677)]],[14,15,13,10,5],fur,7)

for side in (-1,1):
    part("Leg"+str(side),6)
    oval([(side*x,y,z,w,d) for x,y,z,w,d in [(77,735,804,41,49),
          (80,736,829,46,52),(85,743,840,53,61),
          (94,759,850,63,81),(96,762,861,66,84),(96,764,878,66,84)]],
          lambda j,i:'6c4027' if j<2 else '895331' if i in (0,1,2,13,14,15) else '764428',16,.68)
    oval([(side*96,764,z,w,d) for z,w,d in [(869,67,84),(872,69,87),(889,69,87),(892,67,85)]],
          lambda j,i:'513120' if j else '382315',16,.49)

part("Mask",7)
# Eight-gore driver's flat cap, pinched at the front above the visor.
rows=[]
for z,w,y,f,bk,tip in [(259,96,741,98,101,33),(248,101,741,105,111,32),
        (239,109,738,124,114,29),(202,116,742,136,130,17),
        (180,102,741,132,107,5),(155,52,721,80,58,2),(137,6,721,6,7,0)]:
    rows.append([(x,d,h-tip*max(0,(d-y)/f)) for x,d,h in ring(0,y,z,w,f,bk,16,.86)])
loft(rows,lambda j,i:['25212a','312c34','393742','45434d','4d4a56','514e5a'][j])
rows=[]
for x in [-95,-84,-67,-43,-20,0,20,43,67,84,95]:
    a=abs(x)/95
    y=912-112*a**2
    h=212+19*a**1.55
    rows.append([(x,774,h-5),(x,y-8,h+3),(x,y,h+10),(x,y-4,h+18),(x,774,h+12)])
loft(rows,lambda j,i:'37333c' if i<2 else '211e25')

part("Body",8)
# Studs follow the local angle of the coat to keep their heads exposed.
def stud(x,y,z,r,tilt):
    loft([[(x+r*s*sin(a),y+t-r*s*tilt*sin(a),z+r*s*cos(a)) for a in [i*pi/4 for i in range(8)]]
          for t,s in [(-20,.92),(1,1),(3,.82)]],lambda j,i:brass if j==0 else 'df9d44')
for side in (-1,1):
    slab([(side*x,y,z) for x,y,z in [(76,893,532),(141,855,531),(173,835,632),
                                     (102,903,643),(90,906,639)]],43,'715e31')
    slab([(side*x,y,z) for x,y,z in [(76,907,531),(141,866,530),(156,856,564),
                                     (151,859,571),(88,909,572),(81,910,566)]],24,'88703a')
    stud(side*125,887,557,7.5,side*.6)
    stud(side*82,882,485,6.5,side*.33)
for x,y,z in [(-64,894,553),(-68,899,604),(-74,901,656)]:
    stud(x,y,z,9,-.25)
# Raised rectangular belt frame and inner leather inset.
slab([(-27,898,627),(27,898,627),(27,898,663),(-27,898,663)],14,'bc7931')
slab([(-17,900,635),(17,900,635),(17,900,655),(-17,900,655)],5,'70422a')
joints={'hips':(0,740,662),'neck':(0,751,414),'shoulder':(133,746,479),
        'elbow':(192,746,552),'wrist':(232,749,610),'hip':(77,737,670),
        'knee':(78,744,744),'ankle':(78,735,817)}
