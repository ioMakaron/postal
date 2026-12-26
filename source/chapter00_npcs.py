"""Original sculpted villager meshes for the chapter 00 model sheets.
Blender 5.3.1, meters, front -Y, Z up. Run with --background --python.
"""
import bpy
import bmesh
import math
import json
from mathutils import Vector
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'characters' / 'chapter00'
SRC = ROOT / 'source' / 'chapter00' / 'villagers'
OUT.mkdir(parents=True, exist_ok=True)
SRC.mkdir(parents=True, exist_ok=True)


def color(hex_value):
    rgb = tuple(int(hex_value[i:i+2],16)/255 for i in (0,2,4))
    return tuple(v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in rgb)+(1,)


def material(name, value, rough=.78, metallic=0):
    m=bpy.data.materials.new(name)
    m.diffuse_color=color(value)
    m.use_nodes=True
    bsdf=m.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value=m.diffuse_color
    bsdf.inputs['Roughness'].default_value=rough
    bsdf.inputs['Metallic'].default_value=metallic
    return m


def signed(x,e):
    return math.copysign(abs(x)**e,x)


class ModelMesh:
    def __init__(self,name,mat,pivot=(0,0,0)):
        self.name=name
        self.mat=mat
        self.pivot=Vector(pivot)
        self.bm=bmesh.new()
        self.uv=self.bm.loops.layers.uv.new('UVMap')
        self.palette=[]
    def face(self,vs,key,uvs=None,smooth=True):
        if key not in self.palette:self.palette.append(key)
        f=self.bm.faces.new(vs)
        f.material_index=self.palette.index(key)
        f.smooth=smooth
        if uvs:
            for i,loop in enumerate(f.loops):loop[self.uv].uv=uvs[i]
        return f
    def vert(self,p):
        return self.bm.verts.new(Vector(p)-self.pivot)
    def loft(self,rows,shade):
        n=len(rows[0]);verts=[[self.vert(p) for p in row] for row in rows]
        pick=lambda j,i:shade(j,i,n) if callable(shade) else shade
        self.face(list(reversed(verts[0])),pick(0,0),[(.5+.45*math.cos(2*math.pi*i/n),.5+.45*math.sin(2*math.pi*i/n)) for i in range(n)],False)
        for j in range(len(rows)-1):
            v0=j/(len(rows)-1);v1=(j+1)/(len(rows)-1)
            for i in range(n):
                k=(i+1)%n;u0=i/n;u1=(i+1)/n
                self.face([verts[j][i],verts[j][k],verts[j+1][k],verts[j+1][i]],pick(j,i),[(u0,v0),(u1,v0),(u1,v1),(u0,v1)])
        self.face(verts[-1],pick(len(rows)-2,0),[(.5+.45*math.cos(2*math.pi*i/n),.5+.45*math.sin(2*math.pi*i/n)) for i in range(n)],False)
    def ring(self,x,y,z,w,front,back,n=20,e=.85):
        a=[i*2*math.pi/n for i in range(n)]
        return [(x+w*signed(math.sin(t),e),y-(front if math.cos(t)>0 else back)*signed(math.cos(t),e),z) for t in a]
    def profile(self,sections,shade,n=20,e=.85):
        self.loft([self.ring(*row,n,e) for row in sections],shade)
    def tube(self,centers,radii,shade,n=12,ratio=1.0):
        points=list(map(Vector,centers));rows=[]
        for i,p in enumerate(points):
            axis=(points[min(i+1,len(points)-1)]-points[max(0,i-1)]).normalized()
            hint=Vector((1,0,0)) if abs(axis.x)<.85 else Vector((0,1,0))
            u=axis.cross(hint).normalized();v=u.cross(axis).normalized()
            rows.append([p+u*radii[i]*math.cos(2*math.pi*j/n)+v*radii[i]*ratio*math.sin(2*math.pi*j/n) for j in range(n)])
        self.loft(rows,shade)
    def plate(self,outline,depth,shade):
        self.loft([outline,[(x,y+depth,z) for x,y,z in outline]],shade)
    def ellipse_front(self,center,rx,rz,depth,shade,n=20):
        x,y,z=center
        rows=[]
        for scale,offset in [(.15,-depth),(.72,-depth*.75),(1.0,-depth*.28),(1.0,0),(.68,depth*.28),(.10,depth*.45)]:
            rows.append([(x+math.sin(j*2*math.pi/n)*rx*scale,y+offset,z+math.cos(j*2*math.pi/n)*rz*scale) for j in range(n)])
        self.loft(rows,shade)
    def build(self,parent=None):
        bmesh.ops.recalc_face_normals(self.bm,faces=list(self.bm.faces))
        mesh=bpy.data.meshes.new(self.name+'Mesh')
        self.bm.to_mesh(mesh);self.bm.free();mesh.update()
        for key in self.palette:mesh.materials.append(self.mat[key])
        obj=bpy.data.objects.new(self.name,mesh);bpy.context.scene.collection.objects.link(obj)
        obj.location=self.pivot
        if parent:
            obj.parent=parent;obj.location-=parent.location
        return obj


def body_mesh(role,mat):
    m=ModelMesh('Body',mat)
    wide=[.335,.265,.255][role]
    # Tailored garment shell has distinct waist, shoulder, collar and hem rings.
    sections=[(0,.016,.60,wide*.85,.165,.16),(0,.015,.64,wide,.19,.175),(0,.00,.81,wide*.97,.20,.185),(0,-.015,1.02,wide*.95,.18,.17),(0,-.010,1.17,wide*.85,.145,.145),(0,-.006,1.25,wide*.48,.105,.115)]
    m.profile(sections,lambda j,i,n: 'shirt' if j>0 and (role!=1 or j>=3) and (i<2 or i>=n-2) else 'coat',28,.67)
    def surface_y(x,z):
        a,b=sections[0],sections[1]
        for left,right in zip(sections,sections[1:]):
            if left[2]<=z<=right[2]:a,b=left,right;break
        else:
            if z>=sections[-1][2]:a,b=sections[-2:]
        t=max(0,min(1,(z-a[2])/(b[2]-a[2])))
        y,w,front=[a[i]+(b[i]-a[i])*t for i in [1,3,4]]
        sine=min(.99,abs(x)/w)**(1/.67)
        return y-front*(max(0,1-sine*sine)**(.67/2))
    def fitted(outline,offset=.010):
        return [(x,surface_y(x,z)-offset,z) for x,y,z in outline]
    for side in (-1,1):
        # Lapels use shaped edges and contrasting lining.
        edge=[(side*.08,-.144,1.24),(side*.23,-.145,1.17),(side*.145,-.191,1.02),(side*.087,-.216,.91),(side*.087,-.200,1.15)]
        m.plate(fitted(edge,.031),.067,'lapel')
        x=side*wide*.57
        m.plate(fitted([(x-.065,0,.77),(x+.065,0,.77),(x+.067,0,.94),(x-.067,0,.94)],.032),.060,'pocket')
        m.plate(fitted([(x-.075,0,.95),(x+.075,0,.95),(x+.071,0,.91),(x,0,.885),(x-.071,0,.91)],.045),.065,'lapel')
        m.ellipse_front((x,surface_y(x,.922)-.044,.922),.014,.014,.017,'brass',12)
        # Sleeve and cuff follow the elbow and wrist, not a row of spheres.
        m.tube([(side*wide*.68,-.002,1.18),(side*wide*1.03,-.01,1.10),(side*wide*1.13,-.018,.94),(side*wide*1.10,-.036,.83),(side*wide*1.02,-.05,.75)],[.088,.118,.10,.096,.073],'sleeve',16,.88)
        m.tube([(side*wide*1.045,-.048,.80),(side*wide*1.01,-.05,.74)],[.095,.082],'cuff',16,.92)
        # Palm taper and thumb have a readable knuckle and silhouette.
        m.profile([(side*wide*1.00,-.062,.60,.037,.036,.035),(side*wide*1.025,-.067,.63,.057,.048,.045),(side*wide*1.02,-.064,.70,.065,.044,.042),(side*wide*1.00,-.05,.75,.05,.034,.033)],'fur',14,.82)
        m.tube([(side*wide*.94,-.092,.70),(side*wide*.82,-.114,.67),(side*wide*.83,-.121,.64)],[.03,.026,.014],'fur',10,.8)
        if role!=2:
            # Leg loops allow a natural taper from hip through knee into cuff.
            xx=side*wide*.43
            m.profile([(xx,.005,.14,.088,.09,.08),(xx,.015,.22,.102,.099,.085),(xx,.02,.43,.115,.11,.105),(xx,.02,.59,.133,.125,.12),(xx,.01,.68,.13,.12,.12)],'pants',18,.76)
        else:
            xx=side*.105
            m.profile([(xx,.01,.14,.054,.052,.045),(xx,.015,.22,.061,.055,.05),(xx,.01,.39,.066,.059,.054)],'fur',14)
        xx=side*(wide*.43 if role!=2 else .105)
        m.profile([(xx,-.039,.02,.114,.19,.097),(xx,-.039,.05,.115,.191,.097),(xx,-.039,.075,.113,.19,.096)],'sole',20,.68)
        m.profile([(xx,-.04,.074,.11,.188,.095),(xx,-.035,.10,.108,.174,.095),(xx,-.021,.17,.095,.123,.082),(xx,.006,.22,.091,.092,.075)],'boots',22,.7)
        for j in range(3):
            z=.151+j*.012;y=-.139+j*.019
            m.tube([(xx-.043,y,z),(xx,y-.006,z+.008),(xx+.043,y,z)],[.006,.006,.006],'lace',7)
    if role==2:
        rows=[]
        n=32
        for z,r,d in [(.26,.318,.20),(.29,.32,.205),(.44,.286,.19),(.62,.226,.16),(.72,.207,.15)]:
            ring=[]
            for i in range(n):
                theta=i*2*math.pi/n;fold=1+.04*math.cos(theta*10)
                ring.append((r*math.sin(theta)*fold,-d*math.cos(theta)*fold+.018,z))
            rows.append(ring)
        m.loft(rows,lambda j,i,n:'skirt' if i%5!=0 else 'skirt_shadow')
        m.tube([(-.15,-.045,1.235),(-.095,-.151,1.24),(.08,-.151,1.22),(.15,-.055,1.24)],[.06,.07,.07,.06],'scarf',14,.85)
        m.plate([(.035,-.168,1.20),(.15,-.152,1.19),(.135,-.226,.94),(.03,-.224,.93)],.045,'scarf')
        for i in range(5):
            x=.04+i*.019;m.tube([(x,-.224,.94),(x-.009,-.223,.90)],[.006,.005],'scarf',6)
    elif role==0:
        m.plate(fitted([(-wide*.75,0,.73),(wide*.75,0,.73),(wide*.76,0,.67),(-wide*.76,0,.67)],.017),.04,'leather')
        m.plate(fitted([(-.055,0,.712),(.055,0,.712),(.055,0,.667),(-.055,0,.667)],.027),.035,'brass')
    else:
        # Postmaster's pen and knit vest seam.
        m.tube(fitted([(.17,0,1.10),(.17,0,1.02)],.018),[.012,.012],'pen',8)
        m.ellipse_front((.17,surface_y(.17,1.108)-.017,1.108),.012,.013,.012,'brass',12)
        for i in range(6):
            z=.67+i*.08
            m.tube(fitted([(-.085,0,z),(-.055,0,z+.034),(-.02,0,z)],.001),[.0035,.0035,.0035],'seam',5)
    for i in range(4):
        z=.78+i*.091
        m.ellipse_front((0,surface_y(0,z)-.003,z),.016,.016,.012,'brass',12)
    return m.build()


def ear_mesh(m,role,side):
    if role==0:
        m.profile([(side*.205,.01,1.55,.102,.055,.056),(side*.255,.035,1.65,.112,.054,.053),(side*.286,.038,1.77,.066,.043,.039),(side*.27,.045,1.83,.012,.008,.01)],lambda j,i,n:'inner' if 2<i<n-2 and (i<7 or i>n-7) and j>0 else 'fur',16,.8)
    elif role==1:
        m.profile([(side*.197,.012,1.56,.075,.052,.05),(side*.238,.021,1.66,.102,.064,.057),(side*.234,.027,1.737,.084,.057,.051),(side*.215,.035,1.77,.025,.02,.024)],lambda j,i,n:'dark' if j>0 and (i<4 or i>n-5) else 'fur',22,.88)
    else:
        rows=[(side*.128,.025,1.55,.076,.055,.056),(side*.16,.028,1.72,.083,.061,.055),(side*.20,.042,1.92,.082,.054,.046),(side*.24,.062,2.08,.054,.043,.037),(side*.26,.08,2.15,.016,.014,.014)]
        if side>0:rows=[(x if j<2 else x+.045*(j-1),y,z if j<2 else z-.07*(j-1),w,f,b) for j,(x,y,z,w,f,b) in enumerate(rows)]
        m.profile(rows,lambda j,i,n:'inner' if j>0 and (i<5 or i>n-6) else 'fur',24,.9)


def create_head(role,mat):
    pivot=(0,0,1.27)
    m=ModelMesh('Head',mat,pivot)
    if role==0:
        rows=[(0,.01,1.22,.115,.10,.09),(0,.02,1.27,.20,.165,.15),(0,.015,1.35,.297,.22,.195),(0,.012,1.44,.345,.258,.225),(0,.01,1.53,.323,.224,.24),(0,.019,1.65,.257,.16,.205),(0,.028,1.72,.12,.09,.108)]
        m.profile(rows,lambda j,i,n:'cheek' if j<3 and (i<7 or i>n-8) else 'fur',32,.75)
        # Shaped snout cap with flared nostrils, extends from broad lower skull.
        m.ellipse_front((0,-.266,1.39),.228,.154,.107,'muzzle',30)
        m.ellipse_front((0,-.374,1.405),.153,.108,.035,'nose',28)
        for side in (-1,1):
            m.ellipse_front((side*.065,-.410,1.406),.030,.068,.013,'dark',18)
            m.tube([(side*.161,-.303,1.322),(side*.208,-.338,1.35),(side*.241,-.32,1.43)],[.047,.031,.006],'ivory',14,.9)
        # Cap's fitted crown, band and projected curved visor.
        m.profile([(0,.03,1.65,.244,.190,.205),(0,.034,1.68,.275,.21,.21),(0,.047,1.76,.256,.18,.205),(0,.05,1.79,.187,.134,.15),(0,.05,1.805,.055,.068,.061)],'cap',26,.72)
        m.plate([(-.247,-.22,1.68),(-.18,-.34,1.67),(0,-.37,1.662),(.18,-.34,1.67),(.247,-.22,1.68),(.19,-.18,1.69),(-.19,-.18,1.69)],.036,'cap_dark')
        m.tube([(-.22,-.13,1.70),(-.10,-.18,1.715),(.10,-.18,1.715),(.22,-.13,1.70)],[.009,.009,.009,.009],'cap_dark',8)
    elif role==1:
        rows=[(0,.00,1.21,.095,.10,.09),(0,.01,1.29,.17,.19,.145),(0,.01,1.36,.262,.245,.18),(0,.014,1.46,.291,.232,.235),(0,.019,1.55,.265,.193,.231),(0,.025,1.65,.218,.14,.19),(0,.03,1.71,.105,.08,.105)]
        def stripes(j,i,n):
            angle=(i+.5)*2*math.pi/n;dist=min(angle,2*math.pi-angle)
            if j<2:return 'muzzle'
            return 'dark' if .31<dist<1.78 else 'fur'
        m.profile(rows,stripes,36,.78)
        m.ellipse_front((0,-.221,1.355),.206,.128,.145,'muzzle',30)
        m.ellipse_front((0,-.367,1.365),.067,.045,.04,'nose',20)
    else:
        rows=[(0,.01,1.20,.10,.09,.09),(0,.012,1.27,.165,.155,.145),(0,.005,1.34,.265,.20,.19),(0,.012,1.45,.284,.227,.211),(0,.018,1.56,.244,.19,.2),(0,.025,1.65,.16,.112,.155),(0,.032,1.70,.065,.06,.073)]
        m.profile(rows,lambda j,i,n:'cheek' if j<3 and (i<7 or i>n-8) else 'fur',32,.82)
        m.ellipse_front((0,-.205,1.348),.196,.13,.086,'muzzle',26)
        m.ellipse_front((0,-.286,1.39),.063,.045,.025,'nose',22)
        # hair bun at the back, flattened intertwined silhouette
        m.profile([(0,.19,1.36,.095,.035,.075),(0,.225,1.40,.147,.058,.103),(0,.24,1.50,.144,.06,.102),(0,.20,1.57,.097,.05,.067)],'hair',24,.8)
    for side in (-1,1):ear_mesh(m,role,side)
    head=m.build()
    eye_y=[-.184,-.187,-.180][role]
    eye_z=[1.54,1.49,1.50][role]
    for side in (-1,1):
        x=side*(.157 if role==0 else .132)
        e=ModelMesh('EyeLeft' if side<0 else 'EyeRight',mat,(x,eye_y,eye_z))
        e.ellipse_front((x,eye_y-.009,eye_z),.103,.091,.023,'dark',24)
        e.ellipse_front((x,eye_y-.027,eye_z),.090,.067 if role<2 else .078,.018,'sclera',24)
        e.ellipse_front((x-side*.016,eye_y-.044,eye_z-.004),.038,.066,.014,'pupil',22)
        e.ellipse_front((x-side*.029,eye_y-.056,eye_z+.023),.012,.015,.006,'glint',14)
        eye=e.build(head)
        # Brows attach to the head; blinkable rings are independent meshes.
        brow=ModelMesh('BrowLeft' if side<0 else 'BrowRight',mat,pivot)
        brow.tube([(x-side*.09,eye_y-.018,eye_z+.082),(x,eye_y-.03,eye_z+.107),(x+side*.082,eye_y-.008,eye_z+.089)],[.022,.028,.018],'brow',12,.9)
        brow.build(head)
    if role==1:
        g=ModelMesh('Glasses',mat,pivot)
        for side in (-1,1):
            x=side*.132;y=eye_y-.067;z=eye_z
            pts=[(x+math.cos(a*2*math.pi/28)*.106,y,z+math.sin(a*2*math.pi/28)*.102) for a in range(29)]
            g.tube(pts,[.011]*29,'frames',9)
            g.tube([(side*.237,y,z+.03),(side*.267,-.075,z+.04),(side*.238,.027,z+.055)],[.009,.009,.009],'frames',9)
        g.tube([(-.032,eye_y-.067,eye_z+.015),(0,eye_y-.076,eye_z+.032),(.032,eye_y-.067,eye_z+.015)],[.011]*3,'frames',9)
        g.build(head)
    mouth_z=[1.293,1.303,1.285][role];mouth_y=[-.27,-.324,-.268][role]
    mouth=ModelMesh('Mouth',mat,(0,mouth_y,mouth_z))
    mouth.ellipse_front((0,mouth_y,mouth_z),.062,.019 if role!=2 else .04,.009,'mouth',20)
    if role==2:mouth.plate([(-.028,mouth_y-.012,mouth_z+.018),(.028,mouth_y-.012,mouth_z+.018),(.022,mouth_y-.012,mouth_z-.006),(-.022,mouth_y-.012,mouth_z-.006)],.008,'ivory')
    mouth.build(head)
    return head


def make_palette(role):
    species=[
        dict(fur='ae7e5d',cheek='c39070',muzzle='c58e73',nose='a86b5c',inner='a36c56',dark='4e362f',brow='654b42',coat='64684a',shirt='545454',lapel='51543d',pocket='68704d',sleeve='64674d',cuff='484d3e',pants='46443f',boots='76543d',cap='394250',cap_dark='2c333d'),
        dict(fur='dcc8aa',cheek='e2cdb2',muzzle='ead8ba',nose='393437',inner='5f5653',dark='3d3837',brow='4c423d',coat='79583e',shirt='cdbb9d',lapel='644931',pocket='816048',sleeve='c4b397',cuff='a68f73',pants='4a423b',boots='77553a'),
        dict(fur='b9a18b',cheek='cbb49b',muzzle='e6cfb0',nose='915b53',inner='bd8c80',dark='4a3935',brow='78675e',coat='6a7046',shirt='d2bda0',lapel='545d3a',pocket='747950',sleeve='687145',cuff='4e593b',pants='a38b73',boots='725241',hair='868074',scarf='684653',skirt='af9679',skirt_shadow='927d65')
    ][role]
    species.update({'brass':'b99156','sole':'302d2a','lace':'947357','leather':'503a2e','pen':'3c526b','seam':'8b7052','ivory':'f4e3ba','sclera':'f1d59d','pupil':'2b2627','glint':'fff0d9','frames':'654837','mouth':'4c2b2b'})
    return {k:material(k,v,.48 if k in ['sclera','pupil','nose'] else .88 if k not in ['brass','frames'] else .46,.25 if k in ['brass','frames'] else 0) for k,v in species.items()}


def render_views(role_name,objects):
    scene=bpy.context.scene
    scene.render.engine='CYCLES';scene.cycles.samples=6
    scene.cycles.use_denoising=True
    scene.render.resolution_x=scene.render.resolution_y=480
    scene.render.resolution_percentage=100
    scene.render.threads_mode='FIXED';scene.render.threads=6
    scene.view_settings.view_transform='Standard'
    world=bpy.data.worlds.new('Studio');scene.world=world;world.use_nodes=True
    world.node_tree.nodes['Background'].inputs[0].default_value=(.63,.60,.56,1)
    world.node_tree.nodes['Background'].inputs[1].default_value=.65
    for pos,power in [((-3,-4,5),430),((4,1,4),250)]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        l=bpy.context.object;l.data.energy=power;l.data.size=4
        l.rotation_euler=(Vector((0,0,1))-l.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=2.28
    center=Vector((0,0,1.04))
    for label,vec in [('front',(0,-1,0)),('side',(-1,0,0)),('rear',(0,1,0)),('three_quarter',(-.75,-1,.16))]:
        cam.location=center+Vector(vec).normalized()*4.1
        cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=str(SRC/f'{role_name}_{label}.png')
        bpy.ops.render.render(write_still=True)


report={}
for role,name in enumerate(('borya','semyonych','zina')):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    palette=make_palette(role)
    body=body_mesh(role,palette);head=create_head(role,palette)
    bpy.context.view_layer.update()
    objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
    triangles=0;bad=0;verts=0
    for obj in objs:
        bm=bmesh.new();bm.from_mesh(obj.data)
        triangles+=sum(max(1,len(f.verts)-2) for f in bm.faces)
        bad+=sum(not e.is_manifold for e in bm.edges)
        verts+=len(bm.verts);bm.free()
    report[name]={'triangles':triangles,'vertices':verts,'non_manifold_edges':bad,'mesh_count':len(objs),'materials':len({m.name for o in objs for m in o.data.materials})}
    bpy.ops.wm.save_as_mainfile(filepath=str(SRC/f'{name}.blend'))
    bpy.ops.object.select_all(action='DESELECT')
    for obj in objs:obj.select_set(True)
    bpy.context.view_layer.objects.active=body
    bpy.ops.export_scene.gltf(filepath=str(OUT/f'{name}.glb'),export_format='GLB',use_selection=True,export_yup=True,export_animations=False)
    print(name,report[name],flush=True)
    render_views(name,objs)
(SRC/'model_report.json').write_text(json.dumps(report,indent=2))
