"""Blender 5.3 factory scene. Run with blender -b --python source/valley/build_farm.py.
Reference docs/art/references/rural_valley/v001/04_farm.png. Metres, facing -Y.
"""
from pathlib import Path
import math
import random
import json

import bpy
import bmesh
import numpy as np
from mathutils import Vector

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
OUT = PROJECT / 'campaign/valley/farm.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
scene.unit_settings.scale_length = 1.0
rng = random.Random(1104)
# One atlas, with four weathering variations per paint.
colors = ['a44630', '966043', '85573b', 'c99a67', '51443a', 'afb7bc',
          'd49450', '233241', '604133', '645e55', 'ffbd49', '3b2920']
size = 128
atlas = bpy.data.images.new('Farm | aged timber and tin', width=4*size, height=12*size)
pixels = np.ones((size*12,size*4,4),dtype=np.float32)
noise = np.random.default_rng(540)
y,x = np.mgrid[0:size,0:size]
for row, hexcode in enumerate(colors):
    rgb = np.array(list(bytes.fromhex(hexcode))) / 255.
    for col in range(4):
        grain = noise.normal(0,.026,(size,size))
        streak = np.sin(x*.77 + np.sin(y*.08)*.65 + col + np.cos(x*.17))
        wear = np.sin(x*.21 + y*.07 + col*8) + np.cos(x*.35 - y*.04) + grain*9
        tone = 1 + .045*(col-1.5) + grain + .036*streak
        if row != 7:
            tone *= np.where((x<4)|(x>123)|(y<4)|(y>123),.75,1)
        tile = tone[:,:,None]*rgb
        if row in (0,1,5,9):
            tile[wear>1.82] = tile[wear>1.82]*.44 + np.array([.50,.34,.23])*.56
        pixels[row*size:(row+1)*size,col*size:(col+1)*size,:3] = tile.clip(0,1)
atlas.pixels.foreach_set(pixels.ravel())
atlas.pack()
mat=bpy.data.materials.new('Farm | atlas')
mat.use_nodes=True
nodes=mat.node_tree.nodes
tex=nodes.new('ShaderNodeTexImage')
tex.image=atlas
shader=nodes.get('Principled BSDF')
shader.inputs['Roughness'].default_value=.82
mat.node_tree.links.new(tex.outputs['Color'],shader.inputs['Base Color'])
triangles=0

def begin():
    global bm,uv
    bm=bmesh.new()
    uv=bm.loops.layers.uv.new('UVMap')

def finish(name):
    global triangles
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    mesh=bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    assert not mesh.validate(), name
    triangles += sum(len(f.vertices)-2 for f in mesh.polygons)
    mesh.materials.append(mat)
    obj=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    return obj

def face(vertices, row):
    poly=bm.faces.new(vertices)
    c=rng.randrange(4)
    for loop,(u,v) in zip(poly.loops,[(0,0),(1,0),(1,1),(0,1)]):
        loop[uv].uv=((c+.02+u*.96)/4,(row+.02+v*.96)/12)

def panel(x,y,z,w,d,h,row,tilt=0,turn=0):
    verts=[]
    for a,b,c in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),
                  (-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]:
        dx=a*w*.5*math.cos(tilt)-c*h*.5*math.sin(tilt)
        dz=a*w*.5*math.sin(tilt)+c*h*.5*math.cos(tilt)
        dy=b*d*.5
        verts.append(bm.verts.new((x+dx*math.cos(turn)-dy*math.sin(turn),
            y+dy*math.cos(turn)+dx*math.sin(turn),z+dz)))
    for ids in [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]:
        face([verts[i] for i in ids],row)

def roof(a,b,y,depth):
    x,z=(a[0]+b[0])/2,(a[1]+b[1])/2
    length=math.dist(a,b)+.05
    angle=math.atan2(b[1]-a[1],b[0]-a[0])
    count=math.ceil(depth/.72)
    for i in range(count):
        cy=y-depth/2+(i+.5)*depth/count
        panel(x,cy,z,length,depth/count,.095,1,angle)
        panel(x,cy+depth/count/2,z,length,.036,.145,4,angle)
    for end in (-.5,.5):
        panel(x,y+end*depth,z-.06,length,.12,.19,3,angle)

def window(x,y,z,turn=0):
    def bar(dx,dz,w,h,depth,row):
        panel(x+dx*math.cos(turn)+depth*math.sin(turn),
              y+dx*math.sin(turn)-depth*math.cos(turn),z+dz,w,.095,h,row,turn=turn)
    bar(0,0,1.3,1.36,0,7)
    for i in [-1,0,1]:
        bar(i*.62,0,.052 if not i else .115,1.4,.07,3)
        bar(0,i*.66,1.45,.052 if not i else .115,.08,3)

begin()
profile=[(0,8.2),(3.2,6.85),(5.5,4),(7.4,3.35)]
for s in [-1,1]:
    for a,b in zip(profile,profile[1:]):
        roof((s*a[0],a[1]),(s*b[0],b[1]),22,12.8)
    for i in range(28):
        x=(i+.5)*.25
        height=np.interp(x,*zip(*profile))
        for y in (16,28):
            base=3.7 if i<8 and y==16 else 0
            panel(s*x,y,(base+height)/2,.248,.15,height-base,0)
    for i in range(48):
        panel(s*6.93,16.125+i*.25,1.73,.15,.248,3.46,0)
    for y in (18,22,26):
        window(s*7.04,y,1.9,s*math.pi/2)
    for i in range(8):
        panel(s*3+i*.25-.875,15.86,1.84,.246,.16,3.65,2)
    for j in (-1,1):
        panel(s*3+j*.94,15.75,1.84,.13,.12,3.7,3)
        panel(s*3,15.74,1.84+j*.86,2.49,.12,.13,3,math.atan2(j*1.72,s*1.8))
    for j in (-1,0,1):
        panel(s*3,15.71,1.84+j*1.77,2,.14,.13,3)
    panel(0,22+s*3.4,8.4,1.05,1.05,.94,0)
    panel(0,22+s*3.4,8.88,1.34,1.34,.13,1)
window(0,15.88,5.63)
panel(0,15.83,3.74,8.15,.21,.22,2)
panel(0,19,1.9,4,.12,3.8,11)
panel(0,16.45,3.32,.42,.42,.18,10)
for j in range(3):
    panel(0,18.48,.8*j+.12,3.95,1,.11,2)
    for i in range(5):
        panel(-1.5+i*.75,18.45,.8*j+.45,.69,.6,.54,6)
finish('Red barn | loading bay')
begin()
rings=[]
for i in range(8):
    z=i*1.2
    rings.extend([(z,2),(z+.025,2.065),(z+.095,2.065),(z+.12,2)])
for i in range(1,7):
    a=math.pi*i/12
    rings.append((8.52+1.6*math.sin(a),max(.01,2*math.cos(a))))
last=[]
for j,(z,radius) in enumerate(rings):
    ring=[]
    for i in range(20):
        a=math.tau*i/20
        ring.append(bm.verts.new((10+radius*math.cos(a),22+radius*math.sin(a),z)))
    if last:
        for i in range(20):
            face([last[i-1],last[i],ring[i],ring[i-1]],4 if j<32 and j%4==2 else 5)
    last=ring
finish('Silo | galvanized bands')
begin()
panel(-10.65,20,1.47,7.25,7.8,2.94,9)
roof((-14.55,2.91),(-7.09,3.41),20,8.35)
window(-12.2,16,1.65)
for i in range(6):
    panel(-9.6+i*.24,16,1.17,.23,.2,2.34,2)
    for j in range(3):
        panel(-13.1+i*.36,15.4,.18+j*.338,.34,1.07,.32,8)
        panel(-13.1+i*.36,14.86,.18+j*.338,.28,.035,.28,3)
finish('West annex')
begin()
for i in range(24):
    panel(.125+i*.25,14.92,.85,.246,2.05,.15,2)
for i in range(4):
    panel(.12+i*1.9,14.1,.4,.19,.2,.8,2)
    panel(.65+i*.73,14.95,1.19,.69,.6,.54,6)
panel(1.1,14.95,1.73,.69,.6,.54,6)
for i in range(6):
    panel(4.85,13.75-i*.32,.85-i*.153,1.65,.33,.145,3)
finish('Loading platform')

def fence(a,b):
    angle=math.atan2(b[1]-a[1],b[0]-a[0])
    length=math.dist(a,b)
    count=math.ceil(length/2.8)
    for i in range(count):
        panel(*Vector(a).lerp(Vector(b),i/count),.66,.16,.16,1.32,2)
    for z in (.45,.98):
        panel(*Vector(a).lerp(Vector(b),.5),z,length,.115,.115,3,turn=angle)

begin()
path=[(-4,8.05),(-4,4.5),(-17,4.5),(-17,30),(17,30),(17,4.5),(4,4.5),(4,8.05)]
for a,b in zip(path,path[1:]):
    fence(a,b)
panel(4,8.05,.66,.16,.16,1.32,2)
for s in (-1,1):
    panel(s*4,6.275,.75,3.68,.105,.105,3,math.atan2(.98,3.55),math.pi/2)
finish('Fence | open gates')
bpy.context.view_layer.update()
for obj in scene.objects:
    assert obj.scale[:] == (1,1,1)
    assert obj.data.uv_layers.active
    print(obj.name,tuple(round(x,3) for x in obj.dimensions))
print('Farm faces (triangles)',triangles)
assert 3.7-.12>2 and 4>1.12515 and 8>1.491
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'farm.blend'))
bpy.ops.export_scene.gltf(filepath=str(OUT),export_format='GLB',export_yup=True,export_texcoords=True)
