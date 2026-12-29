"""Blender 5.3 northern landmarks. Metres, -Y faces street, ground Z=0.
Art references: docs/art/references/chapter_00_region/v001.png,
rural_valley/v001/{08_landmarks,07_materials}.png.
"""
from pathlib import Path
from mathutils import Matrix
import math
exec((Path(__file__).parent/'vegetation_base.py').read_text(encoding="utf-8"))
mat.name="Valley | northern landmarks"
rng.seed(358)
wood='845b39'
trim='d1b78b'
oak='68452e'
iron='393739'
tin='aa4a32'
green='386550'
blue='386994'
glass='3e5565'
stone='8e8173'
def box(x,y,z,w,d,h,t,rx=0,ry=0):
    rot=Matrix.Rotation(rx,3,'X') @ Matrix.Rotation(ry,3,'Y')
    vs=[mesh.verts.new(Vector((x,y,z))+rot@Vector((w*a/2,d*b/2,h*c/2))) for c in (-1,1) for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    face(vs[:4][::-1],t,.77)
    face(vs[4:],t,1.04)
    for i in range(4):
        k=(i+1)%4
        face([vs[i],vs[k],vs[k+4],vs[i+4]],t)

def beam(a,b,w,t):
    v=Vector(b)-Vector(a)
    stem(Vector(a),Vector(b),w*.66,w*.66,t,5)

def bus_stop():
    box(0,0,.055,4.52,2.1,.11,stone)
    for i in range(23):
        box((i-11)*.19,1,1.22,.184,.078,2.2,rng.choice(['395c61','536967','476567']))
    for s in [-1,1]:
        for i in range(10):
            y=(i-4.5)*.198
            height=2.36-y*.19
            box(s*2.15,y,.12+height/2,.095,.193,height,'497073')
        for q in [-1,1]:
            box(2.15*s,q,.175,.365,.36,.35,stone)
            h=2.5-.19*q
            box(2.15*s,q,h*.5,.17,.165,h,trim)
        box(s*1.89,-1.06,2.33,.092,.102,.84,trim,ry=-s*.78)
        box(s*2.15,0,2.48,.165,2.52,.16,wood,-.188)
        box(s*1.42,.51,.31,.16,.43,.42,oak)
    for y in [-1,1]:box(0,y,2.45-y*.19,4.49,.18,.16,wood)
    for i in range(25):
        x=(i-12)*.2
        box(x,0,2.61,.2,2.63,.068,rng.choice([tin,'874634','b46542']),-.188)
        box(x-.084,0,2.65,.033,2.63,.046,'783725',-.188)
    for i in range(3):box(0,.35+i*.166,.535,3.54,.159,.097,'aa7046')
    box(0,.905,1.55,1.28,.086,.943,wood)
    box(0,.852,1.55,1.18,.025,.842,'e8d1a6')
    for j in range(7):box(0,.831,1.182+j*.092,1.083,.01,.012,oak)
    for j in range(6):box(-.54+j*.216,.832,1.46,.01,.01,.555,oak)
    for j in range(23):box(-.398+j*.036,.831,1.855,.022,.01,rng.uniform(.058,.093),iron)

def lookout():
    # Three flights on the south face; a braced central timber frame.
    for sx in [-1,1]:
        for sy in [-1,1]:
            box(sx*3,sy*3,.235,.89,.89,.47,stone)
            beam((sx*3,sy*3,.37),(sx*2.36,sy*2.36,10.8),.37,wood)
    for j in range(3):
        z=.45+j*3.4
        a=3-.213*j
        b=a-.213
        for sign in [-1,1]:
            box(0,a*sign,z,2*a+.42,.21,.23,wood)
            box(a*sign,0,z,.21,2*a+.42,.23,wood)
            for s in [-1,1]:
                beam((a*sign,a*s,z),(b*sign,-b*s,z+3.4),.16,wood)
                beam((a*s,a*sign,z),(-b*s,b*sign,z+3.4),.16,wood)
        d=(-1)**j
        z0=j*3.6
        for k in range(18):
            box(d*(-2.3+(k+.5)*4.6/18),-3.77,z0+.14+k*.2,.265,1.14,.11,'b58350')
        for y in [-4.3,-3.24]:
            for offset in [0,.98]:
                beam((-2.3*d,y,z0+offset+.14),(2.3*d,y,z0+3.6+offset),.14 if offset else .21,oak)
            for t in (0,.5,1):
                box(d*(t*4.6-2.3),y,z0+3.6*t+.54,.11,.11,1.05,wood)
        if j<2:
            box(2.87*d,-3.53,z0+3.54,1.16,1.8,.12,wood)
            beam((2.8*d,-2.62,z0+2.35),(3.25*d,-4.18,z0+3.48),.17,oak)
            for x in [2.4,3.4]:box(d*x,-4.36,z0+4.08,.12,.12,1.03,wood)
            for z1 in [4.1,4.55]:
                box(d*2.86,-4.36,z0+z1,1.19,.1,.11,wood)
                box(d*3.4,-3.49,z0+z1,.11,1.74,.11,wood)
    box(0,0,10.68,7.56,6.42,.24,oak)
    box(3.04,-3.77,10.68,1.47,1.16,.24,oak)
    for sign in [-1,1]:
        for i in range(8):
            x=-3.68+i*7.36/7
            if sign>0 or x<2.2:box(x,sign*3.16,11.31,.102,.11,1.04,trim)
            box(sign*3.68,x*.85,11.31,.11,.11,1.04,trim)
        for z in [11.27,11.81]:
            box(sign*3.68,0,z,.105,6.42,.104,trim)
            box(-.8 if sign<0 else 0,sign*3.16,z,5.81 if sign<0 else 7.5,.105,.104,trim)
    box(0,0,12.41,4.49,4.49,3.22,green)
    for sign in [-1,1]:
        for k in range(5):
            x=(k-2)*.82
            for side in [0,1]:
                def wall(a,z,w,h,t):
                    if side:box(2.277*sign,a,z,.075,w,h,t)
                    else:box(a,2.277*sign,z,w,.075,h,t)
                wall(x,12.89,.727,1.37,glass)
                wall(x-.4,12.89,.075,1.49,trim)
                wall(x,12.99,.742,.056,trim)
                wall(x,12.16,.82,.084,trim)
        for k in range(17):
            box((k-8)*.26,sign*2.26,11.48,.243,.064,1.25,green)
            box(sign*2.26,(k-8)*.26,11.48,.064,.243,1.25,green)
    box(1.63,-2.353,11.96,1.03,.095,2.32,oak)
    box(1.63,-2.421,12.42,.82,.052,1.08,glass)
    box(0,0,14.01,5.69,5.69,.2,wood)
    cap=[mesh.verts.new((x,y,14.1)) for x,y in [(-2.87,-2.87),(2.87,-2.87),(2.87,2.87),(-2.87,2.87)]]
    tip=mesh.verts.new((0,0,15.92))
    for j in range(4):
        face([cap[j-1],cap[j],tip],'935538')
        for k in range(7):
            a=cap[j-1].co.lerp(cap[j].co,k/7)
            beam(a,tip.co,.051,iron)
    box(0,0,15.97,.325,.325,.173,iron)

def boathouse():
    for x in [-2.86,0,2.86]:
        for y in [-3.34,-1.18,1.18,3.34]:
            box(x,y,.58,.34,.34,1.16,wood)
    box(0,0,1.07,6.28,7.12,.22,oak)
    for i in range(26):box((i-12.5)*.253,0,1.246,.244,7.35,.14,'b28c61')
    for k in range(6):
        box(0,-4.87+k*.225,.144+k*.22,2.29,.251,.108,wood)
    for s in [-1,1]:
        beam((1.09*s,-4.9,.09),(1.09*s,-3.48,1.31),.167,trim)
        box(3*s,.46,2.98,.14,5.89,3.39,blue)
        for j in range(25):
            box(3.086*s,.46+(j-12)*.232,3,.064,.221,3.36,blue)
            x=(j-12)*.24
            h=3.38+1.625*(1-abs(x)/3)
            box(x,.46+2.87*s,1.31+h*.5,.232,.124,h,blue)
        for y in [-2.415,3.34]:box(3.1*s,y,3,.17,.17,3.44,trim)
        box(s*3.14,.32,3.23,.093,1.83,1.45,glass)
        for y in [-.61,.32,1.25]:box(s*3.204,y,3.23,.06,.085,1.55,trim)
        for z in [2.49,3.23,3.97]:box(s*3.204,.32,z,.082,1.98,.088,trim)
        for j in range(19):
            y=(j-9)*.35+.46
            box(s*1.69,y,5.412,3.86,.35,.094,tin,ry=.496*s)
            box(s*1.69,y-.144,5.46,3.86,.04,.067,'843825',ry=.496*s)
        box(s*1.69,-2.91,5.41,3.86,.108,.16,trim,ry=.496*s)
        for i in range(7):box(s*(.139+i*.222),-2.518,2.788,.216,.104,2.927,'9f8465')
        box(1.61*s,-2.59,2.83,.148,.154,3.02,trim)
        for z in [1.71,3.93]:
            box(1.17*s,-2.623,z,.851,.075,.106,'82422a')
            for x in [.9,1.19,1.45]:box(s*x,-2.669,z,.05,.024,.05,iron)
        box(s*.117,-2.64,2.59,.08,.089,.235,iron)
    box(0,-2.59,4.34,3.36,.162,.178,trim)
    box(0,.46,6.35,.16,6.77,.16,'803e29')

spec={}
for i,build in enumerate((bus_stop,lookout,boathouse)):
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
    print('STATS',obj.name,triangles,min(v.co.z for v in data.vertices))
    assert triangles<6000 and abs(min(v.co.z for v in data.vertices))<.001
    assert max(obj.dimensions[:2])<=10 and min(p.area for p in data.polygons)>1e-8
    spec[obj.name]=tuple(obj.dimensions),triangles
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(OUT/(obj.name+'.glb')),export_format='GLB',use_selection=True,
                              export_yup=True,export_vertex_color='MATERIAL',export_all_vertex_colors=False)
    obj.select_set(False)
    obj.location.x=(i-1)*12
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'north.blend'))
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

