"""Blender cottages, matching the home0..2 pivot, driveway, scale and vertex tint.
Reference sheets docs/art/references/rural_valley/v001/{01_post,04_farm,
05_village,06_forest,07_materials}.png. Coordinates are Blender metres, -Y front.
"""
from pathlib import Path
import ast

# Reuse the same modelling primitives and material without invoking the original exports.
base = Path(__file__).with_name("build_homes.py")
tree = ast.parse(base.read_text(encoding="utf-8"))
tree.body = tree.body[:next(i for i, n in enumerate(tree.body)
                            if isinstance(n, ast.FunctionDef) and n.name == "house")]
exec(compile(tree, str(base), "exec"))
bpy.context.preferences.filepaths.save_version = 0
rng.seed(3906)


def roof_section(x0, y0, depth, profile, rotate=False):
    """Extrude a gable profile with individual rows of aged sheet metal."""
    def point(x, y, z):
        return (x0-y, y0+x, z) if rotate else (x0+x, y0+y, z)
    turn=math.pi/2 if rotate else 0
    for end in (-1, 1):
        cap = [mesh.verts.new(point(x,end*(depth/2-.38),z)) for x,z in profile]
        face(cap[::end],wall)
    for (x,z),(u,v) in zip(profile,profile[1:]):
        length=math.hypot(u-x,v-z)
        angle=math.atan2(v-z,u-x)
        for j in range(10):
            p=point((x+u)/2,depth*((j+.5)/10-.5),(z+v)/2)
            panel(*p,length+.035,depth/10,.103,rng.choice([roof,roof,roof,patina]),angle,turn)
        for side in (-1,1):
            p=point((x+u)/2,depth/2*side,(z+v)/2-.025)
            panel(*p,length+.01,.115,.16,trim,angle,turn)
    panel(x0,y0,max(z for _,z in profile)+.055,.15,depth+.07,.11,iron,turn=turn)


def lean_to(x, w, height, drop, sign):
    # Pitch the shed roof from the main wall down to the outer posts.
    xmid=x+sign*w*.5
    panel(xmid,0,height-drop*.5,math.hypot(w,drop),6.38,.13,patina,
          -sign*math.atan2(drop,w))
    for sy in (-1,1):
        panel(x+sign*(w-.18),sy*2.85,(height-drop)*.5,.15,.15,height-drop,oak)
        panel(xmid,sy*3.16,height-drop*.5-.07,math.hypot(w,drop),.11,.16,light,
              -sign*math.atan2(drop,w))


def porch(width,depth,covered=True):
    end=-3-depth
    panel(.96,-3.12,1.42,1.2,.19,2.2,door)
    for s in (-1,1):
        panel(.96+.63*s,-3.18,1.46,.11,.14,2.32,trim)
    panel(.96,-3.18,2.62,1.4,.15,.13,trim)
    panel(1.37,-3.25,1.3,.105,.1,.105,'ddb76d')
    panel(.96,-3.25,1.2,.94,.045,.06,light)
    for j in range(4):
        panel(.96+(j-1.5)*.24,-3.24,1.86,.19,.05,.54,'384758')
    panel(.96,-3-depth*.5,.21,width,depth,.36,oak)
    for j in range(3):
        panel(.96,end-.19-j*.315,.30-.11*j,1.67,.33,.13,light)
    for s in [-1,1]:
        px=.96+(width*.5-.12)*s
        panel(px,end+.1,1.57,.14,.14,2.58,trim)
        if covered:
            panel(.96+width*.27*s,-3-depth/2,3.085,width*.6,depth+.54,.11,roof,-s*.43)
            panel(.96+width*.27*s,end-.27,3.06,width*.6,.09,.13,trim,-s*.43)
        for y in [end+.1+j*(depth-.18)/4 for j in range(5)]:
            panel(px,y,.8,.065,.065,.8,light)
        panel(px,-3-depth*.5,1.23,.12,depth,.11,trim)
        if width>3:
            side=width/2-.85
            panel(.96+(.85+side/2)*s,end+.1,1.23,side,.11,.11,trim)
            for k in range(5):
                panel(.96+(.85+side*k/5)*s,end+.1,.82,.055,.07,.83,light)


def cottage():
    panel(0,0,.165,8,6,.33,'72665b')
    if variant==3:
        # A narrow, high blue gable with an asymmetrical utility extension.
        center=-.89
        for j in range(28):
            panel(-3.89+j*.222,-2.945,1.72,.221,.115,2.8,wall)
        panel(center,0,1.70,6.21,5.83,2.79,wall)
        for x in [-3.96,2.16]:
            panel(x,-2.99,1.72,.16,.17,2.82,trim)
        for x in [-3.04,-1.59,-.18]:
            window(x,-3.061,1.68)
        panel(3.1,0,1.48,1.8,5.94,2.36,'537670')
        for j in range(9):
            panel(2.28+j*.2,-2.998,1.48,.194,.07,2.37,oak)
        panel(3.10,-3.05,1.48,2.75,.09,.12,light,.98)
        lean_to(1.99,2.26,3.13,.53,1)
        roof_section(center,0,6.74,[(-3.43,3.05),(0,5.26),(3.43,3.05)])
        panel(center,-3.07,3.97,.91,.16,1.04,trim)
        panel(center,-3.17,3.97,.7,.07,.83,'364650')
        panel(center,-3.22,3.97,.065,.06,.86,trim)
        porch(1.85,.99)
    elif variant==4:
        # Log cabin, broad veranda, end-grain courses and a woodshed.
        for j in range(12):
            z=.44+.224*j
            for sign in (-1,1):
                stem(Vector((-4.08,2.88*sign,z)),Vector((4.08,2.88*sign,z)),
                     .144,.144,wall,7)
                stem(Vector((sign*3.86,-3.09,z)),Vector((sign*3.86,3.09,z)),
                     .144,.144,wall,7)
        for x in [-2.97,-1.19,2.99]:
            window(x,-3.09,1.72)
        roof_section(0,0,8.75,[(-3.42,2.98),(0,4.87),(3.42,2.98)],True)
        porch(4.5,1.42)
        lean_to(3.96,2.35,2.93,.78,1)
        for j in range(4):
            for i in range(5-j):
                x=4.18+i*.337+j*.168
                stem(Vector((x,-2.48,.17+.30*j)),Vector((x,-.14,.17+.30*j)),
                     .17,.17,oak,6)
    else:
        # A timber farmhouse under a broken-pitch red metal roof.
        panel(0,0,1.67,8,6,2.68,wall)
        for i in range(29):
            panel(-3.86+i*.275,-3.02,1.67,.05,.07,2.68,'803f33')
        roof_section(0,0,6.83,[(-4.34,2.96),(-2.78,4.86),(0,5.50),
                                     (2.78,4.86),(4.34,2.96)])
        for x in [-2.9,-1.13,2.92]:
            window(x,-3.095,1.63)
        for x in [-1.25,1.25]:
            panel(x,-3.095,3.99,1.08,.14,1.35,trim)
            panel(x,-3.18,3.99,.88,.06,1.15,'2e4149')
            panel(x,-3.24,3.99,.06,.045,1.2,trim)
            panel(x,-3.24,4.14,.95,.045,.06,trim)
        for x in [-3.95,3.95]:
            panel(x,-3.08,1.65,.16,.14,2.71,trim)
        porch(2.51,1.12,False)
        panel(.96,-3.69,2.86,1.92,2.91,.115,patina,.18,math.pi/2)
    for s in (-1,1):
        for j in (-1,1):
            if variant!=4 or s<0:
                window(s*4.06,j*1.41,1.65,s*math.pi/2)
        window(-1.11+s*1.87 if variant==3 else s*1.87,3.06,1.68,math.pi)
    panel(-2.2,1.13,4.28,.53,.6,2.69,'a85943')
    panel(-2.2,1.13,5.68,.64,.7,.16,'774a39')

def yard():
    for s in (-1,1):
        for j in range(8):
            panel(s*7.82,-6.75+j*1.92,.59,.155,.16,1.18,light)
        gate=1+1.45*s
        width=abs(7.82*s-gate)
        panel(gate,-6.75,.71,.2,.2,1.42,light)
        for z in [.38,.81]:
            panel(7.82*s,0,z,.095,13.55,.105,oak)
            panel((gate+7.82*s)/2,-6.75,z,width,.09,.11,oak)
            if s==1:panel(0,6.75,z,15.6,.096,.11,oak)
        if variant!=4:
            for j in range(int(width/.34)):
                h=rng.uniform(.91,1.17)
                panel(gate+s*(j+.5)*.34,-6.81,h/2,.21,.075,h,light)
        if variant==3:
            for j in range(5):
                panel(gate,-6.53+j*.185,.72,.125,.18,1.34,oak)
            panel(gate-s*.08,-6.16,.71,1.34,.08,.096,light,.8,math.pi/2)
        for j in range(8 if variant==3 else 4):
            x=s*(4.4+j*.34)
            h=rng.uniform(.89,1.74)
            panel(x,-5,h/2,.045,.045,h,'516a34')
            tuft(Vector((x,-5,h)),.235,.23,rng.choice(['e3ab27','efbe46','c3562c']))
            panel(x,-5.17,h,.15,.105,.15,'663817')
        if variant==4 and s>0:continue
        for row in range(2 if variant!=4 else 1):
            x=s*(5.17+1.28*row)
            panel(x,.8,.055,1.12,8,.11,'6c4a32')
            for j in range(9):
                tuft(Vector((x,-2.62+j*.86,.35)),.49,.28,rng.choice(['728534','859841','849554']))
    if variant==3:
        for x in [-3,3]:
            panel(x,4.93,1.1,.105,.105,2.2,oak)
        panel(0,4.93,2.08,6,.025,.025,light)
        for i in range(5):
            panel(-2.2+i*1.1,4.93,1.51,.92,.047,1.15,rng.choice(['e8dbbd','aabbb4','cc8a78']))
    elif variant==5:
        for x,y,z in [(-3,-4,.42),(-2.07,-4,.42),(-3,-4,1.26),(-2.7,-4.88,.42)]:
            panel(x,y,z,.82,.82,.82,oak)
            panel(x,y-.43,z,1.08,.06,.085,light,.78)
            for k in (-1,1):panel(x+k*.38,y-.42,z,.07,.07,.82,light)


objects=[]
for variant in (3,4,5):
    wall,trim,roof,door,patina=[
        ("3b6780","efddb5","8f4e3a","435845","74635c"),
        ("6a4534","c2a073","714c3b","537671","8d604b"),
        ("ae4c35","f5d6a5","ad5f41","637477","72514a")
    ][variant-3]
    mesh=bmesh.new()
    layer=mesh.loops.layers.float_color.new("Tint")
    cottage()
    yard()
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
    tris=sum(len(f.vertices)-2 for f in data.polygons)
    print(obj.name,tuple(obj.dimensions),tris)
    assert tris<=6500
    assert all(abs(v.co.x)<=8 and abs(v.co.y)<=7 and v.co.z>=-.001 for v in data.vertices)
    objects.append(obj)
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(OUT/(obj.name+".glb")),export_format="GLB",
                              use_selection=True,export_yup=True,export_vertex_color="MATERIAL",export_all_vertex_colors=False)
    obj.select_set(False)
for i,obj in enumerate(objects):
    obj.location.x=(i-1)*18
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"cottages.blend"))
