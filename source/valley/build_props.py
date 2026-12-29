"""Folk roadside kit. Blender 5.3, metres. Front -Y becomes +Z.
References docs/art/references/rural_valley/v001:
01_post, 02_slope, 04_farm, 05_village, 06_forest, 07_materials.
"""
from pathlib import Path
exec((Path(__file__).parent/'vegetation_base.py').read_text(encoding="utf-8"))
mat.name="Valley | verge"
iron='423d38'
oak='74503b'

def slab(points,y,d,t):
    # CCW perimeter as viewed from the road.
    rings=[[mesh.verts.new((x,y+offset,z)) for x,z in points] for offset in (-d*.5,d*.5)]
    a,b=rings
    face(a,t)
    face(b[::-1],t,.88)
    for i in range(len(points)):
        face([a[i-1],b[i-1],b[i],a[i]],t,.83 if points[i][0]>points[i-1][0] else 1.08)

def board(x,y,z,w,d,h,t,tilt=0):
    slab([(x+u*w*.5,y0*h*.5+z+u*tilt*.5) for u,y0 in ((-1,-1),(1,-1),(1,1),(-1,1))],y,d,t)

def tube(a,b,r,s,t,n=7):
    stem(Vector(a),Vector(b),r,s,t,n)

def tack(x,y,z,r=.018):
    tube((x,y,z),(x,y-.014,z),r,r*.87,iron,6)

def pole():
    tube((0,0,0),(0,0,7.17),.143,.092,'684934',9)
    tube((-.85,0,.02),(0,0,5.97),.099,.075,'81543a',7)
    for h in (.18,.44,5.74,5.88,6.69):
        r=.155 if h<1 else (.139 if h<6 else .113)
        tube((-.02 if 5<h<6 else 0,0,h),(-.02 if 5<h<6 else 0,0,h+.064),r,r,iron,9)
    for x in (-1,1):
        tube((0,-.116,6.28),(.69*x,-.128,6.935),.035,.035,iron,5)
    board(0,-.13,6.99,2.01,.147,.147,'855f42')
    board(0,-.21,6.99,.18,.025,.146,iron)
    for x in (-.83,0,.83):
        tube((x,-.13,7.043),(x,-.13,7.35),.026,.026,iron,6)
        for h in (7.12,7.207,7.29):
            tube((x,-.13,h),(x,-.13,h+.05),.079,.054,'afc2b9',7)
        tack(x,-.207,6.99,.027)
    board(0,-.127,2.68,.202,.04,.281,'d1ac65')
    for h in (2.59,2.77):tack(0,-.148,h,.012)

def signpost():
    slab([(-.095,0),(.085,0),(.127,2.12),(-.055,2.15)],0,.17,'70513c')
    for k,(h,tilt) in enumerate(((1.46,-.047),(1.85,.068))):
        direction=1 if not k else -1
        def p(x,z):
            return direction*x+.026,h+z+x*tilt
        contour=[p(-.22,-.13),p(.58,-.13),p(.78,0),p(.58,.13),p(-.22,.13)]
        slab(contour[::direction],-.129,.107,'ba936b' if k else 'af855b')
        for z in (-.052,.065):
            a,b=p(.11,z),p(.55,z)
            board((a[0]+b[0])/2,-.185,(a[1]+b[1])/2,.44,.007,.012,'906743',direction*(b[1]-a[1]))
        for z in (-.072,.075):tack(.036,-.185,h+z,.022)

def logs():
    for x in (-.74,.74):board(x,0,.043,.15,.86,.086,'624633')
    for j in range(5):
        for i in range(9-j):
            x=(i-(8-j)/2)*.226
            h=.19+j*.193
            r=rng.uniform(.102,.114)
            y=rng.uniform(-.476,-.368)
            tube((x,.412,h),(x,y,h),r,r,rng.choice(['734831','543c31','644128','81633f']),7)
            tube((x,y+.003,h),(x,y-.008,h),r*.84,r*.83,rng.choice(['d4a467','daa96d','b97c42']),7)
            if (i+j)%3==0:
                tube((x,y-.006,h),(x,y-.012,h),.033,.033,'ab6536',5)

def rail():
    for x in (-1.92,0,1.92):
        slab([(x-.08,0),(x+.08,0),(x+.08,1.123),(x-.08,1.15)],0,.156,'987253')
    for h,slope in ((.365,-.048),(.879,.031)):
        board(0,-.116,h,4,.083,.162,'a88561',slope)
        for x in (-1.92,0,1.92):
            tack(x,-.16,h+slope*x/4)
    for x in (-1.92,0,1.92):
        board(x,-.082,.182,.16,.011,.364,'704d37')

def sunflowers():
    for x,y,H,yaw in [(-.55,.09,1.59,-.41),(-.29,-.19,1.31,.1),(.025,.153,1.97,-.19),(.335,-.12,1.63,.32),(.571,.153,1.82,.38)]:
        u=Vector((cos(yaw),sin(yaw),0))
        forward=Vector((sin(yaw),-cos(yaw),0))
        top=Vector((x,y,H))
        tube((x,y,0),top,.022,.015,'5e702b',5)
        for i in range(5):
            stem_point=Vector((x,y,H*(.22+i*.147)))
            branch=radial(i*2.39+yaw)
            side=radial(i*2.39+yaw+tau/4)
            tip=stem_point+.29*branch+Vector((0,0,-.038))
            ridge=stem_point+.138*branch+Vector((0,0,.063))
            c=rng.choice(['778133','6b7826','8b913e'])
            for sign in (-1,1):
                edge=ridge+side*.105*sign-Vector((0,0,.045))
                points=[stem_point,ridge,tip,edge]
                face([mesh.verts.new(p) for p in points[::sign]],c)
                face([mesh.verts.new(p) for p in points[::-sign]],c,.82)
        axis=(forward-Vector((0,0,.21))).normalized()
        v=axis.cross(u)
        tube(top-axis*.04,top+axis*.05,.115,.106,'683e1c',10)
        tube(top+axis*.048,top+axis*.061,.083,.076,'462b1a',9)
        for k in range(12):
            angle=k*tau/12
            out=u*cos(angle)+v*sin(angle)
            side=v*cos(angle)-u*sin(angle)
            points=[top+.088*out,top+.139*out-.043*side,top+out*rng.uniform(.183,.216)+axis*.023,top+.139*out+.043*side]
            face([mesh.verts.new(p) for p in points],rng.choice(['f5ab16','f9c51a','ef9812']))
            face([mesh.verts.new(p) for p in points[::-1]],'d9860e')

spec={}
for i,build in enumerate((pole,signpost,logs,rail,sunflowers)):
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
    assert triangles<3000 and abs(min(v.co.z for v in data.vertices))<.001
    if obj.name=='rail':assert abs(obj.dimensions.x-4)<.001
    spec[obj.name]=tuple(obj.dimensions),triangles
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(OUT/(obj.name+'.glb')),export_format='GLB',use_selection=True,
                              export_yup=True,export_vertex_color='MATERIAL',export_all_vertex_colors=False)
    obj.select_set(False)
    obj.location.x=(i-2)*3.6
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'props.blend'))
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
