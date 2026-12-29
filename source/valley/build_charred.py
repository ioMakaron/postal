"""Steam Blender. Reference docs/art/references/rural_valley/pixel_trees/v001/burnt.png
Indices 1, 3-8. Metres, facing -Y. Shared repeatable ash texture modulated by Tint.
"""
from pathlib import Path
import zlib
import struct
exec((Path(__file__).parent / "vegetation_base.py").read_text(encoding="utf-8"))
mat.name="Fire scar | charcoal"
path=OUT/"pixels/charred_bark.png"

# Draw coarse flakes and broken fissures directly at 64x64. Wrap every stroke.
pixels=[[5]*64 for _ in range(64)]
def mark(x,y,v):
    pixels[y%64][x%64]=v

for i in range(480):
    x,y=rng.randrange(64),rng.randrange(64)
    v=rng.randint(3,8)
    width=rng.randrange(2,7)
    for j in range(rng.randrange(4,16)):
        for k in range(width):
            mark(x+k,y+j,v if k else v-1)
        if rng.random()<.2:x+=rng.choice([-1,1])

for i in range(39):
    x,y=rng.randrange(64),rng.randrange(64)
    for j in range(rng.randrange(5,22)):
        mark(x,y,0 if j%5 else 1)
        if rng.random()<.35:mark(x+1,y,rng.choice([7,9]))
        if rng.random()<.1:
            for n in range(rng.randint(1,5)):mark(x-n,y+n//2,1)
        x+=rng.choice([-1,0,0,0,0,1])
        y+=1

palette=[bytes([v,v,v]) for v in [46,68,84,108,124,141,158,174,197,225]]
def chunk(tag,b):
    return struct.pack(">I",len(b))+tag+b+struct.pack(">I",zlib.crc32(tag+b))

raw=b"".join(b"\0"+b"".join(palette[c] for c in row) for row in pixels)
path.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",64,64,8,2,0,0,0))
                 +chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b""))
ash=(.19,.15,.13)
coal=(.1,.089,.092)
wood=(1,.48,.126)
heart=(.48,.21,.076)
up=Vector((0,0,1))

def poly(vs,coords,tone):
    face=mesh.faces.new(vs)
    shade=rng.uniform(.77,1.12)
    for loop,co in zip(face.loops,coords):
        loop[uv].uv=co
        loop[layer]=(*[min(1,x*shade) for x in tone],1)

def limb(path,sides=4,tone=ash,scar=False):
    pos=[Vector(p[:3]) for p in path]
    phase=rng.random()
    y=phase
    for j,(p,pt) in enumerate(zip(pos,path)):
        axis=(pos[min(j+1,len(path)-1)]-pos[max(0,j-1)]).normalized()
        u=axis.orthogonal().normalized() if not j else (u-axis*u.dot(axis)).normalized()
        v=axis.cross(u)
        ring=[]
        for i in range(sides):
            a=tau*i/sides
            off=(u*cos(a)+v*sin(a))*pt[3]*rng.uniform(.91,1.08)
            if scar and j==len(path)-1:off+=axis*pt[3]*rng.uniform(-.45,1.1)
            ring.append(mesh.verts.new(p+off))
        if j:
            top=y+(p-pos[j-1]).length*.58
            for i in range(sides):
                k=(i+1)%sides
                x=phase+i/sides
                r=x+1/sides
                poly([last[i],last[k],ring[k],ring[i]],[(x,y),(r,y),(r,top),(x,top)],tone)
            y=top
        last=ring
    if scar or pt[3]>.025:
        poly(ring,[(.5+.4*cos(tau*i/sides),.5+.4*sin(tau*i/sides)) for i in range(sides)],wood if scar else tone)

def roots(r):
    for i in range(6):
        arm=radial(i*tau/6+rng.uniform(-.18,.18))*r
        limb([(*(.51*arm+up*r*1.72),r*.45),(*(arm*1.21+up*.13),r*.39),(*(arm*rng.uniform(1.7,2.4)-up*.04),.045)],4,coal)

def splinters(x,y,z,r,h):
    for i in range(4):
        arm=radial(i*tau/4+.4)*r
        tip=Vector((x,y,z))+arm*1.12+up*h*rng.uniform(.45,1.2)
        limb([(*(Vector((x,y,z))+arm*.58-up*r),.38*r),(*tip,.013)],4,wood if i%2 else heart)

def outline(points,angle=0,sides=4,tone=ash):
    arm=radial(angle)
    limb([(*(arm*x+up*h),r) for x,h,r in points],sides,tone)

def conifer(spruce):
    h=10 if spruce else 8.8
    r=.24 if spruce else .355
    roots(r)
    limb([(0,0,-.15,r*1.36),(0,0,.7,r),(0,.03,3,r*.93),(.06,0,6,r*.73),
          (.04,0,h,.024 if spruce else .19)],8,ash,not spruce)
    if not spruce:splinters(.04,0,h,.2,.79)
    for i in range(14):
        z=1.89+i*.49
        az=i*2.4
        reach=(2.18-i*.117 if spruce else rng.uniform(.53,1.25))
        dz=-reach*.46 if spruce else rng.uniform(.22,.54)
        mid=Vector((.04,0,z))+radial(az)*reach*.57+up*dz*.54
        end=mid+radial(az+.24)*reach*.43+up*dz*.46
        limb([(.04,0,z,.091),(*mid,.06),(*end,.021)],4,coal)
        if spruce:
            for q in (mid,end):
                limb([(*q,.039),(*(q+up*dz*.56+radial(az+.75)*.14),.009)],3,ash)
        elif i%3==0:
            limb([(*mid,.037),(*(mid+radial(az-.78)*.42+up*.16),.008)],3,heart)

def hollow():
    roots(.54)
    # Two distinct load-bearing rails around a real through-hole.
    limb([(0,0,-.13,.77),(.03,0,.63,.54),(.14,0,1,.43)],8,coal)
    for s in [-1,1]:
        rail=[(.07,0,.62,.38),(.26+s*.47,0,1.53,.29),(.71+s*.49,.04,2.71,.26),(1,.09,3.54,.33)]
        limb(rail,6,ash)
        limb([(x-s*.18,y-.17,z,.065) for x,y,z,r in rail],4,heart)
    limb([(1,.09,3.19,.42),(1.21,.11,4.56,.34),(1.92,.17,5.65,.24),(2.14,.11,6.42,.15)],7,ash,True)
    splinters(2.14,.11,6.42,.17,.72)
    limb([(1.63,.18,5.23,.18),(2.42,.15,5.59,.099),(2.84,.22,5.29,.061),(3.48,.1,5.23,.022)],5)
    limb([(1.21,.11,4.56,.118),(.66,0,5.43,.037)],4,coal,True)
    limb([(1.02,0,2.81,.11),(1.82,-.42,3.46,.04)],4)

def split():
    roots(.44)
    limb([(0,0,-.13,.59),(.04,.04,.64,.41),(.14,0,2.12,.35),(.19,.02,3.47,.31)],9,ash,True)
    splinters(.19,.02,3.47,.3,1.24)
    limb([(.07,-.32,1.17,.017),(.03,-.31,2.53,.063),(.15,-.25,3.43,.096),(.47,-.25,4.59,.015)],4,wood)
    for i in range(5):outline([(.1,.77+i*.51,.084),(.86,1.07+i*.51,.035)],i*2.5,4,coal)

def broad(name):
    orchard=name=="orchard"
    snag=name=="snag"
    r=.29 if orchard else .67
    roots(r)
    limb([(0,0,-.17,r*1.26),(.03,.02,.72,r),(-.08,0,1.66,r*.93),
          (.04,0,2.3 if orchard else 3.18,r*.82)],8,ash,True)
    if snag:
        for i in range(2):
            x=.29 if i else -.56
            limb([(0,0,2.63,.45),(x*.7,.04,3.72,.34),(x,0,4.95-i*.67,.21)],6,coal,True)
            splinters(x,0,4.95-i*.67,.21,.55)
    if not orchard:
        limb([(.19,-.68,.37,.018),(.09,-.59,1.53,.05),(-.16,-.51,2.25,.093),(.04,-.46,3.16,.037)],4,heart)
    for i in range(4 if not snag else 3):
        a=[0,3.14,1.39,4.86][i]
        z=(1.34 if orchard else 1.94)+i*.31
        reach=(1.8 if orchard else 3.12)*rng.uniform(.78,1.08)
        if snag and i!=0:
            outline([(0,z,.19),(.95,z+.61,.105),(1.22,z+.87,.025)],a)
            continue
        def p(x,h,w):return (*(radial(a)*x*reach+up*(z+h)),w*r)
        branch=[p(0,0,.69),p(.26,.64,.51),p(.38,1.33,.39),p(.67,1.74,.26),
                p(.78,1.65,.19),p(1,2.07,.043)]
        limb(branch,5)
        for idx in (2,4):
            q=Vector(branch[idx][:3])
            side=radial(a+(-1 if idx==2 else 1))
            end=q+side*.61+up*.85
            limb([(*q,r*.22),(*(q+side*.44+up*.33),r*.134),(*end,.017)],4,coal)
            limb([(*(q+side*.44+up*.33),.047),(*(end+radial(a)*.58-up*.27),.013)],3)

variants=["pine","spruce","hollow","oak","split","orchard","snag"]
for i,kind in enumerate(variants):
    name=kind+"_burnt"
    rng.seed(662+i)
    mesh=bmesh.new()
    uv=mesh.loops.layers.uv.new("UVMap")
    layer=mesh.loops.layers.float_color.new("Tint")
    if kind in ("pine","spruce"):conifer(kind=="spruce")
    elif kind=="hollow":hollow()
    elif kind=="split":split()
    else:broad(kind)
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
    print("CHARRED",name,tuple(round(d,2) for d in obj.dimensions),tris)
    assert tris<=750
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+".glb")),export_format="GLB",
                              use_selection=True,export_yup=True,export_vertex_color="MATERIAL",export_all_vertex_colors=False)
    obj.select_set(False)
    obj.location.x=(i-3)*7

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
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"charred.blend"))

for kind in variants:
    name=kind+"_burnt"
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(OUT/(name+".glb")))
    meshes=[o.data for o in bpy.context.scene.objects if o.type=="MESH"]
    assert len(meshes)==1 and len(meshes[0].materials)==1
    assert meshes[0].uv_layers.active and len(meshes[0].color_attributes)==1
    print("ROUNDTRIP",name,len(meshes[0].polygons))
