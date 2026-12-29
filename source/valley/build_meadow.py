"""Blender meadow kit. References rural_valley/v001/04_farm, 06_forest, 07_materials."""
from pathlib import Path
exec((Path(__file__).parent/'vegetation_base.py').read_text(encoding="utf-8"))
up=Vector((0,0,1))
def tri(a,b,c,tint):
    face([mesh.verts.new(p) for p in (a,b,c)],tint)

def grasses():
    for k in range(7):
        base=radial(k*2.39)*(.135*k)-up*.075
        for j in range(7):
            angle=k*.72+j*2.39
            v=radial(angle)
            w=radial(angle+1.57)*rng.uniform(.019,.046)
            p=base+v*.083
            top=p+up*rng.uniform(.21,.49)+v*rng.uniform(.07,.32)
            tri(p-w,p+w,top,rng.choice(["9b943c","d3ad57","858133","747631","c29b42"]))

def daisies():
    for k in range(6):
        base=radial(k*2.39)*(.109*k)-up*.035
        w=radial(k)
        top=base+up*rng.uniform(.36,.65)+w*.07
        tri(base-w*.021,base+w*.021,top,"77742d")
        tri(base-up*.013,base+w*.17+up*.32,base+up*.17,"747230")
        shade="ffca36" if k%3 else "fff2c2"
        for j in range(6):
            a=radial(j*tau/6)
            b=radial(j*tau/6+1.57)
            tri(top,top+a*.087+b*.03+up*.028,top+a*.087-b*.03+up*.028,shade)
        tri(top+up*.016-w*.033,top+up*.016+w*.033,top+up*.053,"cc7921")

def fern():
    for i in range(7):
        axis=radial(i*2.399)
        cross=radial(i*2.399+1.57)
        h=rng.uniform(.38,.75)
        for j in range(5):
            t=j/5
            a=axis*t*.75+up*(h*t*(1.9-t)-.055)
            b=axis*(t+.21)*.75+up*(h*(t+.21)*(1.69-t)-.055)
            for s in (-1,1):
                tri(a,b,b+cross*s*(.17-.10*t)+axis*.07,"a39b35" if i%2 else "6f7625")

def autumn_tree():
    start=Vector((0,0,-.17))
    fork=up*1.83
    stem(start,fork,.19,.124,"534031",7)
    for k in range(7):
        d=radial(k*2.39)
        tip=fork+d*rng.uniform(.67,1.66)+up*(.64+k*.34)
        stem(fork,tip,.091,.028,"58412c")
        for j in range(4):
            q=tip+radial(j*2.39)*.58+up*(j*.25)
            tuft(q,.93,.97,rng.choice(["b74619","cc6020","e69825","a53619","df7924"]))
        for j in range(3):
            tuft(tip+d*.87+radial(j*2.39)*.18-up*.31,.11,.13,"b42c17")

def windfall():
    a=Vector((-1.94,.07,.29))
    b=Vector((2.1,-.05,.17))
    stem(a,b,.30,.15,"c4b799",8)
    stem(a-Vector((.025,0,0)),a+Vector((.004,0,.001)),.24,.24,"b98a53",8)
    for k in range(10):
        p=a.lerp(b,k*.085+.044)
        d=Vector((0,(-1)**k*.74,.64))
        stem(p,p+d*rng.uniform(.29,.86),.092,.043,"675341")
    for k in range(5):
        d=Vector((-.5,sin(k*1.26),cos(k*1.26)))
        stem(a,a+d*.63,.16,.028,"5e422c")

def hayroll():
    # Bound cylindrical bale, slightly uneven straw rings.
    rings=[]
    for i in range(13):
        r=.75+rng.uniform(-.015,.009)
        rings.append([mesh.verts.new((-.81+i*.135,r*cos(k*tau/12),.715+r*sin(k*tau/12))) for k in range(12)])
    for i,(a,b) in enumerate(zip(rings,rings[1:])):
        for j in range(12):
            face([a[j-1],a[j],b[j],b[j-1]],"896537" if i in (2,9) else rng.choice(["c99b40","d4ab57","bf8d3c"]))
    for s in [-1,1]:
        outer=rings[0] if s<0 else rings[-1]
        for k in range(5):
            r=.66-.134*k
            inner=[mesh.verts.new((s*(.818+.008*k),r*cos(j*tau/12),.715+r*sin(j*tau/12))) for j in range(12)]
            for j in range(12):
                face([outer[j-1],outer[j],inner[j],inner[j-1]][::s],"c49747" if k%2 else "b28236")
            outer=inner
        face(outer[::s],"9b7134")

def wire():
    # 25 m span aligned to X, zero end heights. v001/05_village.
    rings=[]
    for i in range(13):
        t=i/12
        rings.append([mesh.verts.new((25*t,.023*cos(k*tau/4),-2.45*t*(1-t)+.023*sin(k*tau/4))) for k in range(4)])
    for a,b in zip(rings,rings[1:]):
        for j in range(4):
            face([a[j-1],a[j],b[j],b[j-1]],"252322")

for index,build in enumerate([grasses,daisies,fern,autumn_tree,windfall,hayroll,wire]):
    mesh=bmesh.new()
    layer=mesh.loops.layers.float_color.new("Tint")
    build()
    data=bpy.data.meshes.new(build.__name__)
    mesh.to_mesh(data)
    mesh.free()
    data.materials.append(mat)
    data.color_attributes.active_color_index=0
    data.update()
    assert not data.validate()
    obj=bpy.data.objects.new(build.__name__,data)
    scene.collection.objects.link(obj)
    bpy.context.view_layer.update()
    print("KIT",obj.name,tuple(obj.dimensions),sum(len(f.vertices)-2 for f in data.polygons))
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    # Keep the old preview in meadow.blend but never overwrite the new oak.
    # Live meadow cards are exported by build_tufts.py.
    if build not in (autumn_tree,grasses,daisies,fern):
        bpy.ops.export_scene.gltf(filepath=str(OUT/(obj.name+".glb")),export_format="GLB",
                              use_selection=True,export_yup=True,export_vertex_color="MATERIAL",export_all_vertex_colors=False)
    obj.select_set(False)
    obj.location.x=index*6
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"meadow.blend"))
