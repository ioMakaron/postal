"""Steam Blender, metres, +Z. Reference docs/art/references/rural_valley/
pixel_trees/v001/{living,bare}.png. Shared atlas bound in the valley.
"""
from pathlib import Path
import struct
import zlib
import numpy as np
exec((Path(__file__).parent / "vegetation_base.py").read_text(encoding="utf-8"))

# Bark, twigs, leaves, fruit and trailing willow tips. 64 px UV cells.
atlas=np.zeros((128,128,4),dtype=np.uint8)
atlas[:64,:64]=[210,199,177,255]
for n in range(260):
    x,y=rng.randrange(64),rng.randrange(64)
    w=rng.choice([1,1,2,3])
    tone=rng.choice([124,159,168,185,225,230,244])
    for j in range(rng.randint(3,19)):
        x+=rng.choice([0,0,0,0,1,-1])
        for k in range(w):
            atlas[(y+j)%64,(x+k)%64]=[tone,tone-9,tone-25,255]

def dot(x,y,c):
    x,y=round(x),round(y)
    if 4<=x<60 and 4<=y<60:
        atlas[oy+y,ox+x]=[*bytes.fromhex(c),255]

def line(a,b,c):
    n=max(1,int(max(abs(b[i]-a[i]) for i in [0,1])*2))
    for j in range(n+1):
        dot(*[a[i]+(b[i]-a[i])*j/n for i in [0,1]],c)

ox,oy=64,0
def twig(p,ang,length,depth):
    end=(p[0]+sin(ang)*length,p[1]-cos(ang)*length)
    line(p,end,"76482f" if depth<2 else "533728")
    if depth:
        twig(end,ang+rng.uniform(-.45,.45),length*.8,depth-1)
        twig(end,ang+rng.choice([-1,1])*rng.uniform(.5,1.1),length*.67,depth-1)
for ang in [-1.17,-.55,.09,.67,1.21]:
    twig((32,54),ang,14,3)

ox,oy=0,64
ramp=["817159","9d916f","b9a882","dac897","edd9a6","fff6c8"]
for y in range(52,5,-3):
    for x in range(5,60,3):
        if ((x-32)/26)**2+((y-28)/21)**2>rng.uniform(.69,1.38):continue
        shade=rng.choice([0,0,1,2])+(1 if y<24 else 0)
        x+=rng.randint(-2,2)
        for j,row in enumerate(["..222.",".12221","111110","11000.","00..0."]):
            for i,c in enumerate(row):
                if c!=".":dot(x+i-2,y+j-2,ramp[shade+int(c)])
ox,oy=64,64
for x in [9,14,18,22,26]:
    p=(17,6)
    for y in range(10,rng.randint(39,59),4):
        q=(x+sin(y*.17+x),y)
        line(p,q,"725035")
        p=q
        if rng.random()<.54:line(q,(q[0]+rng.choice([-2,2]),y+4),"866346")
for n in range(2):
    cx,cy=45,16+n*29
    line((cx,cy-11),(cx,cy-4),"70432a")
    centers=[(cx,cy,8)] if not n else [(cx+dx,cy+dy,3) for dx,dy in [(-5,-4),(1,-4),(6,0),(-6,2),(0,2),(-2,7)]]
    for x,y,r in centers:
        for i in range(-r,r+1):
            for j in range(-r,r+1):
                if i*i+j*j<=r*r:
                    dot(x+i,y+j,"ffbe50" if i<0 and j<0 else ("e84716" if i+j<r*.57 else "94230e"))
def chunk(tag,b):
    return struct.pack(">I",len(b))+tag+b+struct.pack(">I",zlib.crc32(tag+b))

path=OUT/"pixels/deciduous_fans.png"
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
                a,b=3+58*i/sides,3+58*(i+1)/sides
                t=3 if j%2 else 61
                f=polygon([prev[i],prev[k],ring[k],ring[i]],[(a,64-t),(b,64-t),(b,t),(a,t)],tint(j) if callable(tint) else tint)
                if callable(tint):
                    for loop in f.loops:
                        if loop.vert in ring:
                            loop[layer]=(*tint(j+1 if j<len(points)-1 else j),1)
        prev=ring
    if tip or radii[-1]>.032:
        polygon(prev,[(32+22*cos(tau*i/sides),32+22*sin(tau*i/sides)) for i in range(sides)],(.75,.38,.12) if tip else (.19,.14,.12))


def card(anchor,direction,span,width,rect,tint,base):
    x=direction*width*.5
    bottom=anchor-span*base
    top=bottom+span
    l,t,r,b=rect
    polygon([mesh.verts.new(q) for q in (top-x,top+x,bottom+x,bottom-x)],
            [(l,t),(r,t),(r,b),(l,b)],tint)

def tree(name):
    kind=name.split("_")[0]
    bare=name.endswith("_bare")
    # Height to last branch, spread, trunk radius, forks, crown start.
    height,radius,width,count,low={
        "autumn":(5.5,1.49,.34,13,.30),
        "oak":(6.6,3.2,.46,15,.31),
        "apple":(3.2,1.68,.19,11,.27),
        "rowan":(4.5,1.04,.086,4,.36),
        "aspen":(8.2,1.14,.135,17,.30),
        "elm":(7.7,2.52,.245,17,.36),
        "willow":(6.7,2.04,.25,12,.31)
    }[kind]
    bark=(.94,.97,.99) if kind=="aspen" else (.46,.30,.21)
    wood=(.31,.22,.16)
    unit={"apple":.95,"autumn":1.52,"aspen":1.21,"rowan":1.06}.get(kind,1.6)
    def crown(p,a,s):
        if kind=="willow":
            for k in range(3):
                card(p,radial(a+k),radial(a+k+1.57)*.61+up*rng.uniform(2.2,3.55),1.25,
                     (68,68,95,124),(.85,.76,.63),.96)
        elif bare:
            for k in range(2):
                card(p,radial(a+1.41*k),up*s*.75+radial(a)*s*.36,s,(65,1,127,63),(.91,.83,.75),.14)
        else:
            c={"autumn":(1.,.51,.125),"apple":(.56,.68,.24),"aspen":(1.,.79,.16),"rowan":(.63,.75,.19)}[kind]
            c=tuple(v*rng.uniform(.78,1.) for v in c)
            for k in range(3):
                direction=radial(a+k*1.17)
                span=up*s*(.42 if k==2 else .81)+radial(a+k*1.17+1.57)*s*(.78 if k==2 else rng.uniform(-.42,.42))
                card(p,direction,span,s,(1,65,63,127),c,.39)
            if kind in ("rowan","apple") and rng.random()<.7:
                rect=(97,96,123,123) if kind=="rowan" else (97,68,123,94)
                for k in range(2):
                    card(p+radial(a)*.23-up*.14,radial(a+1.57*k),up*.29,.29,rect,(1,1,1),.85)
    for trunk in range(3 if kind=="rowan" else 1):
        pts=[]
        h=height*(1-.09*trunk)
        for j in range(9):
            t=j/8
            offset=radial(j*2.08)*sin(2.2*t)*(.035 if kind=="aspen" else .18)
            if kind=="rowan":offset+=radial(trunk*tau/3)*(.064+t*.83)
            if kind=="willow":offset+=Vector((1.68*t*t,0,0))
            pts.append(up*h*t+offset)
        limb(pts,[width*r for r in (1.36,1,.97,.81,.73,.58,.41,.26,.09)],5 if kind=="rowan" else 7,bark)
        for j in range(count):
            f=j/count
            a=2.4*j+trunk*tau/3
            arm=radial(a)
            side=radial(a+1.57)
            level=8*(low+f*(.93-low))
            index=int(level)
            p=pts[index].lerp(pts[index+1],level-index)
            reach=radius*(1-.55*f*f)*rng.uniform(.78,1.05)
            rise=h*rng.uniform(.13,.21)
            if kind=="elm":rise*=1.6
            if kind=="willow":rise*=.77
            q=p+arm*reach*.46+side*.11+up*rise*.65
            r=p+arm*reach*.74-side*.095+up*rise*.73
            end=p+arm*reach+up*rise
            w=width*(.43-.21*f)
            limb([p,q,r,end],[w,w*.7,w*.43,.011],4,wood)
            branch=q+side*reach*.37+arm*reach*.22+up*rise*.58
            limb([q,branch],[w*.45,.01],3,wood)
            crown(end,a,unit*rng.uniform(.83,1.06))
            crown(branch,a+1.28,unit*.85)
        crown(pts[-1],1.3,unit)
    if kind=="autumn":
        for v in mesh.verts:
            d=v.co.xy.length
            if d>2.36:
                v.co.x*=2.36/d
                v.co.y*=2.36/d
objects=[]
variants=["autumn_tree","aspen","rowan","apple","aspen_bare","rowan_bare","oak_bare","apple_bare","willow_bare","elm_bare"]
for i,name in enumerate(variants):
    rng.seed(451+i)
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
    print("DECIDUOUS",name,tuple(round(d,2) for d in obj.dimensions),tris)
    assert tris<=900 and 2<obj.dimensions.z<13
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+".glb")),export_format="GLB",
                              use_selection=True,export_yup=True,export_vertex_color="MATERIAL",export_all_vertex_colors=False)
    obj.select_set(False)
    obj.location.x=(i-4.5)*10
    objects.append(obj)

# Preview the same atlas in Blender without duplicating its pixels in ten GLBs.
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
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"deciduous.blend"))

for name in variants:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(OUT/(name+".glb")))
    meshes=[o.data for o in bpy.context.scene.objects if o.type=="MESH"]
    assert len(meshes)==1 and len(meshes[0].materials)==1
    assert meshes[0].uv_layers.active and len(meshes[0].color_attributes)==1
    print("ROUNDTRIP",name,len(meshes[0].polygons))
