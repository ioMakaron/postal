"""Steam Blender, metres, +Z up. See docs/art/references/rural_valley/pixel_trees/v001:
birch_pine_spruce (first pair), living and bare (first two), burnt (second).
One UV material, one surface per GLB. The atlas is shared externally by Godot.
"""
from pathlib import Path
import struct
import zlib
import numpy as np
exec((Path(__file__).parent / "vegetation_base.py").read_text(encoding="utf-8"))

# Pixel art atlas. Upper half bark and twigs, lower half two pendulous leaf fans.
atlas = np.zeros((128,128,4),dtype=np.uint8)
img = bpy.data.images.load(str(OUT/"pixels/birch.png"))
img.colorspace_settings.name = 'Non-Color'
atlas[:64,:64] = np.rint(np.array(img.pixels[:]).reshape(64,64,4)[::-1]*255)
bpy.data.images.remove(img)
for _ in range(25):
    x,y=rng.randint(0,55),rng.randint(2,61)
    w=rng.randint(3,10)
    atlas[y:y+rng.choice([1,1,2]),x:x+w,:3]=[57,46,43]
    atlas[y-1,x+1:x+w-1,:3]=[249,233,206]

def dot(x,y,c):
    x,y=round(x),round(y)
    if 4<=x<60 and 4<=y<60:
        atlas[oy+y,ox+x]=[*bytes.fromhex(c),255]

def line(a,b,c):
    n=max(1,int(max(abs(b[i]-a[i]) for i in [0,1])*2))
    for j in range(n+1):
        dot(*[a[i]+(b[i]-a[i])*j/n for i in [0,1]],c)

for ox,oy in ((64,0),(0,64),(64,64)):
    # The card anchor is at pixel (32,14). Draw branching cascades from there.
    arms=[]
    for i in range(9):
        x=6+i*6+rng.randint(-2,2)
        depth=rng.randint(35,59)-(7 if ox==64 and oy else 0)
        prev=(32,14)
        mid=(19+x*.42,4+abs(x-32)*.36+rng.random()*5)
        for q in (mid,(x,mid[1]+7)):
            line(prev,q,"654328")
            prev=q
        for y in range(int(prev[1]),depth,4):
            q=(x+rng.randint(-1,1),y)
            line(prev,q,"765132")
            for sign in (-1,1):
                end=(q[0]+sign*rng.randint(1,4),y+rng.randint(3,7))
                if rng.random()<.54:line(q,end,"805635")
            arms.append(q)
            prev=q
    if oy:
        def leaf(x,y,t):
            ramps=["85551e","ad7219","ce901b","e7a921","f7c541","ffdb63","ffe994"]
            for j,row in enumerate([".12.","0122","011.",".0.."]):
                for i,v in enumerate(row):
                    if v!=".":dot(x+i-2,y+j-2,ramps[min(t+int(v),6)])
        for k in range(190):
            x,y=rng.randrange(5,60),rng.randrange(4,32)
            if ((x-32)/26)**2+((y-18)/14)**2<1:
                leaf(x,y,rng.choice([0,1,1,2])+(1 if y<15 else 0))
        for x,y in arms:
            for _ in range(4 if y<34 else 2):
                leaf(x+rng.randint(-4,4),y+rng.randint(-3,4),rng.randint(0,3))
        for k in range(66):
            x,y=rng.randrange(10,55),rng.randrange(4,22)
            if ((x-32)/23)**2+((y-14)/11)**2<1:leaf(x,y,rng.randint(2,4))

def chunk(tag,b):
    return struct.pack(">I",len(b))+tag+b+struct.pack(">I",zlib.crc32(tag+b))

path=OUT/"pixels/birch_fans.png"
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

def fan(p,a,w,h,bare,green=False,rising=False):
    direction=radial(a)
    x=direction*w*.5
    down=radial(a+tau/4)*rng.uniform(-.47,.47)-up*h
    if rising:down=-down+direction*.29
    top=p-down*.22
    side=64 if bare or rng.random()<.5 else 0
    y=0 if bare else 64
    value=rng.uniform(.78,1.08)
    tint=(.7,.69,.63) if bare else ((.56*value,.71*value,.58*value) if green else (value,value*.97,value*.84))
    polygon([mesh.verts.new(q) for q in (top-x,top+x,top+x+down,top-x+down)],
            [(side+1,y+1),(side+63,y+1),(side+63,y+63),(side+1,y+63)],tint)

def bark(j):
    return [(.24,.21,.2),(.78,.78,.79),(1,1,1)][min(j-1,2)]
twig=(.24,.19,.15)
def tree(name):
    twin=name.endswith("twin")
    young=name.endswith("young")
    bare="bare" in name
    if name=="birch_burnt":
        def coal(j):
            return [(.105,.095,.104),(.132,.12,.12),(.28,.24,.21),(.74,.69,.64),(.9,.89,.86),(.21,.17,.15)][j-1]
        centers=[Vector((x,sin(i)*.12,i*1.04)) for i,x in enumerate([0,.09,.13,.32,.6,.77,.84])]
        limb(centers,[.34,.235,.21,.17,.14,.13,.115],9,coal,True)
        for i,s in [(2,-1),(3,1),(5,-1),(6,1)]:
            p=centers[i]
            q=p+Vector((s*.48,.18,.51))
            limb([p,q,q+Vector((s*.53,.08,.23))],[.091,.055,.021],5,(.128,.104,.096))
        for i,s in [(3,-1),(4,1)]:
            p=centers[i]
            q=p+Vector((.12,s*.53,.55))
            limb([p,q,q+Vector((-.25,s*.36,.1))],[.068,.038,.012],4,(.15,.12,.11))
        limb([centers[-1],centers[-1]+Vector((.4,0,.7))],[.081,.01],5,(.72,.39,.13))
        return
    for index in range(2 if twin else 1):
        sign=1 if index else -1
        height=(8.85-index*.86 if twin else (6.65 if young else 9.55))
        points=[]
        for j in range(11):
            t=j/10
            if twin:x=sign*(.056+1.12*t+.14*sin(6*t))
            elif bare:x=2.82*t*t-.2*sin(5*t)
            elif young:x=-1.38*t+.23*sin(5*t)
            else:x=.61*t-.22*sin(7*t)
            points.append(Vector((x,.2*sin(7*t)+sign*t*.32,height*t)))
        width=.158 if twin or young else .215
        limb(points,[width*k for k in (1.36,1,.95,.85,.77,.66,.55,.44,.33,.2,.08)],6 if twin else 8,bark)
        count=10 if twin else (11 if young else 17)
        for j in range(count):
            frac=j/count
            level=3+frac*6.6
            b=int(level)
            p=points[b].lerp(points[b+1],level-b)
            a=2.4*j+index*2.7+.61
            arm=radial(a)
            reach=(1.03 if twin else (1.18 if young else 1.74))*(1-.58*frac**2)
            if twin and sign*arm.x<0:reach*=.62
            q=p+arm*reach*.52+up*height*(.046+.042*frac)
            end=p+arm*reach+up*height*rng.uniform(.069,.127)
            limb([p,q,end],[width*.36,width*.177,.012],4,twig)
            lateral=radial(a+1.48)
            fork=q+arm*reach*.29+lateral*rng.uniform(.32,.68)+up*.48
            limb([q,fork],[.031,.009],3,twig)
            scale=(.79 if twin or young else 1.)*rng.uniform(.89,1.15)
            for k,anchor in enumerate([end,fork] if bare else [end,end,fork]):
                fan(anchor,a+k*1.44,scale*(1.28 if bare else (1.68 if k<2 else 1.26)),scale*(1.99 if k<2 else 1.5),bare,young,bare and twin)
        for j in range(3):fan(points[-1],j*1.12,1.31,1.56,bare,young,bare and twin)

objects=[]
variants=["birch","birch_young","birch_twin","birch_bare","birch_bare_twin","birch_burnt"]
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
    print("BIRCH",name,tuple(round(d,2) for d in obj.dimensions),tris)
    assert tris<=850 and 5<obj.dimensions.z<11
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+".glb")),export_format="GLB",
                              use_selection=True,export_yup=True,export_vertex_color="MATERIAL",export_all_vertex_colors=False)
    obj.select_set(False)
    obj.location.x=(i-2.5)*6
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
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"birches.blend"))

for name in variants:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(OUT/(name+".glb")))
    meshes=[o.data for o in bpy.context.scene.objects if o.type=="MESH"]
    assert len(meshes)==1 and len(meshes[0].materials)==1
    assert meshes[0].uv_layers.active and len(meshes[0].color_attributes)==1
    print("ROUNDTRIP",name,len(meshes[0].polygons))
