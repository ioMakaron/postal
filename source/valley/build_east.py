"""Blender 5.3, +Z up and -Y front. Reference rural_valley/v001/08_landmarks.png."""
from pathlib import Path
import ast
# Reuse the prop colour layer, slab, board and tube without triggering prop exports.
base=Path(__file__).with_name("build_props.py")
tree=ast.parse(base.read_text(encoding="utf-8"))
tree.body=tree.body[:next(i for i,node in enumerate(tree.body)
                          if isinstance(node,ast.FunctionDef) and node.name=="pole")]
exec(compile(tree,str(base),"exec"))
mat.name="Valley | iron and oak"
rng.seed(208)
rust="894127"
bright="b85429"
oxide="592e22"
concrete="928475"
zinc="a7afaf"

def skin(x,rings,n=16):
    # Lathed sheet with alternating seams and oxidation.
    prev=None
    for radius,z,tint in rings:
        ring=[mesh.verts.new((x+radius*cos(i*tau/n),radius*sin(i*tau/n),z)) for i in range(n)]
        if prev is None:face(ring[::-1],tint)
        else:
            for i in range(n):
                shade=tint if isinstance(tint,str) else rng.choice(tint)
                face([prev[i-1],prev[i],ring[i],ring[i-1]],shade)
        prev=ring
    face(prev,"514036")

def ladder(x,start,end,side):
    for y in [-.30,.30]:
        board(x,y,(start+end)/2,.072,.062,end-start,oxide)
    for k in range(int((end-start)/.39)):
        z=start+k*.39
        board(x,0,z,.06,.6,.046,rust)
        if k%6==1:
            for y in [-.29,.29]:
                board(x-side*.3,y,z,.6,.06,.06,oxide)

def crown(x,z,rise,r,n):
    for i in range(n):
        d=(r*cos(tau*i/n),r*sin(tau*i/n))
        tube((x+d[0],d[1],z),(x,0,z+rise),.042,.035,oxide,4)
    tube((x,0,z+rise-.09),(x,0,z+rise+.09),.29,.29,iron,10)

def water_tower():
    for s in [-1,1]:
        for t in [-1,1]:
            x,y=s*2.85,t*2.85
            board(x,y,.435,1.15,1.15,.87,concrete)
            board(x,y,.93,.8,.8,.12,oxide)
            tube((x,y,.94),(2.28*s,2.28*t,9),.29,.21,rust,8)
            tube((x*.967,y*.967,2.22),(x*.962,y*.962,2.39),.325,.325,oxide,8)
            for u,v in [(-s,t),(s,-t)]:
                tube((2.75*s,2.75*t,2.3),(2.32*u,2.32*v,8.52),.093,.093,oxide,5)
    tube((0,0,.0),(0,0,9),.19,.19,"504744",9)
    for z in [.41,3.8,7.2]:
        tube((0,0,z),(0,0,z+.12),.236,.236,rust,10)
    skin(0,[(3.6,8.61,oxide),(3.83,8.81,rust),(3.83,9.12,oxide),
            (3.65,9.13,iron),(3.65,11.86,["995538","8b6555","87503b","836e5d"]),
            (3.74,11.87,oxide),(3.74,12.0,oxide),(3.65,12.01,rust),
            (3.65,14.92,["8b6555","91725c","877a65","964b2e"]),(3.94,15.,iron),
            (3.94,15.16,oxide),(.16,16.79,["813f28","976551","7f6a58"]),
            (.13,16.84,rust)],24)
    crown(0,15.17,1.62,3.94,12)
    # Irregular streaks under roof flashing and welded joint.
    for j in range(24):
        angle=tau*(j+.5)/24
        normal=radial(angle)
        tangent=radial(angle+tau/4)
        for z in [11.84,14.92]:
            start=normal*3.624+Vector((0,0,z))+tangent*rng.uniform(-.26,.26)
            face([mesh.verts.new(p) for p in (start+tangent*.12,start-tangent*.12,
                  start-Vector((0,0,rng.uniform(.31,2.2))))],rng.choice([rust,bright,"664638"]))
    ladder(4.22,8.4,15.53,1)
    for y in [-.30,.30]:
        tube((4.22,y,15.46),(3.55,y,15.50),.048,.048,oxide,6)
    for z in [8.44,10.6,12.8,15.36]:
        for k in range(6):
            def loc(j):return (4.22+.61*sin(j*tau/12),.56*cos(j*tau/12),z)
            tube(loc(k),loc(k+1),.04,.04,rust,4)
    for y in [-.28,.28]:board(4.74,y,11.91,.055,.055,6.93,oxide)

def silos():
    for x in [-3.02,3.02]:
        rings=[(2.55,0,concrete),(2.55,.59,concrete),(2.37,.64,rust),(2.37,.85,oxide)]
        for j in range(23):
            h=.85+j*.475
            rings.extend([(2.37,h+.37,zinc if j>1 else ["856353","ad9274","926048"]),
                         (2.43,h+.385,"c2c3bd"),(2.37,h+.475,"687171")])
        rings.extend([(2.56,11.86,oxide),(2.56,12,rust),(.09,13.8,"949797")])
        skin(x,rings,14)
        crown(x,12.0,1.8,2.56,14)
        for s in [-1,1]:
            board(x+s*1.04,-2.16,1.39,.12,.12,1.6,rust)
        board(x,-2.35,1.26,1.04,.12,1.15,iron)
        board(x,-2.44,1.27,.85,.08,.91,"775342")
    ladder(-5.78,.42,12.39,-1)
    board(0,0,11.45,3.,1.45,.24,rust)
    for s in [-1,1]:
        for x in [-.68,0,.68]:board(x,s*.62,12.01,.066,.066,1.12,oxide)
        for z in [11.99,12.58]:board(0,s*.62,z,2.62,.085,.085,oxide)
        for x in [-1,1]:tube((0,s*.52,11.35),(x*.9,s*.52,10.44),.085,.085,oxide,5)

def winch():
    for x in [-3.92,-2,0,2,3.92]:board(x,0,.25,.36,4.24,.5,oak)
    for i in range(16):board(0,(i-7.5)*.28,.59,8.48,.274,.18,"a5784c")
    for s in [-1,1]:
        for y in [-.27,.27]:
            tube((3.57*s,3*y,.66),(3.17*s,y,5.77),.242,.178,oak,6)
            tube((3.32*s,y*2.1,4.31),(2.22*s,y,5.53),.14,.14,"81563b",5)
        for j in range(8):
            y=(j+.5)*.26*s
            board(0,y,6.68-.45*abs(y),8.99,.29,.184,rng.choice([bright,"b75931","d17336"]))
        for x in [-4.47,4.47]:
            tube((x,0,6.65),(x,s*2.11,5.69),.10,.10,oak,5)
        board(0,s*2.04,5.67,9,.14,.18,"603d2c")
        board(1.7*s,0,1.37,.48,1.33,1.38,"704027")
        board(1.7*s,0,.83,.68,1.61,.3,iron)
        board(1.7*s,0,2.11,.61,1.5,.14,rust)
        tube((s*1.33,0,1.91),(s*1.18,0,1.91),1.18,1.18,rust,16)
        # Spoked pulley on a horizontal axle.
        x=s*1.97
        tube((x,-.21,4.88),(x,.29,4.88),.12,.12,iron,8)
        for i in range(12):
            def rim(k):return (x+.53*cos(k*tau/12),0,4.88+.53*sin(k*tau/12))
            tube(rim(i),rim(i+1),.067,.067,oxide,5)
            if i%2==0:tube((x,0,4.88),rim(i),.046,.046,rust,5)
        tube((x,.02,4.88),(x,0,5.62),.079,.079,iron,5)
        tube((x+.48*s,0,4.87),(x+.48*s,0,.71),.038,.038,iron,5)
        for y in [-1.77,0,1.77]:board(4*s,y,1.15,.135,.135,1.13,oak)
        for z in [1.19,1.68]:board(4*s,0,z,.105,3.74,.092,"ad8559")
    board(0,0,5.67,7.64,.72,.36,oak)
    tube((-2.18,0,1.91),(2.18,0,1.91),.22,.22,iron,9)
    tube((-1.22,0,1.91),(1.22,0,1.91),.90,.90,iron,14)
    for i in range(16):
        x=i*.148-.58*2
        tube((x,0,1.91),(x+.113,0,1.91),.963,.963,"655e51",14)

spec={}
for i,build in enumerate((water_tower,silos,winch)):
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
    triangles=sum(len(p.vertices)-2 for p in data.polygons)
    print('BUILD',obj.name,triangles)
    assert triangles<=6000 and abs(min(v.co.z for v in data.vertices))<.001
    assert obj.dimensions.x<=12 and obj.dimensions.y<=10
    spec[obj.name]=tuple(obj.dimensions),triangles
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(OUT/(obj.name+'.glb')),export_format='GLB',use_selection=True,
                              export_yup=True,export_vertex_color='MATERIAL',export_all_vertex_colors=False)
    obj.select_set(False)
    obj.location.x=(i-1)*15
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'east.blend'))
for name,(dims,count) in spec.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(OUT/(name+'.glb')))
    objects=[o for o in bpy.context.scene.objects if o.type=='MESH']
    assert len(objects)==1
    obj=objects[0]
    assert len(obj.data.materials)==len(obj.data.color_attributes)==1
    assert len(obj.data.polygons)==count
    assert (Vector(dims)-obj.dimensions).length<.001
    print('CHECK',name,tuple(round(dims[i],3) for i in [0,2,1]),count)

