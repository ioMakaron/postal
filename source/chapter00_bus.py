"""Original rural bus mesh, model sheet chapter_00_region/v001.png.
Blender 5.3.1; meters; front +Y (Godot -Z), open right-side passenger door.
"""
import bpy,bmesh,math,json,random
from mathutils import Vector
from pathlib import Path
ROOT=Path(__file__).resolve().parent.parent
SRC=ROOT/'source/chapter00/bus';SRC.mkdir(parents=True,exist_ok=True)
OUT=ROOT/'environment/models/chapter00/bus.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
rng=random.Random(19053)

def mat(name,c,rough=.72,metal=0,alpha=1):
 rgb=tuple(int(c[i:i+2],16)/255 for i in [0,2,4]);rgb=tuple(v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in rgb)
 m=bpy.data.materials.new(name);m.diffuse_color=(*rgb,alpha);m.use_nodes=True
 node=m.node_tree.nodes.get('Principled BSDF');node.inputs['Base Color'].default_value=m.diffuse_color;node.inputs['Roughness'].default_value=rough;node.inputs['Metallic'].default_value=metal;node.inputs['Alpha'].default_value=alpha
 if alpha<1:m.surface_render_method='DITHERED'
 return m
M={'blue':mat('Faded patrol blue','3b566c',.68,.22),'cream':mat('Ivory enamel','c4b79c',.64,.18),'wear':mat('Exposed oxidized steel','755743',.91,.24),'rubber':mat('Old rubber','2e2f2c',.95),'metal':mat('Mottled steel','686963',.53,.62),'rim':mat('Wheel enamel','8d6950',.7,.28),'glass':mat('Window glass','9aacaa',.23,.05,.25),'dark':mat('Graphite trim','363a37',.89),'seat':mat('Bus upholstery','82614d',.87),'seam':mat('Seat seams','5d4435',.86),'floor':mat('Dark ribbed flooring','555851',.92),'yellow':mat('Handrails','b4a05a',.67,.24),'red':mat('Rear lamps','854736',.40,.1),'light':mat('Headlights','e0d7b6',.3,.16),'dash':mat('Dashboard','464b49',.91),'paper':mat('Timetable placard','e1d7bc',.91),'liner':mat('Cabin liner','9c998b',.84)}

class MeshMaker:
 def __init__(self,name,origin=(0,0,0)):
  self.name=name;self.origin=Vector(origin);self.bm=bmesh.new();self.palette=[];self.uv=self.bm.loops.layers.uv.new('UVMap')
 def add(self,points,faces,key,smooth=False):
  vs=[self.bm.verts.new(Vector(p)-self.origin) for p in points]
  if key not in self.palette:self.palette.append(key)
  for indices in faces:
   f=self.bm.faces.new([vs[i] for i in indices]);f.material_index=self.palette.index(key);f.smooth=smooth
   for loop in f.loops:
    p=loop.vert.co;loop[self.uv].uv=(p.x*.5+p.y*.26,p.z*.5+p.y*.13)
 def quad(self,a,b,c,d,key,smooth=False):self.add([a,b,c,d],[[0,1,2,3]],key,smooth)
 def loft(self,rows,key,smooth=True):
  n=len(rows[0]);f=[list(reversed(range(n)))];
  for j in range(len(rows)-1):
   for i in range(n):a=j*n+i;b=j*n+(i+1)%n;f.append([a,b,b+n,a+n])
  f.append(list(range(n*(len(rows)-1),n*len(rows))))
  self.add([p for row in rows for p in row],f,key,smooth)
 def box(self,p,d,key,bevel=.0):
  x,y,z=p;hx,hy,hz=(v*.5 for v in d)
  if bevel:
   rows=[];n=16
   for zz,s in [(z-hz,.82),(z-hz+bevel,1),(z+hz-bevel,1),(z+hz,.82)]:
    row=[]
    for i in range(n):
     a=i*2*math.pi/n;u=math.copysign(abs(math.cos(a))**.35,math.cos(a));v=math.copysign(abs(math.sin(a))**.35,math.sin(a));row.append((x+hx*u*s,y+hy*v*s,zz))
    rows.append(row)
   self.loft(rows,key,True)
  else:
   points=[(x+u*hx,y+v*hy,z+w*hz) for u,v,w in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]];self.add(points,[[0,3,2,1],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]],key)
 def tube(self,centers,radii,key,n=12):
  pts=[Vector(p) for p in centers];rows=[]
  for i,p in enumerate(pts):
   axis=(pts[min(len(pts)-1,i+1)]-pts[max(i-1,0)]).normalized();hint=Vector((1,0,0)) if abs(axis.x)<.85 else Vector((0,1,0));u=axis.cross(hint).normalized();v=u.cross(axis).normalized();rows.append([p+radii[i]*(u*math.cos(j*2*math.pi/n)+v*math.sin(j*2*math.pi/n)) for j in range(n)])
  self.loft(rows,key)
 def build(self):
  bmesh.ops.recalc_face_normals(self.bm,faces=list(self.bm.faces));me=bpy.data.meshes.new(self.name+'Mesh');self.bm.to_mesh(me);self.bm.free();me.update()
  for k in self.palette:me.materials.append(M[k])
  o=bpy.data.objects.new(self.name,me);bpy.context.scene.collection.objects.link(o);o.location=self.origin;return o

body=MeshMaker('BusShell');glass=MeshMaker('BusGlass');detail=MeshMaker('BusHardware');inside=MeshMaker('BusCabin')
# The width rolls around the nose and tail; the lower skirt follows actual wheel apertures.
def width(y):return 1.22-.14*max(0,(abs(y)-3.84)/.42)**1.5
def front_y(z):return 4.22-.16*max(0,z-1.6)
def rear_y(z):return -4.22+.055*max(0,z-1.6)

def arch_bottom(y):
 h=.65
 for center in [-2.56,2.64]:
  dy=abs(y-center)
  if dy<.56:h=max(h,.48+math.sqrt(max(0,.56**2-dy**2)))
 return h

def side_strip(side,ys,zlow,zhigh,key):
 for a,b in zip(ys,ys[1:]):
  mid=(a+b)*.5
  if side>0 and 2.54<mid<3.86:continue
  xa=side*width(a);xb=side*width(b)
  za=zlow(a) if callable(zlow) else zlow;zb=zlow(b) if callable(zlow) else zlow
  body.quad((xa,a,za),(xb,b,zb),(xb,b,zhigh),(xa,a,zhigh),key,True)
  # return flange turns the outer panel into a readable thickness at the bottom
  body.quad((xa,a,za),(xa-side*.045,a,za),(xb-side*.045,b,zb),(xb,b,zb),key)
ys=sorted(set([-4.22+i*8.44/84 for i in range(85)]+[-3.86,-2.54,2.54,3.86]))
for side in [-1,1]:
 side_strip(side,ys,arch_bottom,1.42,'blue')
 side_strip(side,ys,1.42,1.59,'cream')
 side_strip(side,ys,2.63,2.77,'cream')
 # belt molding and narrow raised rubbing strip
 for a,b in zip(ys,ys[1:]):
  if side>0 and 2.54<(a+b)/2<3.86:continue
  detail.tube([(side*(width(a)+.012),a,1.43),(side*(width(b)+.012),b,1.43)],[.018,.018],'dark',6)
 # Windows as distinct recessed panels with rubber surrounds.
 bay_edges=[-4.1,-3.02,-1.89,-.76,.37,1.50,2.54,3.86,4.14]
 for a,b in zip(bay_edges,bay_edges[1:]):
  if side>0 and 2.53<a<3.87:continue
  xa=side*(width(a)-.018);xb=side*(width(b)-.018)
  glass.quad((xa,a+.047,1.59),(xb,b-.047,1.59),(xb,b-.047,2.64),(xa,a+.047,2.64),'glass')
  for edge in [a,b]:detail.box((side*width(edge),edge,2.11),(.065,.064,1.12),'dark',.006)
  detail.box((side*width((a+b)/2),(a+b)/2,1.60),(.056,b-a,.056),'dark',.008)
  detail.box((side*width((a+b)/2),(a+b)/2,2.63),(.056,b-a,.056),'dark',.008)
  if b-a>.8 and b<2.6:
   detail.box((side*width((a+b)/2),(a+b)/2,2.11),(.045,.037,1.02),'metal',.007)
 for center in [-2.56,2.64]:
  points=[(side*1.235,center+.56*math.cos(i*math.pi/24),.48+.56*math.sin(i*math.pi/24)) for i in range(25)]
  for a,b in zip(points,points[1:]):detail.tube([a,b],[.018,.018],'dark',7)
 # Light scratches and repaired panels, shallow geometry on the lower skirt.
 for i in range(42):
  y=rng.uniform(-3.8,3.8);z=rng.uniform(.75,1.39)
  if z<arch_bottom(y)+.07 or side>0 and 2.54<y<3.86:continue
  w=rng.uniform(.027,.16);h=rng.uniform(.009,.058);x=side*(width(y)+.006)
  detail.add([(x,y-w,z),(x,y+w*.45,z-.005),(x,y+w,z+h*.23),(x,y+w*.28,z+h),(x,y-w*.58,z+h*.62)],[[0,1,2,3,4]],'wear')
 # baggage hatch and etched seam
 for z in [1.01,1.08]:detail.box((side*1.234,-.74,z),(.035,.65,.016),'dark',.004)
 detail.box((side*1.245,-.74,1.09),(.03,.16,.042),'metal',.005)
# Front and rear rounded corners with a banded body, broad windshield and visible pillars.
for end in [-1,1]:
 fy=front_y if end>0 else rear_y
 for z0,z1,key in [(.65,1.42,'blue'),(1.42,1.59,'cream'),(2.64,2.89,'cream')]:
  for i in range(16):
   a=-1.10+i*2.20/16;b=-1.10+(i+1)*2.20/16
   body.quad((a,fy(z0)-end*.05*(abs(a)/1.1)**5,z0),(b,fy(z0)-end*.05*(abs(b)/1.1)**5,z0),(b,fy(z1)-end*.05*(abs(b)/1.1)**5,z1),(a,fy(z1)-end*.05*(abs(a)/1.1)**5,z1),key,True)
 for side in [-1,1]:
  a=side*.035;b=side*1.065
  glass.quad((a,fy(1.59)-end*.015,1.59),(b,fy(1.59)-end*.055,1.59),(b,fy(2.64)-end*.055,2.64),(a,fy(2.64)-end*.015,2.64),'glass')
  detail.tube([(side*1.08,fy(1.59)-end*.046,1.59),(side*1.08,fy(2.64)-end*.046,2.64)],[.05,.05],'cream',10)
 detail.tube([(0,fy(1.59),1.59),(0,fy(2.64),2.64)],[.035,.035],'dark',8)
 for z in [1.59,2.64]:detail.tube([(-1.07,fy(z),z),(1.07,fy(z),z)],[.035,.035],'dark',8)
 detail.box((0,end*4.29,.775),(2.38,.20,.205),'dark',.04)
# Front running lights, grille, license plate and windshield wipers.
for side in [-1,1]:
 x=side*.80
 detail.tube([(x,4.25,1.14),(x,4.305,1.14)],[.17,.155],'metal',32)
 detail.tube([(x,4.31,1.14),(x,4.345,1.14)],[.134,.124],'light',32)
 detail.box((side*1.00,4.28,.96),(.17,.05,.084),'rim',.014)
 detail.tube([(side*.12,4.22,1.65),(side*.40,4.16,2.01)],[.014,.011],'dark',8)
 detail.tube([(side*.40,4.16,2.01),(side*.69,4.13,2.31)],[.012,.012],'dark',7)
 detail.tube([(side*1.15,3.97,2.30),(side*1.44,4.12,2.35)],[.026,.026],'metal',9)
 detail.box((side*1.46,4.12,2.35),(.19,.10,.34),'dark',.02)
 detail.box((side*.83,-4.27,1.17),(.19,.075,.34),'red',.02)
for i in range(8):detail.box((0,4.276,.94+i*.039),(.94,.034,.023),'dark',.004)
detail.box((0,4.285,.84),(.37,.035,.105),'paper',.008)
detail.box((0,-4.27,.85),(.36,.035,.10),'paper',.008)
# Roof cap curves transversely from the gutter to the crown.
for j in range(42):
 a=-4.25+j*8.50/42;b=-4.25+(j+1)*8.50/42
 for i in range(16):
  u=-1+i/8;v=-1+(i+1)/8
  def roof_pos(y,t):
   w=width(y)+.035;z=2.74+.23*math.sqrt(max(0,1-t*t));return (w*t,y,z)
  body.quad(roof_pos(a,u),roof_pos(a,v),roof_pos(b,v),roof_pos(b,u),'cream',True)
  # pale ceiling liner for first-person shots
  if abs(u)<.9:inside.quad(Vector(roof_pos(a,u))-Vector((0,0,.055)),Vector(roof_pos(b,u))-Vector((0,0,.055)),Vector(roof_pos(b,v))-Vector((0,0,.055)),Vector(roof_pos(a,v))-Vector((0,0,.055)),'liner',True)
for y in [-1.7,1.55]:detail.box((0,y,2.99),(.58,.75,.045),'cream',.019)
# Open folding door, visible hinges and steps at the right-front entrance.
for i in range(2):
 x=1.13+i*.096;y=3.79-i*.08
 detail.box((x,y,1.52),(.095,.095,1.75),'cream',.008)
 detail.box((x,y-.085,2.51),(.095,.24,.14),'cream',.008)
 detail.box((x,y-.085,.97),(.095,.24,.25),'blue',.008)
 glass.quad((x,y-.20,1.13),(x,y+.01,1.13),(x,y+.01,2.47),(x,y-.20,2.47),'glass')
for i in range(3):inside.box((1.40+i*.23,3.36,.61-i*.18),(.25,.86,.16),'floor',.006)
# Connected folding step carriers, covering the open space between treads.
for y in [2.94,3.78]:
 detail.add([(1.24,y,.73),(1.54,y,.73),(1.54,y,.54),(1.77,y,.54),(1.77,y,.36),(1.99,y,.36),(1.99,y,.13),(1.24,y,.13)],[[0,1,2,3,4,5,6,7]],'metal')
for y in [-2.56,2.64]:
 detail.tube([(-1.04,y,.48),(1.04,y,.48)],[.083,.083],'metal',14)
 for side in (-1,1):
  inside.box((side*.97,y,.89),(.47,1.11,.34),'liner',.08)
for side in (-1,1):detail.box((side*.77,0,.51),(.15,7.77,.16),'dark',.023)
# Actual cabin layout; collision envelopes are still maintained in Godot.
inside.box((0,0,.67),(2.44,8.48,.23),'floor',.015)
for x in [-.94,.94]:inside.box((x,0,.84),(.46,7.8,.07),'liner')
for y in [-3.6+i*.12 for i in range(61)]:inside.box((0,y,.787),(.64,.014,.009),'dark')
for side in [-1,1]:
 for i in range(4):
  y=1.95-i*1.30
  for x in [side*.47,side*.93]:
   inside.box((x,y,1.17),(.43,.45,.17),'seat',.056)
   inside.box((x,y-.22,1.47),(.43,.13,.53),'seat',.055)
   for xx in [x-.13,x+.13]:detail.box((xx,y,1.267),(.008,.34,.009),'seam',.003)
   detail.tube([(x,y,.80),(x,y,1.10)],[.040,.04],'metal',10)
  detail.tube([(side*.45,y,2.59),(side*.45,y-1.18,2.59)],[.026,.026],'yellow',12)
 for y in [2.72,-.16,-3.64]:detail.tube([(side*.36,y,.81),(side*.36,y,2.64)],[.026,.026],'yellow',12)
inside.box((-.67,3.35,1.19),(.53,.54,.19),'seat',.068)
inside.box((-.67,3.07,1.52),(.52,.15,.56),'seat',.064)
inside.box((0,3.93,1.27),(2.14,.46,.36),'dash',.045)
for x in [-.83,-.65,-.47]:
 detail.tube([(x,3.72,1.45),(x,3.68,1.45)],[.073,.07],'dark',20)
 detail.tube([(x,3.67,1.45),(x,3.65,1.45)],[.057,.057],'paper',20)
 detail.tube([(x,3.644,1.425),(x+.025,3.644,1.465)],[.005,.003],'red',6)
detail.tube([(-.67,3.70,1.48),(-.67,3.56,1.67)],[.045,.04],'dark',12)
center=Vector((-.67,3.55,1.68));pts=[center+Vector((math.cos(a*2*math.pi/32)*.20,math.sin(a*2*math.pi/32)*.20,0)) for a in range(33)];detail.tube(pts,[.022]*33,'dark',10)
for angle in (0,2*math.pi/3,4*math.pi/3):detail.tube([center,center+Vector((math.cos(angle)*.18,math.sin(angle)*.18,0))],[.017,.015],'dark',8)
detail.box((.28,3.70,1.46),(.37,.15,.16),'dark',.018)
for i in range(5):detail.box((.15+i*.035,3.61,1.46),(.015,.009,.06),'metal',.004)
inside.box((0,3.93,2.33),(.62,.034,.26),'paper',.012)
body.build();glass.build();detail.build();inside.build()
# Four tires with actual tread shoulder, capped hub and lug nuts. Each wheel
# has its own origin so the intro can animate mechanical rotation without colliders.
for xsign,label in [(-1,'L'),(1,'R')]:
 for y,axle in [(2.64,'F'),(-2.56,'R')]:
  p=(xsign*1.17,y,.48);wheel=MeshMaker('Wheel'+axle+label,p)
  rows=[]
  for dx,r in [(-.20,.36),(-.19,.43),(-.13,.475),(-.07,.493),(.07,.493),(.13,.475),(.19,.43),(.20,.36)]:
   rows.append([(p[0]+xsign*dx,p[1]+r*math.cos(i*2*math.pi/40),p[2]+r*math.sin(i*2*math.pi/40)) for i in range(40)])
  wheel.loft(rows,'rubber')
  wheel.tube([(p[0]+xsign*.19,y,.48),(p[0]+xsign*.225,y,.48)],[.29,.285],'rim',36)
  wheel.tube([(p[0]+xsign*.226,y,.48),(p[0]+xsign*.25,y,.48)],[.15,.135],'metal',28)
  for i in range(8):
   a=i*2*math.pi/8;yy=y+.19*math.cos(a);zz=.48+.19*math.sin(a)
   wheel.tube([(p[0]+xsign*.225,yy,zz),(p[0]+xsign*.245,yy,zz)],[.022,.021],'metal',8)
  for i in range(28):
   a=i*2*math.pi/28;d=.492;yy=y+d*math.cos(a);zz=.48+d*math.sin(a)
   theta=a+math.pi/2;wheel.tube([(p[0]-.10,yy,zz),(p[0]+.10,yy+.018*math.cos(theta),zz+.018*math.sin(theta))],[.009,.009],'rubber',5)
  wheel.build()

bpy.context.view_layer.update();objects=[o for o in bpy.context.scene.objects if o.type=='MESH']
report={'triangles':sum(sum(len(f.vertices)-2 for f in o.data.polygons) for o in objects),'meshes':len(objects),'materials':len(M),'length':8.6,'width':2.5,'height':3.0,'wheel_nodes':['WheelFL','WheelFR','WheelRL','WheelRR']}
(SRC/'model_report.json').write_text(json.dumps(report,indent=2));print(report,flush=True)
bpy.ops.wm.save_as_mainfile(filepath=str(SRC/'bus.blend'))
bpy.ops.object.select_all(action='DESELECT')
for o in objects:o.select_set(True)
bpy.context.view_layer.objects.active=objects[0]
bpy.ops.export_scene.gltf(filepath=str(OUT),export_format='GLB',use_selection=True,export_yup=True,export_animations=False)
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=6;scene.cycles.use_denoising=True;scene.render.threads_mode='FIXED';scene.render.threads=6
scene.render.resolution_x=720;scene.render.resolution_y=480;scene.render.resolution_percentage=100;scene.view_settings.view_transform='Standard';world=bpy.data.worlds.new('Studio');scene.world=world;world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.63,.65,.60,1);world.node_tree.nodes['Background'].inputs[1].default_value=.65
for pos,power in [((-6,6,8),900),((5,-4,6),600)]:
 bpy.ops.object.light_add(type='AREA',location=pos);o=bpy.context.object;o.data.energy=power;o.data.size=6;o.rotation_euler=(Vector((0,0,1.5))-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;center=Vector((0,0,1.46));cam.data.type='ORTHO';cam.data.ortho_scale=9.8
for name,direction in [('front',(0,1,0)),('side',(1,0,0)),('rear',(0,-1,0)),('three_quarter',(1,.7,.25))]:
 cam.location=center+Vector(direction).normalized()*17;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();scene.render.filepath=str(SRC/f'bus_{name}.png');bpy.ops.render.render(write_still=True)
