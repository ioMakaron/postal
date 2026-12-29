"""Steam Blender, metres, +Z up. See docs/art/references/rural_valley/pixel_trees/v001:
birch_pine_spruce (middle and last pair) and living (bottom row).
One UV material, one surface per GLB. The atlas is shared externally by Godot.
"""
from pathlib import Path
import struct
import zlib
import numpy as np
exec((Path(__file__).parent / "vegetation_base.py").read_text(encoding="utf-8"))

# Pixel art atlas. Bark, pine sprays, spruce side and plan fans.
atlas = np.zeros((128,128,4),dtype=np.uint8)
img = bpy.data.images.load(str(OUT/"pixels/bark.png"))
img.colorspace_settings.name = 'Non-Color'
atlas[:64,:64] = np.rint(np.array(img.pixels[:]).reshape(64,64,4)[::-1]*255)
bpy.data.images.remove(img)
def dot(x,y,c):
    x,y=round(x),round(y)
    if 4<=x<60 and 4<=y<60:
        atlas[oy+y,ox+x]=[*bytes.fromhex(c),255]

def line(a,b,c):
    n=max(1,int(max(abs(b[i]-a[i]) for i in [0,1])*2))
    for j in range(n+1):
        dot(*[a[i]+(b[i]-a[i])*j/n for i in [0,1]],c)


green="202e24 303c29 465332 586736 6c7937 84933e a2aa52 b9bf68".split()
def brush(x,y,level):
    for j,row in enumerate([".222.", "12221", "11111", ".010.", "..0.."]):
        for i,k in enumerate(row):
            if k!=".":dot(x+i-2,y+j-2,green[min(7,max(0,level+int(k)))])

def plume(x,y,u,v,level,w):
    n=max(1,int(max(abs(u),abs(v))))
    for j in range(n):
        t=j/n
        spread=1+w*(1-t)
        for k in range(2):
            xx=x+t*u+rng.uniform(-spread,spread)
            yy=y+t*v+rng.uniform(-spread,spread)
            brush(xx,yy,level+rng.choice([0,0,1]))
        dot(xx,yy,green[level])

# Crown fans for the Scots pine. A flattened, scalloped profile.
ox,oy=64,0
for x,y in [(15,32),(25,23),(37,19),(48,31),(30,32)]:
    line((32,47),(x,y),"674323")
    for j in range(28):
        dx,dy=rng.uniform(-10,10),rng.uniform(-8,8)
        shade=1 if dy>1 else (3 if dy>-4 else 4)
        brush(x+dx,y+dy,shade+rng.randrange(-1,2))
for x,y in [(16,32),(25,31),(38,31),(46,33),(28,22)]:
    for j in range(30):
        brush(x+rng.uniform(-8,8),y+rng.uniform(-6,6),rng.randint(2,5))

# Side view of a drooping bough, near edge anchored to the trunk.
ox,oy=0,64
for x in range(6,56,4):
    y=11+.32*x+sin(x*.14)*2
    plume(x,y,4+rng.random()*5,rng.uniform(12,21),rng.randint(0,2),1.6)
for x in range(6,56,3):
    y=11+.32*x+sin(x*.14)*2
    plume(x,y-2,5,rng.uniform(2,9),rng.randint(2,4),1.8)
# Plan fan fills the gap from overhead, with real notches in the tips.
ox,oy=64,64
for y in range(6,54,4):
    for sign in (-1,1):
        plume(32,y,sign*(1-y/60)*rng.uniform(17,26),rng.randint(8,15),rng.randint(1,3),1.8)
    brush(32,y+1,4)
def chunk(tag,b):
    return struct.pack(">I",len(b))+tag+b+struct.pack(">I",zlib.crc32(tag+b))

path=OUT/"pixels/conifer_fans.png"
raw=b"".join(b"\0"+row.tobytes() for row in atlas)
path.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",128,128,8,6,0,0,0))
                 +chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b""))
up=Vector((0,0,1))
def polygon(vs,coords,tint):
    f=mesh.faces.new(vs)
    for loop,(x,y) in zip(f.loops,coords):
        loop[uv].uv=(x/128,1-y/128)
        loop[layer]=(*tint,1)
    return f

def limb(points,radii,sides,tint,tip=False):
    # Connected rings, tapered at branch ends. Bark follows the curve.
    prev=None
    for j,(p,r) in enumerate(zip(points,radii)):
        axis=(points[min(j+1,len(points)-1)]-points[max(0,j-1)]).normalized()
        if j==0:
            u=axis.orthogonal().normalized()
        else:
            u=(u-axis*axis.dot(u)).normalized()
        v=axis.cross(u)
        ring=[]
        for i in range(sides):
            a=tau*i/sides
            offset=up*(rng.uniform(-.27,.33) if tip and j==len(points)-1 else 0)
            ring.append(mesh.verts.new(p+(u*cos(a)+v*sin(a))*r+offset))
        if prev:
            for i in range(sides):
                k=(i+1)%sides
                a,b=4+56*i/sides,4+56*(i+1)/sides
                t=4 if j%2 else 60
                f=polygon([prev[i],prev[k],ring[k],ring[i]],[(a,64-t),(b,64-t),(b,t),(a,t)],tint(j) if callable(tint) else tint)
                if callable(tint):
                    for loop in f.loops:
                        if loop.vert in ring:
                            loop[layer]=(*tint(j+1 if j<len(points)-1 else j),1)
        prev=ring
    if tip or radii[-1]>.032:
        polygon(prev,[(32+22*cos(tau*i/sides),32+22*sin(tau*i/sides)) for i in range(sides)],(.75,.38,.12) if tip else (.19,.14,.12))


def card(origin,width,down,slot,tint):
    x,y=[(64,0),(0,64),(64,64)][slot]
    corners=[origin,origin+width,origin+width+down,origin+down]
    polygon([mesh.verts.new(p) for p in corners],
            [(x+1,y+1),(x+63,y+1),(x+63,y+63),(x+1,y+63)],tint)

def brighter(tint,v):
    return tuple(min(1,c*v) for c in tint)

def tuft3(p,a,r,tint):
    for j in range(3):
        size=r*rng.uniform(.91,1.12)
        width=radial(a+j*1.14)*size*2
        down=radial(a+j*1.14+tau/4)*size*(1.55 if j==2 else .52)-up*size*(.32 if j==2 else 1.33)
        card(p-width*.5-down*.66,width,down,0,brighter(tint,rng.uniform(.72,1.)))

wood=(.69,.67,.68)
def pine(young,wind):
    h=5.1 if young else (7.4 if wind else 9.75)
    def center(t):
        lean=2.1*t*t if wind else .13*t
        return Vector((lean+.11*sin(t*8),sin(t*5)*.16,h*t))
    width=.129 if young else (.315 if wind else .24)
    def tint(i):
        return brighter((1.,.88,.67),.39+.125*i)
    limb([center(i/10) for i in range(11)],
         [width*k for k in (1.3,1,.92,.84,.75,.66,.57,.45,.34,.19,.075)],7,tint)
    for i in range(2 if young else 6):
        p=center(.125+.067*i)
        limb([p,p+radial(i*2.39)*width*1.85+up*.29],[width*.26,.027],3,wood)
    for i in range(14):
        t=i/14
        height=(.12+.82*t if young else (.36+.6*t if wind else .555+.42*t))
        p=center(height)
        a=i*2.4+.12
        arm=radial(a)
        r=(1.03 if young else (2.12 if wind else 1.68))*(1-.64*t*t)
        bend=Vector((1.37*(1.-t*.72) if wind else 0,0,0))
        elbow=p+arm*r*.47+up*(.42+.3*t)+bend*.38
        end=p+arm*r+bend+up*(.38+.23*t)
        radius=width*(.43-.26*t)
        limb([p,elbow,end],[radius,radius*.57,.017],4,wood)
        fork=elbow+radial(a+1.23)*r*.45+up*rng.uniform(.12,.34)
        limb([elbow,fork],[radius*.53,.014],3,wood)
        c=brighter((.95,.94,.62),.65+.37*height)
        size=(.82 if young else 1.12)*(1-.23*t)
        tuft3(end,a,size,c)
        tuft3(fork,a+.48,size*.82,c)
    tuft3(center(1),.2,.72 if young else 1.06,(1.,1.,.69))

def spire(young,gold):
    h=6.15 if young else (9.5 if gold else 11.35)
    width=.16 if young else .23
    def center(t):
        return Vector((.088*sin(7*t),.091*t,h*t))
    limb([center(i/10) for i in range(11)],
         [width*k for k in (1.29,1,.9,.81,.72,.6,.51,.39,.27,.15,.046)],7,wood)
    levels=7 if young else 9
    for level in range(levels):
        t=level/levels
        count=5 if gold or t>.73 else 6
        for j in range(count):
            a=level*2.401+j*tau/count+rng.uniform(-.135,.135)
            arm=radial(a)
            across=radial(a+tau/4)
            base=.202 if gold else (.157 if young else .175)
            p=center(base+(1.026-base)*t+rng.uniform(-.032,.032))
            r=(1.78 if young else 2.45)*(1-.74*t)*rng.uniform(.83,1.12)
            dy=r*((-.22 if young else (-.34 if gold else -.41))+rng.uniform(-.14,.11))+.11*t
            if t<.58:
                limb([p,p+arm*r*.86+up*dy],[width*.28*(1-t*.58),.011],3,wood)
            shade=(.58+.37*t)*rng.uniform(.84,1.14)
            color=brighter((1.,.77,.25) if gold else ((.57,.82,1.) if young else (.58,.69,.78)),shade)
            length=arm*r*1.15
            depth=max(.79,r*(1.15 if gold else .99))
            down=-up*depth+across*rng.uniform(-.3,.3)
            card(p-arm*r*.07-down*.20,length+up*(dy+depth*.32),down,1,color)
            spread=across*r*1.03
            card(p-arm*r*.08-spread*.5,spread,length+up*(dy-depth*.15),2,brighter(color,1.24))
    for j in range(3):
        side=radial(j*2.094)*.78
        card(center(1)+up*.05,side-up*.46,-up*.9,1,brighter(color,1.26))

def tree(name):
    if name.startswith("pine"):
        pine(name=="pine_young",name=="pine_wind")
    else:
        spire(name=="spruce_young",name=="larch")

objects=[]
variants=["pine","pine_young","pine_wind","spruce","spruce_young","larch"]
for i,name in enumerate(variants):
    rng.seed(794+i)
    mesh=bmesh.new()
    uv=mesh.loops.layers.uv.new("UVMap")
    layer=mesh.loops.layers.float_color.new("Tint")
    tree(name)
    data=bpy.data.meshes.new(name)
    mesh.to_mesh(data)
    mesh.free()
    data.materials.append(mat)
    data.color_attributes.active_color_index=0
    data.update()
    assert not data.validate() and min(f.area for f in data.polygons)>1.e-8
    obj=bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    bpy.context.view_layer.update()
    tris=sum(len(f.vertices)-2 for f in data.polygons)
    print("CONIFER",name,tuple(round(d,2) for d in obj.dimensions),tris)
    assert tris<=750 and 4<obj.dimensions.z<13
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+".glb")),export_format="GLB",
                              use_selection=True,export_yup=True,export_vertex_color="MATERIAL",export_all_vertex_colors=False)
    obj.select_set(False)
    obj.location.x=(i-2.5)*7
    objects.append(obj)

# Preview the same atlas in Blender without duplicating its pixels in six GLBs.
tex=nodes.new("ShaderNodeTexImage")
tex.image=bpy.data.images.load(str(path))
tex.image.pack()
tex.interpolation="Closest"
mul=nodes.new("ShaderNodeMixRGB")
mul.blend_type="MULTIPLY"
mul.inputs[0].default_value=1
tex.location=(-750,240)
color.location=(-750,-60)
mul.location=(-400,120)
mat.node_tree.links.new(tex.outputs["Color"],mul.inputs[1])
mat.node_tree.links.new(color.outputs["Color"],mul.inputs[2])
mat.node_tree.links.new(mul.outputs[0],shader.inputs["Base Color"])
mat.node_tree.links.new(tex.outputs["Alpha"],shader.inputs["Alpha"])
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"conifers.blend"))

for name in variants:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(OUT/(name+".glb")))
    meshes=[o.data for o in bpy.context.scene.objects if o.type=="MESH"]
    assert len(meshes)==1 and len(meshes[0].materials)==1
    assert meshes[0].uv_layers.active and len(meshes[0].color_attributes)==1
    print("ROUNDTRIP",name,len(meshes[0].polygons))
