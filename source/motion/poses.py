# Non-cyclic actions use normalized time. Keyed channels: hip height,
# hip retreat, chest and head pitch, pelvis side shift, roll, yaw.
spec.update(Run=(24,1.62,.314,.16),Sprint=(18,2.16,.24,.19),Carry=(26,1.18,.415,.127),Together=(36,.88,.555,.072))
for clip,n in dict(Idle=180,Burden=144,Hold=120,Air=42,Land=19,Take=25,Place=24,Toss=23,BraceL=32,BraceR=32,Tumble=93,Mount=34,Ride=100,Passenger=100,Sidecar=100,Exit=28,Rescue=90).items():spec[clip]=(n,0,0,0)
neutral=(.586,0,3,0,0,0,0)
seat=(.018,0,26,5,0,0,0)
keyframes={
'Air':[(0,.566,0,12,-3,0,0,0),(.18,.59,0,5,-9,0,0,-6),(.46,.54,.01,17,-3,0,0,8),(.73,.53,0,25,9,0,0,3),(1,.557,0,14,7,0,0,0)],
'Land':[(0,.547,0,16,5,0,0,0),(.22,.393,.088,43,24,.015,-2,-4),(.41,.422,.07,39,20,.009,-2,0),(.82,.597,0,4,-4,0,0,0),(1,*neutral)],
'Take':[(0,*neutral),(.12,.462,.044,32,21,0,0,0),(.23,.468,.035,24,14,0,0,0),(.55,.549,.01,12,0,0,0,0),(.88,.57,0,13,4,0,0,0),(1,.565,0,16,7,0,0,0)],
'Place':[(0,.565,0,16,7,0,0,0),(.42,.436,.069,49,26,0,0,0),(.58,.427,.063,56,38,0,0,0),(1,*neutral)],
'Toss':[(0,.55,.03,12,3,0,0,0),(.2,.48,.08,-9,-6,.034,2,-22),(.44,.575,-.05,35,11,-.03,-5,18),(.63,.529,-.046,42,19,-.02,-3,13),(1,*neutral)],
'Mount':[(0,*neutral),(.27,.491,0,31,17,.11,13,25),(.55,.365,0,45,9,.135,14,9),(.89,-.013,0,30,7,0,0,0),(1,*seat)],
'Tumble':[(0,.54,0,18,0,0,0,0),(.11,.432,.04,37,20,.085,21,6),(.24,.236,.018,55,42,.196,56,17),(.33,.142,0,75,76,.22,84,3),(.39,.174,0,68,69,.185,79,1),(.48,.143,0,73,74,.2,84,0),(.57,.147,0,72,63,.18,83,2),(.7,.216,.015,62,42,.106,46,4),(.84,.359,.044,53,28,.045,12,-5),(.955,.594,-.01,7,-6,0,0,0),(1,*neutral)]}
def curve(k,t,index):
    return spline(t,[(v[0],v[index]) for v in keyframes[k]])
def body_pose(k,t):
    breath=cyclic(t,[0,.47,1,.69,.13,-.31,-.45,-.33])
    shift=cyclic(t,[0,.47,1,.89,.3,-.52,-.8,-.55])
    height,back,tilt,nod,x,roll,yaw=neutral
    if k in ['Idle','Burden','Hold']:
        height=(.546 if k=='Burden' else .562 if k=='Hold' else .586)+.008*breath
        back=.028 if k=='Burden' else 0
        tilt={'Burden':20,'Hold':16,'Idle':3}[k]+1.6*breath
        nod=(7 if k!='Idle' else 0)+cyclic(t-.09,[0,2,0,-1.3])
        x=.028*shift;roll=-1.7*shift
        yaw=3*shift
    elif k.startswith('Brace'):
        sign=1 if k=='BraceR' else -1
        sway=spline(t,[(0,0),(.29,1),(.74,.6),(1,.72)])*sign
        height=.546-.068*abs(sway);roll=27*sway;tilt=15;nod=6;x=.096*sway
    elif k in ['Ride','Sidecar','Passenger']:
        height=.012+.005*breath
        tilt={'Ride':26,'Sidecar':-4,'Passenger':9}[k]+1.25*breath
        nod=4+breath;roll=shift*1.4
    elif k=='Rescue':
        height=.08;tilt=7;roll=65;nod=10
    else:
        if k=='Exit':k='Mount';t=1-t
        height,back,tilt,nod,x,roll,yaw=[curve(k,t,j) for j in range(1,8)]
    hip=Z(-yaw*.3)@Y(roll*.46)
    chest=Y(roll)@X(tilt)@Z(yaw)
    gaze=cyclic(t,[0,-3,-5,-3,1,12,10,2]) if k=='Idle' else yaw*.4
    head=Y(roll*.63)@X(nod)@Z(gaze)
    return V((x,back,height-rest['Body'].z)),hip,chest,head
def stance(k,t,i):
    if k=='Air':
        h=spline(t,[(0,.01),(.2,.115),(.46,.241),(.79,.145),(1,.005)])
        return V((i*.034*h,-i*h*.6,h)),h*(117-i*62)
    if k.startswith('Brace'):
        sign=1 if k=='BraceR' else -1
        return (V((i*.165*smooth(t/.55),-.044,spline(t,[(0,0),(.27,.095),(.55,0),(1,0)]))),0) if sign==i else (V(),0)
    if k in ['Mount','Exit','Ride','Sidecar','Passenger']:
        u=t if k=='Mount' else 1-t if k=='Exit' else 1
        f=smooth((u-.22)/.66)
        lift=spline(u,[(0,0),(.27,0),(.49,.23 if i==1 else .04),(.82,0),(1,0)])
        return V((i*(.132*f+lift),(-.25 if k=='Sidecar' else -.12)*f,-.484*f+lift)),f*7
    if k=='Rescue':return V((.18,-.18*i,-.20)),26
    if k=='Tumble':
        f=spline(t,[(0,0),(.15,.25),(.32,1),(.61,.93),(.8,.14),(1,0)])
        return V((-.13*f,(.27+i*.108)*f,-.116*f)),f*47
    return V(),0
def arms(rot,i,k,t,torso,chest):
    s=str(i)
    swing,spread,bend=5,19,19
    if k in ['Hold','Carry','Together','Take','Place','Toss','Ride','Passenger','Sidecar','Mount','Exit']:
        u=t if k not in ['Exit','Place'] else 1-t
        reach=1
        if k in ['Take','Place','Mount','Exit']:reach=smooth(u/.46)
        if k=='Toss':reach=spline(t,[(0,.72),(.22,.26),(.46,1),(.7,.7),(1,0)])
        a=torso+chest@(rest['Arm'+s]-rest['Chest'])
        wrist=a+V((i*.089,.04,-.246))
        end=V((.234*i,-.381,.90))
        if k in ['Take','Place']:end.z-=.54*spline(u,[(0,0),(.48,1),(.61,1),(1,0)])
        if k in ['Mount','Exit','Ride']:end=V((i*.347,-.377,.218))
        if k=='Passenger':end=V((i*.215,-.245,.167))
        if k=='Sidecar':end=V((i*.341,-.073,.128))
        if k=='Toss':end.z+=.34*spline(t,[(0,0),(.47,1),(1,0)])
        rot['Arm'+s],rot['Forearm'+s]=solve('Arm'+s,'Forearm'+s,'Hand'+s,a,wrist.lerp(end,reach),V((i*.77,.31,-1)))
        rot['Hand'+s]=X(-15-73*reach)@Y(i*33)
        return
    if k=='Idle':swing+=cyclic(t+i*.08,[-4,-1,2,1])
    if k=='Burden':swing=21;spread=13;bend=38
    if k in ['Air','Land']:
        u=t if k=='Air' else 1-t
        spread=-38*spline(u,[(0,.05),(.4,1),(1,.6)])
        swing=-16+i*46*(1-u);bend=22
    if k.startswith('Brace'):
        sign=1 if k=='BraceR' else -1
        spread=20-(81 if i!=sign else 55)*smooth(t/.24)
        swing=-18+24*i*sign;bend=19
    if k=='Tumble':
        spread=spline(t,[(0,11),(.19,-48),(.36,-4),(.65,-16),(.78,11),(1,19)])
        swing=spline(t,[(0,0),(.22,-55),(.42,-27),(.6,-20),(.76,-52),(1,5)])
        bend=34
    rot['Arm'+s]=X(swing)@Y(spread*i)
    rot['Forearm'+s]=X(swing-bend)@Y((spread+10)*i)
    rot['Hand'+s]=X(swing-bend*.62)@Y((spread+12)*i)
def secondary(rot,k,t):
    # Delayed recovery on the tip and ears. Negative lift keeps the brush under the pack.
    tail=cyclic(t,[0,8,4,-4,-7,-4])
    lift=cyclic(t-.06,[-2,4,1,-3])
    if k in ['Air','Land','Tumble','Place','Take','Toss']:
        lift=spline(t,[(0,0),(.26,21),(.53,-19),(.83,7),(1,0)])
    if k in ['Mount','Passenger','Ride','Exit','Sidecar']:lift=32
    if k=='Tumble':lift=25
    if k=='Burden':lift=-10
    rot['Tail']=Z((-8 if cat else 32)+tail)@X(lift)
    rot['Brush']=rot['Tail']@Z(cyclic(t-.12,[0,6,-2,-8]))@X(cyclic(t-.15,[6,-2,-7,3]))
    for i in [-1,1]:
        ear=spline(t,[(0,0),(.55,0),(.58,-13),(.62,5),(.66,-2),(.70,0),(1,0)]) if k=='Idle' and i==1 else -lift*.31
        rot['Ear'+str(i)]=rot['Head']@X(ear)@Y(i*cyclic(t,[-1,2,-2,1]))