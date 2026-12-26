"""Blender 5.3.1: blender -b --factory-startup --python-exit-code 1 -P build.py -- borya static|rig"""
import bpy as b, bmesh, math, sys, json, os, struct, zlib
import numpy as np
from math import sin,cos,pi
from mathutils import Vector
from pathlib import Path
from collections import Counter,defaultdict
HERE=Path(__file__).resolve().parent
name,mode=sys.argv[-2:]
# Pixel origin, profile centre, ground, top, height in metres, face projection depth.
cx,cy,ground,top,height,depth={
    'borya':(290,734,892,136,1.82,748),
    'semyonych':(286,683,892,127,1.73,795),
    'zina':(287,744,913,78,1.68,750)}[name]
unit=height/(ground-top)
def xyz(p):return Vector((p[0],cy-p[1],ground-p[2]))*unit
def pixel(p):return p.x/unit,cy-p.y/unit,ground-p.z/unit
out=HERE/name;out.mkdir(exist_ok=True)
game=Path(os.environ.get('POSTAL_MODELS',str(HERE.parents[2]/'characters'/'chapter00')))
game.mkdir(exist_ok=True,parents=True)
b.ops.wm.read_factory_settings(use_empty=True)
b.context.preferences.filepaths.save_version=0
b.context.preferences.filepaths.file_preview_type="NONE"
scene=b.context.scene
shapes=[]
def part(key,stage):
    global group,level
    group=key;level=stage
def patch(points,faces,colors):
    shapes.append((group,level,list(points),list(faces),[colors]*len(faces) if isinstance(colors,str) else list(colors)))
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

def save(filename):
    b.ops.wm.save_as_mainfile(filepath=str(out/(filename+'.blend')),compress=True,check_existing=False)
def mesh_stats(ob):
    bm=bmesh.new();bm.from_mesh(ob.data)
    pending=set(bm.verts);counts=[]
    while pending:
        q=[pending.pop()];n=0
        while q:
            v=q.pop();n+=1
            for e in v.link_edges:
                v2=e.other_vert(v)
                if v2 in pending:pending.remove(v2);q.append(v2)
        counts.append(n)
    result=dict(vertices=len(bm.verts),triangles=sum(len(f.verts)-2 for f in bm.faces),shells=sorted(counts,reverse=True),nonmanifold=sum(not e.is_manifold for e in bm.edges),degenerate=sum(f.calc_area()<1e-12 for f in bm.faces))
    bm.free();return result
def make_piece(index,info):
    key,stage,points,faces,colors=info
    bm=bmesh.new()
    vs=[bm.verts.new(xyz(p)) for p in points]
    assert len(colors)==len(faces),(index,key,len(colors),len(faces))
    for idx,face in enumerate(faces):
        f=bm.faces.new([vs[j] for j in face]);f.material_index=ids[(key,colors[idx])]
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=0.000001)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if bm.calc_volume(signed=True)<0:bmesh.ops.reverse_faces(bm,faces=list(bm.faces))
    if any(not e.is_manifold for e in bm.edges):print('OPEN',key,index)
    m=b.data.meshes.new(key+str(index))
    bm.to_mesh(m);bm.free()
    ob=b.data.objects.new('%02d_%s_%03d'%(stage,key,index),m)
    scene.collection.objects.link(ob)
    for mat in mats:m.materials.append(mat)
    return ob

def merge(a,z):
    mod=a.modifiers.new('Join contours','BOOLEAN')
    mod.operation='UNION';mod.solver='MANIFOLD';mod.material_mode='INDEX';mod.object=z
    b.context.view_layer.objects.active=a
    n=len(a.data.vertices)
    b.ops.object.modifier_apply(modifier=mod.name)
    if not a.data.vertices:raise RuntimeError('empty union '+z.name)
    b.data.objects.remove(z,do_unlink=True)
    return a

def build():
    global ids,mats
    ids={};mats=[]
    for key,stage,pts,fs,cols in shapes:
        for col in cols:
            if (key,col) not in ids:
                ids[key,col]=len(ids)
                mat=b.data.materials.new(key+'_'+col)
                mat.diffuse_color=tuple((v/255)**2.2 for v in bytes.fromhex(col))+(1,)
                mats.append(mat)
    objects=[];stats=Counter()
    for stage in range(1,9):
        for i,sh in enumerate(shapes):
            if sh[1]!=stage:continue
            ob=make_piece(i,sh);objects.append((sh[0],ob))
            stats[sh[0]]+=len(ob.data.polygons)
        if mode=='static' and stage<8:save('stage%d'%stage)
    print('BUDGET',stats)
    b.context.view_layer.update()
    # Union adjacent solids inside their anatomical regions before joining the skin.
    whole={}
    for key,ob in objects:
        if key in whole:merge(whole[key],ob)
        else:whole[key]=ob
    result=whole.pop('Body')
    for key in sorted(whole,key=lambda k:k=='Mask'):merge(result,whole[key])
    result.name=name.capitalize()
    m=result.data
    bm=bmesh.new();bm.from_mesh(m)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000008)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(m);bm.free();m.update()
    labels=list(ids)
    attrs=[labels[f.material_index] for f in m.polygons]
    zone=m.attributes.new('Part','INT','FACE')
    keys=sorted(whole)+['Body']
    result['parts']=keys
    for i,(key,color) in enumerate(attrs):zone.data[i].value=keys.index(key)
    result['joints']=json.dumps(joints)
    report=mesh_stats(result)
    report['parts']=dict(Counter(k for k,col in attrs))
    report['height_m']=round(result.dimensions.z,4)
    print('GEOMETRY',report)
    paint(result,attrs)
    (out/'audit.json').write_text(json.dumps(report,indent=2))
    b.context.view_layer.objects.active=result
    result.select_set(True)
    for block in (b.data.meshes,b.data.materials):
        for item in list(block):
            if not item.users:block.remove(item)
    return result

def png(path,rgb):
    h,w=rgb.shape[:2]
    def chunk(code,data):
        return struct.pack('>I',len(data))+code+data+struct.pack('>I',zlib.crc32(code+data))
    raw=b''.join(b'\0'+row.tobytes() for row in rgb)
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>2I5B',w,h,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(raw,9))+chunk(b'IEND',b''))

def expression():
    z,x=np.mgrid[0:448,0:512]/2
    z+=208;x=np.abs(x-128)
    rgba=np.zeros((448,512,4),np.uint8)
    def fill(mask,c):rgba[mask]=[*bytes.fromhex(c),255]
    ink='2c1d20'
    if name=='borya':
        t=(x-28)/70
        upper=275+15*t
        lower=285+8*t+31*np.sqrt(np.maximum(0,1-(t*2-1)**2))
        iris=49;pupil=287;rx=11;ry=18
    elif name=='semyonych':
        t=(x-26)/75
        upper=256-19*t
        lower=260-19*t+38*np.sqrt(np.maximum(0,1-(t*2-1)**2))
        iris=48;pupil=262;rx=10;ry=19
    else:
        t=(x-17)/79
        upper=333-21*t-51*np.maximum(0,np.sin(t*pi))**.76
        lower=333-21*t+12*np.sin(t*pi)
        iris=33;pupil=308;rx=15;ry=32
        fill((x>=88)&(x<98)&(z>307)&(z<312+(102-x)*.35),ink)
    eye=(t>0)&(t<1)&(z>=upper)&(z<=lower)
    fill(eye,ink)
    inside=eye&(t>.035)&(t<.966)&(z>upper+5)&(z<lower-2)
    fill(inside,'ffdb9c' if name!='zina' else 'ffdfad')
    fill(inside&(((x-iris)/rx)**2+((z-pupil)/ry)**2<1),ink)
    if name=='zina':
        lip=349+7*np.sin(x/27*pi)
        opened=(x<27)&(z>lip-2)&(z<395-45*(x/27)**2)
        fill(opened,'52251f')
        fill(opened&(z>380+(x/5)**2),'b75643')
        fill(opened&(x<10)&(z<367-x**2*.025),'fff6dd')
        fill((x<1.1)&(z>=342)&(z<=350),ink)
    elif name=='borya':fill((x<86)&(np.abs(z-(404-.0048*x*x))<1.65),'512d23')
    else:fill((x<40)&(np.abs(z-(345-.004*x*x))<1.3),'58372a')
    return rgba

def paint(ob,attrs):
    m=ob.data
    face=expression()
    tiles={}
    colors=sorted(set(c for k,c in attrs))
    mapping=[]
    for f,(k,c) in zip(m.polygons,attrs):
        pts=[pixel(m.vertices[j].co) for j in f.vertices]
        x,y,z=pixel(f.center)
        show=k=='Head' and y>depth and f.normal.y<.08 and min(a for a,_,_ in pts)<114 and max(a for a,_,_ in pts)>-114 and min(h for _,_,h in pts)<412 and max(h for _,_,h in pts)>221
        if show:tiles.setdefault(c,len(tiles))
        mapping.append((pts,show,c))
    print('ATLAS',tiles)
    dim=1024 if len(tiles)<=4 else 2048
    assert len(tiles)<=16
    rgb=np.full((dim,dim,3),32,np.uint8)
    def tile(i):return (i%(dim//512))*512,(i//(dim//512))*448
    for c,i in tiles.items():
        x,y=tile(i)
        rgb[y:y+448,x:x+512]=np.where(face[:,:,3:]>0,face[:,:,:3],np.array(list(bytes.fromhex(c)),np.uint8))
    def chip(c):
        i=colors.index(c)
        return (i%32)*32,dim-32*(1+i//32)
    for c in colors:
        x,y=chip(c)
        rgb[y:y+32,x:x+32]=list(bytes.fromhex(c))
    path=out/'atlas.png';png(path,rgb)
    uv=m.uv_layers.new(name='Palette')
    uv2=m.uv_layers.new(name='Expression')
    for f,(pts,show,c) in zip(m.polygons,mapping):
        for j,(li,(x,y,z)) in enumerate(zip(f.loop_indices,pts)):
            if show:
                a,d=tile(tiles[c])
                u=min(506,max(6,2*(x+128)))
                v=min(442,max(6,2*(z-208)))
                a+=u;d+=v
                uv2.data[li].uv=(u/512,1-v/448)
            else:
                a,d=chip(c)
                a+=12+(j==1)*8;d+=12+(j==2)*8
                uv2.data[li].uv=(0,0)
            uv.data[li].uv=(a/dim,1-d/dim)
    m.uv_layers.active_index=0
    uv.active_render=True
    m.materials.clear()
    mat=b.data.materials.new(name+'_palette')
    mat.use_nodes=True
    tex=mat.node_tree.nodes.new('ShaderNodeTexImage')
    tex.location=(-580,280)
    tex.image=b.data.images.load(str(path));tex.image.pack()
    bsdf=mat.node_tree.nodes.get('Principled BSDF')
    mat.node_tree.links.new(tex.outputs[0],bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value=.87
    bsdf.inputs['Specular IOR Level'].default_value=.18
    m.materials.append(mat)
    for f in m.polygons:f.material_index=0;f.use_smooth=False

def views(ob):
    scene.render.engine='CYCLES'
    scene.cycles.samples=3 if mode=='preview' else 9
    scene.cycles.use_denoising=True
    scene.render.resolution_x=scene.render.resolution_y=512 if mode=='preview' else 768
    scene.render.resolution_percentage=100
    scene.render.threads_mode='FIXED';scene.render.threads=6
    scene.view_settings.view_transform='Standard'
    world=b.data.worlds.new('Paper');scene.world=world
    world.use_nodes=True
    bg=world.node_tree.nodes.get('Background')
    bg.inputs[0].default_value=(.99,.89,.74,1);bg.inputs[1].default_value=.78
    for pos,power in [((-3,-4,5),280),((4,1,4),215)]:
        b.ops.object.light_add(type='AREA',location=pos)
        lamp=b.context.object;lamp.data.energy=power;lamp.data.shape='DISK';lamp.data.size=4
        lamp.rotation_euler=(Vector((0,0,1))-lamp.location).to_track_quat('-Z','Y').to_euler()
    b.ops.object.camera_add()
    cam=b.context.object;scene.camera=cam
    center=Vector((0,-.09 if name=='semyonych' else 0,height/2))
    span=height*1.12
    for key,vec in [('front',(0,-1,0)),('side',(-1,0,0)),('back',(0,1,0)),('perspective',(-.78,-1,.28))]:
        cam.data.type='PERSP' if key=='perspective' else 'ORTHO'
        cam.data.ortho_scale=span;cam.data.lens=67
        cam.location=center+Vector(vec).normalized()*span*1.94
        cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=str(out/(key+'.png'))
        b.ops.render.render(write_still=True)

if mode=='rig':
    exec((HERE/'rig.py').read_text(encoding='utf-8'))
else:
    namespace=globals().copy()
    exec((HERE/(name+'.py')).read_text(encoding='utf-8-sig'),namespace)
    joints=namespace['joints']
    body=build()
    save('stage8')
    views(body)
