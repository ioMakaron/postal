"""Bake new actions on a copy of the original rig. +Z up and -Y forward."""
import bpy as b,sys,json,math,os
from mathutils import Vector as V,Quaternion as Q,Matrix
from pathlib import Path
D=Path(__file__).resolve().parent
who,mode=sys.argv[-2:]
cat=who=='cat'
b.ops.wm.open_mainfile(filepath=str(D.parent/('feline' if cat else 'redfox')/'stage9.blend'))
b.context.preferences.filepaths.save_version=0
sc=b.context.scene
sc.render.fps=60
rig=b.data.objects['CourierRig']
b.context.view_layer.objects.active=rig
rig.select_set(True)
b.ops.object.mode_set(mode='EDIT')
bones=rig.data.edit_bones
def joint(k,parent,head,tail):
    p=bones.new(k);p.head=head;p.tail=tail;p.parent=bones[parent];p.align_roll(V((0,1,0)))
joint('Chest','Body',(0,0,.675),(0,0,1.107))
for k in ['Head','Arm1','Arm-1']:bones[k].parent=bones['Chest']
for i in (-1,1):joint('Ear'+str(i),'Head',(i*.29,.10,1.493),(i*.425,.22,1.94 if not cat else 1.84))
joint('Brush','Tail',(-.36,.39,.48) if cat else (-.03,.35,.52),(-.55,.48,.85) if cat else (-.016,.56,.88))
b.ops.object.mode_set(mode='OBJECT')
def clamp(x):return min(1,max(0,x))
def smooth(x):x=clamp(x);return x*x*(3-2*x)
def skin(name,src,dst,fn):
    ob=b.data.objects['Mesh_'+name]
    g=ob.vertex_groups.new(name=dst)
    for v in ob.data.vertices:
        w=clamp(fn(ob.matrix_world@v.co,v.index))
        if w>0:
            g.add([v.index],w,'REPLACE')
            ob.vertex_groups[src].add([v.index],1-w,'REPLACE')
skin('Body','Body','Chest',lambda p,i:smooth((p.z-.631)/.255))
skin('Tail','Tail','Brush',lambda p,i:smooth(((-p.x if cat else p.y)-.275)/.221))
head=b.data.objects['Mesh_Head']
# Ear shells are disconnected from the cheek and cap. Follow mesh connectivity.
adj=[[] for _ in head.data.vertices]
for edge in head.data.edges:
    a,z=edge.vertices;adj[a].append(z);adj[z].append(a)
for i in (-1,1):
    seed=max(range(len(adj)),key=lambda k:(head.matrix_world@head.data.vertices[k].co).z if head.data.vertices[k].co.x*i>0 else -99)
    ear=set();queue=[seed]
    while queue:
        j=queue.pop()
        if j in ear:continue
        ear.add(j);queue.extend(adj[j])
    assert len(ear)==38,len(ear)
    skin('Head','Head','Ear'+str(i),lambda p,k:smooth((p.z-1.43)/.24) if k in ear else 0)
for ob in sc.objects:
    if ob.type=='MESH':assert all(abs(sum(g.weight for g in v.groups)-1)<.0001 for v in ob.data.vertices)
bones=rig.data.bones
rest={p.name:p.head_local.copy() for p in bones}
orient={p.name:p.matrix_local.to_quaternion() for p in bones}
def X(a):return Q((1,0,0),math.radians(a))
def Y(a):return Q((0,1,0),math.radians(a))
def Z(a):return Q((0,0,1),math.radians(a))
def spline(t,keys):
    # cubic Hermite timing, zero tangent at extremes
    if t<=keys[0][0]:return keys[0][1]
    if t>=keys[-1][0]:return keys[-1][1]
    def slope(i):
        if i==0 or i==len(keys)-1:return 0
        a,c,d=keys[i-1:i+2]
        if (c[1]-a[1])*(d[1]-c[1])<=0:return 0
        return (d[1]-a[1])/(d[0]-a[0])
    for i in range(len(keys)-1):
        a,x=keys[i];b_,y=keys[i+1]
        if a<=t<=b_:
            f=(t-a)/(b_-a)
            return x+(y-x)*smooth(f)+(b_-a)*f*(1-f)*((1-f)*slope(i)-f*slope(i+1))
def cyclic(t,values):
    n=len(values)
    return spline(t%1,[(i/n,values[i%n]) for i in range(-1,n+2)])
def aim(name,v):
    return (bones[name].tail_local-rest[name]).rotation_difference(v)
def solve(a,b_,end,origin,target,pole):
    l=(rest[b_]-rest[a]).length;r=(rest[end]-rest[b_]).length
    d=target-origin;dist=min(l+r-.00004,max(abs(l-r)+.0001,d.length))
    d.normalize()
    k=(dist*dist+l*l-r*r)/(2*dist)
    mid=d*k+(pole-d*d.dot(pole)).normalized()*math.sqrt(max(0,l*l-k*k))
    return aim(a,mid),aim(b_,d*dist-mid)
def gait(t,cycle,contact,lift):
    # Heel strike, flat contact, toe roll then folded recovery and reach.
    if not cycle:return V(),0
    lead=cycle*contact*.50
    if t<=contact:
        u=t/contact
        pitch=-6*(1-smooth(u/.15))+13*smooth((u-.78)/.22)
        travel=lead-cycle*t
        h=0
    else:
        u=(t-contact)/(1-contact)
        pitch=spline(u,[(0,13),(.23,25),(.52,7),(.82,-11),(1,-6)])
        h=spline(u,[(0,0),(.24,lift*.45),(.51,lift),(.83,.035),(1,0)])
        travel=lead*spline(u,[(0,-1),(.13,-1.09),(.47,-.11),(.85,1.075),(1,1)])
    # rotate around contact edge, not around ankle
    pivot=V((0,-.255 if pitch>=0 else .11,-rest['Boot1'].z))
    return V((0,-travel,h))+pivot-X(pitch)@pivot,pitch
spec={'Walk':(32,1.06666667,.51,.093),'Haul':(36,.92,.545,.079)}
def pose(clip,t):
    loaded=clip in ['Haul','Together','Burden']
    running=clip in ['Run','Sprint','Carry']
    sprint=clip=='Sprint'
    still=clip not in ['Walk','Run','Sprint','Haul','Carry','Together']
    n,cycle,contact,lift=spec[clip]
    drift=cyclic(t,[0,.58,1,.73,0,-.59,-1,-.73])
    twist=cyclic(t,[1,.72,.04,-.74,-1,-.68,-.02,.73])
    bounce=cyclic(t*2,[0,-.013,-.014,.004,.024,.033,.026,.016])
    root=V((drift*(.043 if loaded else .033),.022 if loaded else 0,-.096+bounce-(.015 if loaded else 0)))
    if running:
        bounce=cyclic(t*2,[0,-.034,-.061,-.043,.015,.066,.093,.06])
        if sprint:bounce=cyclic(t*2,[0,-.054,-.072,-.01,.085,.132,.122,.075])
        root=V((drift*.021,0,-.097+bounce))
    hip=Z((-10 if not loaded else -7)*twist)@Y(drift*3)
    chest=X((18 if loaded else 6)-bounce*57)@Z(twist*(5 if loaded else 10))@Y(drift*-3)
    head=X(4 if loaded else 1)@Z(2*twist)@Y(-drift)
    if running:
        chest=X((23 if sprint else 14)-bounce*45)@Z(16*twist)@Y(-drift*4)
        head=X(6 if sprint else 3)@Z(twist*3)
    if still:
        root,hip,chest,head=body_pose(clip,t)
    rot={'Body':hip,'Chest':chest,'Head':head}
    torso=rest['Body']+root+hip@(rest['Chest']-rest['Body'])
    for i in (-1,1):
        s=str(i);u=(t+(0 if i==1 else .5))%1
        offset,pitch=gait(u,cycle,contact,lift)
        if still:offset,pitch=stance(clip,t,i)
        target=rest['Boot'+s]+offset+V((0,.018 if loaded else 0,0))
        if clip=='Burden':target.y-=.018
        origin=rest['Body']+root+hip@(rest['Leg'+s]-rest['Body'])
        rot['Leg'+s],rot['Shin'+s]=solve('Leg'+s,'Shin'+s,'Boot'+s,origin,target,V((i*.10,-1,0)))
        rot['Boot'+s]=X(pitch)
        wave=cyclic(u-.033,[1,.7,.08,-.75,-1,-.78,-.12,.64])
        swing=wave*(14 if loaded else 31)
        rot['Arm'+s]=X(swing+(7 if loaded else 0))@Y(26*i)
        rot['Forearm'+s]=X(swing-19-(11 if loaded else 0))@Y(30*i)
        rot['Hand'+s]=X(swing-15)@Y(28*i)
        if running:
            rot['Arm'+s]=X(25+wave*(63 if sprint else 53))@Y(27*i)
            rot['Forearm'+s]=X(-45+wave*48)@Y(29*i)
            rot['Hand'+s]=X(-47+wave*44)@Y(28*i)
        if still or clip in ['Carry','Together']:
            arms(rot,i,clip,t,torso,chest)
    rot['Tail']=Z((26 if not cat else -6)-cyclic(t-.12,[8,0,-8,0]))@X(cyclic(t*2-.1,[-6,-2,7,4]))
    rot['Brush']=rot['Tail']@Z(cyclic(t-.22,[5,0,-5,0]))@X(cyclic(t*2-.24,[-5,2,6,0]))
    for i in (-1,1):rot['Ear'+str(i)]=rot['Head']@X(cyclic(t*2-.14,[4,0,-5,0]))@Y(i*cyclic(t*2-.1,[-3,1,3,0]))
    if loaded:
        rot['Tail']=Z(49 if not cat else -8)@X(-12+cyclic(t*2,[-2,0,3,0]))
        rot['Brush']=rot['Tail']@X(cyclic(t*2-.14,[-3,0,2,0]))
    if still:secondary(rot,clip,t)
    return root,rot
if mode not in ('pilot','block'):exec((D/'poses.py').read_text())
if mode=='full':exec((D/'face.py').read_text())
exec((D/'actions.py').read_text())