"""Steam Blender background build. References rural_valley/v001/{05_village,06_forest,07_materials}.png."""
from pathlib import Path
from math import sin, cos, tau
import math
import random
import bpy
import bmesh
from mathutils import Vector

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1] / "campaign/valley"
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
scene.unit_settings.scale_length = 1
mat = bpy.data.materials.new("Valley | painted timber")
mat.use_nodes = True
nodes = mat.node_tree.nodes
color = nodes.new("ShaderNodeVertexColor")
color.layer_name = "Tint"
shader = nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value = .92
mat.node_tree.links.new(color.outputs["Color"],shader.inputs["Base Color"])
rng = random.Random(1256)

def face(verts, tint, value=1):
    f = mesh.faces.new(verts)
    shade = rng.uniform(.87,1.08)*value
    for loop in f.loops:
        loop[layer] = tuple(min(1,(c/255)**2.2*shade) for c in bytes.fromhex(tint))+(1,)

def radial(a):
    return Vector((cos(a),sin(a),0))

def stem(a,b,r,s,tint,n=5):
    axis=(b-a).normalized()
    u=axis.cross(Vector((1,0,0)) if abs(axis.x)<.98 else Vector((0,1,0))).normalized()
    v=axis.cross(u)
    rings=[]
    for p,radius in [(a,r),(b,s)]:
        rings.append([mesh.verts.new(p+radius*(u*cos(tau*i/n)+v*sin(tau*i/n))) for i in range(n)])
    lower,upper=rings
    for i in range(n):
        face([lower[i-1],lower[i],upper[i],upper[i-1]],tint)
    face(lower[::-1],tint)
    face(upper,tint)

def tuft(center,r,h,tint,needles=False):
    n=14 if needles else 6
    top=mesh.verts.new(center+Vector((0,0,h)))
    low=mesh.verts.new(center-Vector((0,0,h*(.18 if needles else .72))))
    ring=[]
    for i in range(n):
        scale=rng.uniform(.78,1.18)
        z=rng.uniform(-.2,.15)
        if needles:
            scale*=.58 if i%2 else 1
            z+=.2 if i%2 else -.16
        ring.append(mesh.verts.new(center+radial(i*tau/n)*scale*r+Vector((0,0,z*h))))
    for i in range(n):
        face([top,ring[i-1],ring[i]],tint)
        face([low,ring[i],ring[i-1]],tint,.56)

def panel(x,y,z,w,d,h,row,tilt=0,turn=0):
    verts=[]
    for a,b,c in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),
                  (-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]:
        dx=a*w*.5*math.cos(tilt)-c*h*.5*math.sin(tilt)
        dz=a*w*.5*math.sin(tilt)+c*h*.5*math.cos(tilt)
        dy=b*d*.5
        verts.append(mesh.verts.new((x+dx*math.cos(turn)-dy*math.sin(turn),
            y+dy*math.cos(turn)+dx*math.sin(turn),z+dz)))
    for ids in [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]:
        face([verts[i] for i in ids],row)


oak='896248'
light='d5b584'
iron='514944'

def window(x,y,z,turn=0):
    def bar(dx,dz,w,h,depth,tint):
        panel(x+dx*cos(turn)+depth*sin(turn), y+dx*sin(turn)-depth*cos(turn),
              z+dz,w,.085,h,tint,turn=turn)
    bar(0,0,1.05,1.37,0,'273340')
    for s in [-1,1]:
        bar(.52*s,0,.135,1.5,.05,trim)
        bar(0,.68*s,1.34,.12,.07,trim)
        if variant==2 and turn==0:
            bar(.79*s,0,.34,1.4,.04,'548388')
    bar(0,0,.04,1.28,.05,light)
    bar(0,.24,.98,.045,.05,light)
    if not turn:
        for s in [-1,1]:
            panel(x+s*.29,y-.08,z+.843,.67,.108,.108,trim,-s*.29)

def house():
    panel(0,0,.175,8,6,.35,'777069')
    # front and side siding
    for s in [-1,1]:
        if variant==2:
            for j in range(12):
                z=.45+.224*j
                stem(Vector((-4.08,2.88*s,z)),Vector((4.08,2.88*s,z)),.143,.143,wall,7)
                stem(Vector((3.86*s,-3.08,z)),Vector((3.86*s,3.08,z)),.143,.143,wall,7)
        else:
            for j in range(32):
                panel(-3.875+.25*j,s*2.925,1.675,.249,.15,2.69,wall)
            for j in range(12):
                panel(s*3.93,0,.45+.223*j,.14,6,.222,wall)
        for t in [-1,1]:
            panel(s*3.94,t*2.94,1.66,.19,.19,2.74,trim)
            window(4.055*s,t*1.35,1.7,s*math.pi/2)
            window(t*2,3.055,1.7,math.pi)
    for x in [-2.95,-1.08,2.99]:
        window(x,-3.055,1.7)
    panel(.96,-3.08,1.435,1.23,.14,2.22,oak if variant!=2 else '4e7778')
    for s in [-1,1]:
        panel(.96+s*.64,-3.135,1.46,.11,.14,2.33,trim)
    panel(.96,-3.12,2.64,1.45,.16,.13,trim)
    panel(1.38,-3.21,1.29,.1,.12,.1,'e1ac55')
    for i in range(3):
        panel(.96,-3.345-.36*i,.28-i*.11,1.78,.44,.12,oak)
    for s in [-1,1]:
        panel(.96+s*.85,-4.18,1.41,.115,.115,2.65,light)
        panel(.96+s*.54,-3.67,2.92,1.22,1.7,.1,roof,-s*.39)
    panel(-2,1.05,4.4,.53,.6,2.4,'964c38')
    panel(-2,1.05,5.61,.64,.71,.18,'75483c')
    if variant==1:
        # Hipped roof with a short east-west ridge.
        for s in [-1,1]:
            quad=[(4.38*s,-3.4,2.98),(4.38*s,3.4,2.98),(1.6*s,0,4.85)]
            face([mesh.verts.new(p) for p in quad[::s]],roof)
            quad=[(-4.38,3.4*s,2.98),(-1.6,0,4.85),(1.6,0,4.85),(4.38,3.4*s,2.98)]
            face([mesh.verts.new(p) for p in quad[::s]],roof)
        panel(0,0,4.87,3.35,.17,.13,iron)
    else:
        rot=0 if variant==0 else math.pi/2
        span,depth,rise=(4.34,6.75,2.21) if not rot else (3.4,8.75,1.77)
        length=math.hypot(span,rise)
        for s in [-1,1]:
            tilt=-s*math.atan2(rise,span)
            for j in range(13):
                t=depth*((j+.5)/13-.5)
                x=s*span/2
                panel(x*cos(rot)-t*sin(rot),x*sin(rot)+t*cos(rot),2.95+rise/2,
                      length,depth/13,.112,rng.choice([roof,roof,'8e6959']),tilt,rot)
            for end in [-1,1]:
                t=depth*.5*end
                panel(x*cos(rot)-t*sin(rot),x*sin(rot)+t*cos(rot),2.92+rise/2,
                      length,.13,.17,trim,tilt,rot)
            corners=[(-span+.34,0),(span-.34,0),(0,rise)]
            t=s*(depth*.5-.4)
            face([mesh.verts.new((x*cos(rot)-t*sin(rot),x*sin(rot)+t*cos(rot),3+z)) for x,z in corners[::-s]],wall)
        if not rot:
            panel(0,-3.02,3.83,.77,.14,.82,trim)
            panel(0,-3.105,3.83,.59,.08,.67,'253340')
        panel(0,0,2.99+rise,.16,depth,.11,iron,turn=rot)

def garden():
    for s in [-1,1]:
        for z in [.38,.81]:
            panel(s*7.82,0,z,.095,13.55,.105,oak)
            if s>0:
                panel(0,s*6.75,z,15.6,.096,.11,oak)
        for j in range(8):
            panel(s*7.82,-6.75+j*1.92,.59,.155,.16,1.18,light)
        x0=1+s*1.45
        length=abs(7.82*s-x0)
        panel(x0,-6.75,.71,.2,.2,1.42,light)
        for z in [.38,.83]:
            panel((x0+7.82*s)/2,-6.75,z,length,.09,.11,oak)
        for j in range(int(length/.32)):
            h=rng.uniform(.96,1.23)
            panel(x0+s*(j+.5)*.32,-6.81,.008+h/2,.165,.075,h,light,rng.uniform(-.05,.05))
        for row in range(2):
            x=s*(5.05+row*1.24)
            panel(x,.8,.065,1.07,8,.13,'553c2b')
            for j in range(9):
                tuft(Vector((x,-2.62+j*.86,.35)),.49,.28,rng.choice(['728534','859841','849554']))
        for i in range(3):
            x=s*5.7+i*.43
            h=rng.uniform(1.1,1.84)
            panel(x,-4.72,h*.5,.034,.04,h,'627331')
            tuft(Vector((x,-4.72,h)),.26,.235,'fcc632')
            panel(x,-4.92,h,.17,.1,.16,'774022')
    # Clothesline in the backyard or chopped timber stacked behind the cottage.
    if variant!=2:
        for x in [-3,3]:
            panel(x,4.93,1.1,.105,.105,2.2,oak)
        panel(0,4.93,2.08,6,.025,.025,light)
        for i in range(5):
            panel(-2.2+i*1.1,4.93,1.51,.92,.047,1.15,rng.choice(['e8dbbd','aabbb4','cc8a78']))
    else:
        for j in range(4):
            for i in range(8-j):
                stem(Vector((i*.31+j*.155,3.16,.155+j*.27)),Vector((i*.31+j*.155,4,.155+j*.27)),.154,.154,'aa7541',6)

objects=[]
scene.render.fps=60
bpy.context.preferences.filepaths.save_version=0
for variant in range(3):
    wall,trim,roof=[('446e8b','f1debb','a45f43'),('647951','e4c69e','626a6e'),
                    ('684733','bd9c66','7a5246')][variant]
    mesh=bmesh.new()
    layer=mesh.loops.layers.float_color.new("Tint")
    house()
    garden()
    for v in mesh.verts:
        if v.co.z<0 and v.co.z>-.03:
            v.co.z=0.0
    data=bpy.data.meshes.new("home"+str(variant))
    mesh.to_mesh(data)
    mesh.free()
    data.materials.append(mat)
    data.color_attributes.active_color_index=0
    data.update()
    assert not data.validate()
    obj=bpy.data.objects.new(data.name,data)
    scene.collection.objects.link(obj)
    bpy.context.view_layer.update()
    print("extents",[(min(v.co[k] for v in data.vertices),max(v.co[k] for v in data.vertices)) for k in range(3)])
    assert all(abs(v.co.x)<=8 and abs(v.co.y)<=7 and v.co.z>=-.001 for v in data.vertices)
    print(obj.name,tuple(obj.dimensions),sum(len(f.vertices)-2 for f in data.polygons))
    objects.append(obj)
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(OUT/(obj.name+".glb")),export_format="GLB",
                              use_selection=True,export_yup=True,export_vertex_color="MATERIAL",export_all_vertex_colors=False)
    obj.select_set(False)
for i,obj in enumerate(objects):
    obj.location.x=(i-1)*18
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"homes.blend"))
