import bpy as b,bmesh,math,sys
from math import sin,cos,pi
from mathutils import Vector
from pathlib import Path
root=Path(__file__).resolve().parent/'redfox'
cat='cat' in sys.argv
if cat:root=root.parent/'feline'
root.mkdir(exist_ok=True)
stage=int(sys.argv[-1])
b.ops.wm.read_factory_settings(use_empty=True)
b.context.preferences.filepaths.save_version=0
scene=b.context.scene
col=b.data.collections.new('ASSET')
scene.collection.children.link(col)
# Front pixels x relative to 292. Depth from profile facing screen right, z from top.
def xyz(p):return Vector((p[0],790-p[1],893-p[2]))/383
piv={'Head':(0,792,463),'Body':(0,790,657),'Tail':(0,751,664)}
for s in [-1,1]:
    piv['Leg'+str(s)]=(s*51,792,655)
    piv['Arm'+str(s)]=(s*67,787,515)
mats={}
meshes={}
fur='ed6225'; rust='b7441c'; ivory='ffdb9d'; peach='df9c65'
coal='281c21'; navy='2a3348'; blue='202638'; amber='ffae18'; leather='603928'; sole='392524'
part='Head'
def patch(points,faces,colors):
    bm,palette=meshes.setdefault(part,(bmesh.new(),[]))
    vs=[bm.verts.new(xyz(p)-xyz(piv[part])) for p in points]
    for i,face in enumerate(faces):
        c=colors if isinstance(colors,str) else colors[i]
        if c not in palette:palette.append(c)
        f=bm.faces.new([vs[j] for j in face])
        f.material_index=palette.index(c)
def loft(rows,color):
    n=len(rows[0])
    faces=[list(reversed(range(n)))]
    cs=[color if isinstance(color,str) else color(0,0)]
    for j in range(len(rows)-1):
        for i in range(n):
            a=j*n+i;d=j*n+(i+1)%n
            faces.append([a,d,d+n,a+n])
            cs.append(color if isinstance(color,str) else color(j,i))
    faces.append(list(range(n*(len(rows)-1),n*len(rows))))
    patch(sum(rows,[]),faces,cs+[cs[-1]])
def signed(x,e):return math.copysign(abs(x)**e,x)
def ring(x,y,z,w,front,back,n=16,e=1):
    return [(x+w*signed(sin(a),e),y+(front if cos(a)>0 else back)*signed(cos(a),e),z) for a in [i*2*pi/n for i in range(n)]]
def oval(rows,c,n=16,e=1):
    loft([ring(x,y,z,w,r,r,n,e) for x,y,z,w,r in rows],c)
def fan(edge,front,back,c):
    n=len(edge)
    patch(edge+[front,back],[[i,(i+1)%n,n] for i in range(n)]+[[(i+1)%n,i,n+1] for i in range(n)],c)
def slab(edge,thick,c):
    loft([edge,[(x,y-thick,z) for x,y,z in edge]],c)
def tube(points,radii,c,n=8):
    pts=list(map(Vector,points))
    rows=[]
    u=Vector((1,0,0))
    for i,p in enumerate(pts):
        axis=(pts[min(i+1,len(pts)-1)]-pts[max(0,i-1)]).normalized()
        if abs(axis.dot(u))>.98:u=Vector((0,1,0))
        v=axis.cross(u).normalized()
        u=v.cross(axis).normalized()
        rows.append([tuple(p+radii[i]*(u*cos(j*2*pi/n)+v*sin(j*2*pi/n))) for j in range(n)])
    loft(rows,c)
# section = image row, half breadth, front and rear profile
sections=[(249,51,831,725),(272,79,852,707),(296,103,870,692),(320,120,882,679),(350,141,893,665),(371,157,899,656),(388,162,895,654),(408,138,846,666),(433,102,810,688),(450,62,782,715),(454,31,773,757)]
def face(x,z):
    for (h,w,y,_),(h2,w2,y2,_) in zip(sections,sections[1:]):
        if h<=z<=h2:
            f=(z-h)/(h2-h)
            return -42*(abs(x)/(w+(w2-w)*f))**4+763+(y+(y2-y)*f-763)*max(0,1-(abs(x)/(w+(w2-w)*f))**2.3)**(1/2.3)
    return 790
loft([[(xx,yy-42*(xx/w)**4,zz) for xx,yy,zz in ring(0,763,z,w,y-763,763-back,32,2/2.3)] for z,w,y,back in sections],fur)
for s in [-1,1]:
    # angular double cheek, continuous rear ridge
    edge=[(s*x,y,z) for x,y,z in [(91,728,316),(143,711,350),(201,613,370),(154,661,401),(185,620,420),(112,685,440),(115,671,451),(48,741,453),(57,846,414),(128,822,368)]]
    fan(edge,(s*128,754,389),(s*102,660,401),[fur,fur,fur,rust,rust,rust,rust,fur,fur,fur]+[fur]*10)
# sculpted jaw tapers from wide whisker pads to the tip of the muzzle
jaw=[(374,126,899,771),(382,138,915,751),(390,129,935,738),(405,148,928,720),(421,168,917,706),(437,114,895,738),(451,126,862,732),(462,23,813,763)]
rows=[]
for j,(z,w,y,back) in enumerate(jaw):
    rows.append([(x,dep,h+max(0,1-abs(x/w)**2)*[14,10,6,5,5,5,3,0][j]) for x,dep,h in ring(0,787,z,w,y-787,787-back,24,1.2)])
loft(rows,lambda j,i:ivory if j<5 else peach)
oval([(0,891,368,9,8),(0,897,376,23,22),(0,901,385,26,29),(0,902,393,20,26)],fur,12)
fan([(-53,652,371),(0,643,340),(53,652,371),(0,643,419)],(0,692,382),(0,631,380),fur)
for no in range(2,min(stage,8)+1):
    exec((root.parent/('step%d.py'%no)).read_text())
if cat:exec((root.parent/'feline.py').read_text())
for key,(bm,palette) in meshes.items():
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if stage<9:bmesh.ops.triangulate(bm,faces=list(bm.faces))
    m=b.data.meshes.new(key)
    bm.to_mesh(m);bm.free()
    for c in palette:
        if c not in mats:
            mat=b.data.materials.new(c)
            mat.use_nodes=True
            rgb=[(v/255)**2.2 for v in bytes.fromhex(c)]+[1]
            mat.diffuse_color=rgb
            p=mat.node_tree.nodes.get('Principled BSDF')
            p.inputs['Base Color'].default_value=rgb
            p.inputs['Roughness'].default_value=.8
            p.inputs['Specular IOR Level'].default_value=.2
            mats[c]=mat
        m.materials.append(mats[c])
    ob=b.data.objects.new(key,m);col.objects.link(ob)
    ob.location=xyz(piv[key])
if stage==9:exec((root.parent/'rig.py').read_text())
b.context.view_layer.update()
print('TRIS',sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in col.objects if o.type=='MESH'))
b.ops.wm.save_as_mainfile(filepath=str(root/('stage%d.blend'%stage)))
exec((root.parent/'views.py').read_text())