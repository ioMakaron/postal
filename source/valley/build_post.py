"""Blender 5.3 factory scene. Run with blender -b --python source/valley/build_post.py.
Reference docs/art/references/rural_valley/v001/01_post.png. Metres, facing -Y.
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
OUT = PROJECT / 'campaign/valley/post.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
scene.unit_settings.scale_length = 1.0
rng = random.Random(1104)
# One atlas, with four weathering variations per paint.
colors = ['466563', '966043', '85573b', 'c99a67', '51443a', 'e2c99d',
          'd49450', '19375b', '604133', '645e55', 'ffbd49', '3b2920']
size = 128
atlas = bpy.data.images.new('Post | aged timber and tin', width=4*size, height=12*size)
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
mat=bpy.data.materials.new('Post | atlas')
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

# Shared valley panel and atlas conventions follow build_farm.py.
def crate(x,y,base,w=.7):
    h=w*.72
    panel(x,y,base+h/2,w,w*.82,h,6)
    panel(x,y,base+h/2,.095,w*.83,h+.012,2)
    panel(x+w*.24,y-w*.41-.006,base+h*.6,w*.23,.012,h*.29,5)

def gable(x,y,half,rise,eave,row):
    for i in range(round(half*4)):
        dx=(i+.5)*.25
        height=rise*(1-dx/half)
        for side in (-1,1):
            panel(x+side*dx,y,eave+height/2,.248,.14,height,row)

def envelope(x,y,z):
    panel(x,y,z,.48,.024,.31,5)
    for side in (-1,1):
        panel(x+.116*side,y-.015,z+.055,.29,.016,.026,7,side*.62)

begin()
# Service room. Opening 1.8 × 2.58 m over the raised floor.
panel(-4.5,19.5,.36,9,7,.72,9)
for i in range(36):
    x=-8.875+.25*i
    panel(x,23,2.25,.247,.17,3.1,0)
    if abs(x+4.5)>1:
        panel(x,16,2.25,.247,.17,3.1,0)
    else:
        panel(x,16,3.55,.247,.17,.5,0)
for i in range(28):
    for x in (-9,0):
        panel(x,16.125+i*.25,2.25,.16,.245,3.1,0)
for i in range(36):
    panel(-8.875+i*.25,19.5,.73,.247,6.85,.035,2)
for x in (-8.93,-5.45,-3.55,-.07):
    panel(x,15.87,2.26,.15,.19,3.1,3)
for x in (-7.35,-1.65):
    window(x,15.85,2.23)
    for side in (-1,1):
        panel(x+.72*side,15.74,2.23,.12,.17,1.66,5)
        panel(x+.39*side,15.72,3.107,.84,.17,.14,5,-side*.22)
    panel(x,15.72,1.44,1.69,.27,.12,5)
for side in (-1,1):
    for i in range(16):
        x=-9.1875+.625*i
        panel(x,19.5+side*1.94,4.52,4.22,.623,.12,1, -side*.384,math.pi/2)
        panel(x+.3,19.5+side*1.94,4.58,4.22,.033,.1,4,-side*.384,math.pi/2)
    for x in (-9,0):
        for i in range(14):
            dz=(i+.5)*.25
            h=1.5-.404*dz
            panel(x,19.5+side*dz,3.8+h/2,.15,.244,h,0)
panel(-4.5,19.5,5.34,10.05,.21,.15,4)
panel(-4.5,15.62,3.68,10.08,.16,.17,3)
for j in range(10):
    panel(-6.8,20.2,4.8+.174*j,.78 if j in (6,9) else .62,.65,.169,1)
finish("Postal hall")

begin()
panel(-4.5,15,.36,3.75,2,.72,2)
for i in range(4):
    panel(-4.5,12.775+i*.35,.09*(i+1),3.6,.35,.18*(i+1),3)
for side in (-1,1):
    x=-4.5+side*1.74
    panel(x,14.14,2,.15,.15,3.96,3)
    panel(x,12.8,.56,.14,.14,1.12,3)
    panel(x,13.47,1.35,1.58,.125,.11,3,.4,math.pi/2)
    roof((-4.5,5.16),(-4.5+side*2.18,3.83),15.46,3.44)
gable(-4.5,13.86,2,1.24,3.83,0)
panel(-4.5,13.74,3.92,2.69,.116,.595,7)
envelope(-5.4,13.66,3.92)
panel(-5.91,15.68,2.11,.63,.39,.76,7)
panel(-5.91,15.47,2.37,.54,.04,.055,11)
envelope(-5.91,15.47,2.04)
panel(-4.5,20,1.25,4.5,.85,1.02,2)
panel(-4.5,20,1.8,4.7,.98,.12,3)
crate(-5.9,20,1.86)
finish("Porch and counter")

# Convert lettering into mesh so that the game never needs a local font.
bpy.ops.object.text_add(location=(-4.15,13.666,3.92),rotation=(math.pi/2,0,0))
sign=bpy.context.object
sign.data.body='ПОЧТА'
sign.data.font=bpy.data.fonts.load('C:/Windows/Fonts/arialbd.ttf')
sign.data.size=.66
sign.data.align_x='CENTER'
sign.data.align_y='CENTER'
sign.data.resolution_u=3
sign.data.extrude=.01
bpy.ops.object.convert(target='MESH')
bpy.ops.object.transform_apply(rotation=True)
sign.data.materials.append(mat)
uvs=sign.data.uv_layers.active or sign.data.uv_layers.new()
for loop in uvs.data:
    loop.uv=(.12,5.5/12)
sign.name="Почта"

begin()
panel(4.5,18.375,.65,9,9.25,.14,2)
for i in range(36):
    x=.125+i*.25
    panel(x,23,2.15,.247,.15,2.9,2)
    if abs(x-4.5)>2:
        panel(x,16,2.15,.247,.15,2.9,2)
    panel(x,14.87,.74,.247,2.3,.04,3)
for i in range(28):
    panel(9,16.125+i*.25,2.15,.17,.248,2.9,2)
for x in (.12,2.4,4.5,6.6,8.88):
    panel(x,13.94,.34,.19,.19,.68,2)
panel(4.5,13.74,.64,9,.16,.22,3)
for y in (16,23):
    gable(4.5,y,4.5,1.58,3.6,2)
for s in (-1,1):
    roof((4.5,5.24),(4.5+s*4.92,3.5),19.5,7.96)
    x=4.5+s*3.1
    for i in range(8):
        panel(x-.875+.25*i,15.75,2.15,.247,.145,2.8,3)
    for j in (-1,1):
        panel(x+j*.925,15.63,2.15,.15,.115,2.83,2)
    for z in (.85,2.12,3.45):
        panel(x,15.63,z,2,.115,.15,2)
    panel(x,15.6,2.8,2.02,.11,.15,2,s*.6)
    lx=4.5+s*.99
    panel(lx,16.49,3.34,.04,.04,.75,4)
    panel(lx,16.49,2.99,.43,.43,.09,4)
    panel(lx,16.49,2.91,.28,.28,.075,10)
panel(4.5,15.87,3.62,4.5,.2,.17,3)
for i in range(12):
    panel(7.5,10.895+i*.25,.03+i*.061, .259,1.85,.083,3,.24,math.pi/2)
for x in (1,1.7,2.4):
    crate(x,14.4,.76)
crate(1.34,14.4,1.27)
for x in (1.1,7.8):
    for dx in (-.96,.96):
        panel(x+dx,21,2.03,.095,.64,2.58,3)
    for z in (.86,1.6,2.34):
        panel(x,21,z,2,.8,.08,2)
        for dx in (-.49,.47):
            crate(x+dx,21,z+.04,.89)
finish("Dispatch shed")
bpy.context.view_layer.update()
for obj in scene.objects:
    print(obj.name,tuple(round(x,3) for x in obj.dimensions))
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'post.blend'))
bpy.ops.export_scene.gltf(filepath=str(OUT),export_format='GLB',export_yup=True,export_texcoords=True)
