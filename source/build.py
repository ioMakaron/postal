"""Blender 5.3.1. Run with -- fox|cat|bike blockout|final."""
import bpy as b,bmesh,sys,os
from pathlib import Path
from math import sin,cos,pi
from mathutils import Vector
name,stage=sys.argv[-2:]
cat=name=='cat'
detail=stage=='final'
root=Path(__file__).resolve().parent/name
root.mkdir(exist_ok=True)
b.ops.wm.read_factory_settings(use_empty=True)
b.context.preferences.filepaths.save_version=0
col=b.data.collections.new('ASSET')
b.context.scene.collection.children.link(col)
mats={}
groups={}
pivots={}
def material(c):
    if c not in mats:
        m=b.data.materials.new(c)
        m.use_nodes=True
        color=[(v/255)**2.2 for v in bytes.fromhex(c)]+[1]
        m.diffuse_color=color
        shader=m.node_tree.nodes.get('Principled BSDF')
        shader.inputs['Base Color'].default_value=color
        shader.inputs['Roughness'].default_value=.78
        mats[c]=m
    return mats[c]
def solid(points,faces,c):
    v,f,colors=groups.setdefault(part,([],[],[]))
    for i,face in enumerate(faces):
        f.append([len(v)+j for j in face])
        colors.append(c if isinstance(c,str) else c[i])
    v.extend(points)
def loft(rings,c):
    n=len(rings[0])
    f=[list(reversed(range(n)))]
    for j in range(len(rings)-1):
        for i in range(n):
            a=j*n+i
            d=j*n+(i+1)%n
            f.append([a,d,d+n,a+n])
    f.append(list(range(n*(len(rings)-1),n*len(rings))))
    solid(sum(rings,[]),f,c)
def oval(rows,c,n=10,e=1):
    def power(q):return abs(q)**e*(1 if q>=0 else -1)
    loft([[(x+rx*power(sin(2*pi*i/n)),y-ry*power(cos(2*pi*i/n)),z) for i in range(n)] for x,y,z,rx,ry in rows],c)
def tube(points,radii,c,n=7):
    pts=list(map(Vector,points))
    rings=[]
    u=Vector((1,0,0))
    for i,p in enumerate(pts):
        axis=(pts[min(i+1,len(pts)-1)]-pts[max(0,i-1)]).normalized()
        if abs(axis.dot(u))>.98:u=Vector((0,1,0))
        v=axis.cross(u).normalized()
        u=v.cross(axis).normalized()
        rings.append([tuple(p+radii[i]*(u*cos(j*2*pi/n)+v*sin(j*2*pi/n))) for j in range(n)])
    loft(rings,c)
def panel(xz,depth,t,c,side=1):
    a=[(x*side,depth(x,z) if callable(depth) else depth,z) for x,z in xz]
    loft([a,[(x,y+t,z) for x,y,z in a]],c)
def fan(edge,front,back,c):
    n=len(edge)
    solid(edge+[front,back],[[i,(i+1)%n,n] for i in range(n)]+[[(i+1)%n,i,n+1] for i in range(n)],c)
fur='555669' if cat else 'df5722'
dark='343244' if cat else 'a7391b'
cream='ffda9c'
gold='ffab24'
navy='202c46'
ink='211a23'
brown='593429'
assert name=='bike'
exec((root.parent/'vehicle.py').read_text())
for key,(verts,faces,colors) in groups.items():
    pivot=Vector(pivots.get(key,(0,0,0)))
    m=b.data.meshes.new(key)
    m.from_pydata([Vector(p)-pivot for p in verts],[],faces)
    palette=list(dict.fromkeys(colors))
    for c in palette:m.materials.append(material(c))
    for face,c in zip(m.polygons,colors):face.material_index=palette.index(c)
    bm=bmesh.new()
    bm.from_mesh(m)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bm.to_mesh(m)
    bm.free()
    m.update()
    o=b.data.objects.new(key,m)
    col.objects.link(o)
    o.location=pivot
b.ops.wm.save_as_mainfile(filepath=str(root/(stage+'.blend')))