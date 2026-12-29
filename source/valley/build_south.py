"""Blender 5.3. Rural Valley plate 08_landmarks.png, bottom rows.
Blender -Y front, Z up. Godot +Z front, Y up. One material/mesh per GLB.
"""
from pathlib import Path
from math import pi
exec((Path(__file__).parent/'vegetation_base.py').read_text(encoding="utf-8"))
mat.name="South | timber and iron"
rng.seed(15321)
iron="493734"
rust="994e2e"
beam="75503a"
plank="ba8956"
trim="e4b979"
glass="31404a"
def block(points,y,d,t):
    a,b=[[mesh.verts.new((x,y+offset,z)) for x,z in points] for offset in (-d*.5,d*.5)]
    face(a,t)
    face(b[::-1],t,.9)
    for i in range(len(a)):
        face([a[i-1],b[i-1],b[i],a[i]],t)
def rect(x,y,z,w,d,h,t):
    block([(x+sx*w/2,z+sz*h/2) for sx,sz in ((-1,-1),(1,-1),(1,1),(-1,1))],y,d,t)
def rod(a,b,r,t,n=6):
    stem(Vector(a),Vector(b),r,r,t,n)
def band(a,b,y,w,d,t):
    u=Vector(b)-Vector(a)
    k=Vector((-u.y,u.x)).normalized()*w/2
    block([Vector(a)-k,Vector(b)-k,Vector(b)+k,Vector(a)+k],y,d,t)
def window(x,y,z,w=1,h=1):
    rect(x,y,z,w,.16,h,trim)
    rect(x,y-.092,z,w-.145,.04,h-.145,glass)
    rect(x,y-.118,z,.061,.034,h,plank)
    rect(x,y-.118,z,w,.034,.064,plank)
    rect(x,y-.071,z-h*.5,w+.16,.23,.087,beam)

def windpump():
    # Concrete pads, four tapered steel legs, angle braces, ladder.
    def foot(k,h):
        u=1.86-(h-.36)*.142
        return (u*(1,1,-1,-1)[k%4],u*(-1,1,1,-1)[k%4],h)
    for k in range(4):
        x,y,_=foot(k,.36)
        rect(x,y,.23,.72,.72,.46,"868477")
        rect(x,y,.49,.5,.5,.084,rust)
        rod(foot(k,.43),foot(k,10.82),.094,rust,5)
        for h,v in zip([.67,3.8,7.1,9.25],[3.8,7.1,9.25,10.78]):
            rod(foot(k,h),foot(k+1,h),.075,iron,5)
            rod(foot(k,h),foot(k+1,v),.048,rust,5)
            rod(foot(k+1,h),foot(k,v),.048,iron,5)
    rect(0,0,7.38,2.4,2.4,.15,beam)
    for x in [-.25,.25]:
        rect(x,-.86,3.74,.073,.067,7.46,iron)
    for j in range(21):rect(0,-.86,.24+.34*j,.52,.056,.055,rust)
    rect(0,0,10.79,.93,.87,.61,iron)
    rod((0,.1,10.85),(0,-.97,10.85),.162,rust,10)
    # Rudder and red sheeting.
    for s in [-1,1]:
        band((0,10.85),(5.5,10.85+s*.74),.23,.09,.08,iron)
    block([(3.58,10.39),(5.65,9.82),(5.65,11.88),(3.58,11.31),(3.36,10.85)],.26,.105,"ae4027")
    for x in [3.7,4.54,5.48]:rect(x,.177,10.85,.055,.067,.98+(x-3.7)*.49,"72352a")
    # Rotating vertices in Godot have Z>1 and Y>7.5.
    def rotor_point(a,r):
        return r*cos(a),10.85+r*sin(a)
    for j in range(18):
        t=tau*j/18
        for radius in [1.01,2.42]:
            band(rotor_point(t,radius),rotor_point(t+tau/18,radius),-1.144,.063,.064,iron)
        band((0,10.85),rotor_point(t,2.68),-1.195,.06,.065,rust)
        block([rotor_point(t-.074,1.05),rotor_point(t-.096,3.1),
               rotor_point(t+.13,3.1),rotor_point(t+.065,1.05)],-1.25,.073,
               rng.choice(["acc1c2","c3c4bc","adb3af","939d9f"]))
        band(rotor_point(t-.074,1.06),rotor_point(t-.096,3.1),-1.296,.036,.035,"5c6969")
    rod((0,-1.035,10.85),(0,-1.42,10.85),.378,rust,12)
    rod((0,-1.41,10.85),(0,-1.53,10.85),.216,iron,12)
    rod((0,-1.53,10.85),(0,-1.62,10.85),.141,"c99561",8)

def elevator():
    # Tower and siding on all four faces, asymmetric wings.
    roof="3b594d"
    rect(0,0,.235,11.16,7.63,.47,"8c8173")
    block([(-2,.41),(2,.41),(2,10.84),(0,12.42),(-2,10.84)],0,7.52,"b47734")
    for s in [-1,1]:
        for j in range(16):
            x=-1.875+j*.25
            top=12.32-abs(x)*.79
            rect(x,s*3.788,(top+.4)/2,.234,.068,top-.4,rng.choice(["d29b4a","cf8b3c","dca052","bd8034"]))
        for j in range(23):
            rect(s*2.02,-3.55+j*.323,7.3,.063,.306,7,"ac7537")
        for x in [-1.97,1.97]:rect(x,s*3.81,5.62,.145,.154,10.47,beam)
        band((0,12.48),(s*2.33,10.64),0,.22,8.36,roof)
        for j in range(13):
            band((0,12.59),(s*2.33,10.75),-4.03+j*.67,.061,.069,"668071")
        band((0,12.48),(s*2.33,10.64),-4.19,.18,.11,plank)
        top=5.32 if s<0 else 6.35
        contour=[(s*2,.4),(s*5.49,.4),(s*5.49,3.18),(s*2,top)]
        block(contour[::s],0,7.44,"9f6b3d")
        for j in range(14):
            x=2.125+.248*j
            z=top-(x-2)*(top-3.18)/3.49
            rect(s*x,-3.75,(z+.4)/2,.237,.08,z-.4,rng.choice(["be8b49","b27739","a77340","be8240"]))
        band((s*1.95,top+.15),(s*5.82,3.13),0,.2,8.23,roof)
        for j in range(14):
            band((s*1.95,top+.265),(s*5.82,3.245),-4+j*.61,.064,.071,"637d6e")
        band((s*1.95,top+.15),(s*5.82,3.13),-4.145,.17,.1,beam)
        rect(s*5.48,0,1.86,.18,7.73,2.95,beam)
        for j in range(19):
            rect(s*5.575,-3.56+j*.395,1.79,.05,.36,2.69,"966337")
        window(s*.89,-3.86,10.08,.88,1.03)
        window(s*3.77,-3.84,2.04,1.24,1.18)
    rect(0,0,12.59,.195,8.38,.16,"485948")
    for i in range(16):
        rect(-1.45+i*.194,-3.91,1.989,.185,.16,3.60,"755035")
    for x in [-1.59,0,1.59]:rect(x,-4.01,1.98,.129,.15,3.71,"573b29")
    for z in [.31,1.96,3.68]:
        rect(0,-4.016,z,3.34,.12,.153,plank)
    for s in [-1,1]:
        band((0,.39),(s*1.5,1.91),-4.053,.109,.114,beam)
    rect(0,-4.04,3.91,3.68,.31,.16,"65523b")
    rect(0,-3.92,.109,3.35,.49,.218,"796c60")

def windmill():
    def ring(r,z):
        return [mesh.verts.new((cos(tau*(k+.5)/8)*r,sin(tau*(k+.5)/8)*r,z)) for k in range(8)]
    def shell(r,z,s,h,t):
        low,high=ring(r,z),ring(s,h)
        for k in range(8):
            face([low[k-1],low[k],high[k],high[k-1]],t)
        face(low[::-1],t)
        face(high,t)
    shell(4.36,0,4.27,.49,"897768")
    def radius(z):return 4.12-.13*z
    for j in range(39):
        z=.47+.24*j
        shell(radius(z)+.044,z,radius(z+.24),z+.24,rng.choice(["9c7450","96704d","976746","996e4e"]))
    for k in range(8):
        d=radial((k+.5)*tau/8)
        rod(d*4.12+Vector((0,0,.4)),d*2.85+Vector((0,0,9.82)),.094,beam,5)
    for z in [1,3.8,7.23,9.65]:
        shell(radius(z)+.095,z,radius(z)+.085,z+.097,beam)
    for j in range(9):
        z=9.81+j*.24
        r=3.38-j*.207
        shell(r,z,r-.26,z+.24,rng.choice(["443632","554037","5d4942"]))
    shell(1.59,11.97,.2,12.76,"473933")
    rod((0,0,12.75),(0,0,13.07),.13,beam,8)
    for x,z in [(-.33,4.6),(.27,7.95)]:
        window(x,-radius(z)*.924-.062,z,1.14,1.31)
    for i in range(9):
        rect(-.64+.16*i,-3.78,1.534,.153,.213,2.28,beam)
    for x in [-.79,.79]:rect(x,-3.828,1.56,.127,.27,2.49,plank)
    for z in [.54,2.6]:rect(0,-3.93,z,1.55,.09,.16,"503624")
    rect(0,-3.79,2.838,1.93,.493,.179,iron)
    rect(.47,-3.941,1.47,.117,.12,.113,trim)
    rect(0,-3.84,.19,1.97,.5,.38,"756453")
    rod((0,-1.96,10.54),(0,-4.034,10.54),.23,iron,10)
    # Rotating vertices in Godot have Z>4.1 and Y>3.
    for j in range(4):
        t=tau*(j+.5)/4
        def p(a,b):return a*cos(t)-b*sin(t),10.54+a*sin(t)+b*cos(t)
        band(p(0,0),p(6.95,0),-4.40,.226,.194,beam)
        band(p(.34,0),p(6.95,0),-4.511,.102,.056,plank)
        for s in [-1,1]:
            band(p(1.49,s*.76),p(6.95,s*.76),-4.4,.102,.154,trim)
        for n in range(11):
            a=1.5+n*.539
            band(p(a,-.798),p(a,.798),-4.352,.097,.083,plank)
        rod((p(.85,0)[0],-4.51,p(.85,0)[1]),(p(.85,0)[0],-4.586,p(.85,0)[1]),.086,iron,6)
    rod((0,-4.121,10.54),(0,-4.589,10.54),.393,rust,8)
    rod((0,-4.58,10.54),(0,-4.77,10.54),.208,iron,8)
    rod((0,-4.759,10.54),(0,-4.82,10.54),.133,trim,8)


spec={}
for i,build in enumerate((windpump,elevator,windmill)):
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
    assert triangles<6000 and abs(min(v.co.z for v in data.vertices))<.001
    assert min(f.area for f in data.polygons)>1.e-7
    spec[obj.name]=tuple(obj.dimensions),triangles
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(OUT/(obj.name+'.glb')),export_format='GLB',use_selection=True,
                              export_yup=True,export_vertex_color='MATERIAL',export_all_vertex_colors=False)
    obj.select_set(False)
    obj.location.x=(i-1)*15
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'south.blend'))
for name,(dims,count) in spec.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(OUT/(name+'.glb')))
    objects=[o for o in bpy.context.scene.objects if o.type=='MESH']
    assert len(objects)==1
    obj=objects[0]
    assert len(obj.data.materials)==len(obj.data.color_attributes)==1
    assert len(obj.data.polygons)==count
    assert (Vector(dims)-obj.dimensions).length<.001
    assert min(f.area for f in obj.data.polygons)>1.e-7
    print('EXTENTS',name,[(round(min(v.co[i] for v in obj.data.vertices),4),round(max(v.co[i] for v in obj.data.vertices),4)) for i in [0,2,1]])
    print('CHECK',name,tuple(round(dims[i],3) for i in [0,2,1]),count)


