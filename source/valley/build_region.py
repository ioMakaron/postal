"""Regional ground and road coverage, in metres. Blender 5.3, background."""
import bpy, math, json, struct, zlib
import numpy as np
from pathlib import Path
src=Path(__file__).resolve().parent
out=src.parents[1]/'campaign'/'valley'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
bpy.context.scene.unit_settings.system='METRIC'
# Hand-traced pixel positions in docs/art/references/rural_valley/v003/map.png
scale=12000/1536
def pt(p):
    return tuple(round(v*scale) for v in p)
towns=list(map(pt,[(180,900),(310,376),(285,151),(722,103),(1374,113),(1323,444),(1346,731),(864,918),(833,532)]))
farm=pt((144,886))
bridges=list(map(pt,[(1219,97),(1259,372),(1214,744),(1227,966)]))
waterline=np.array([(1300,0),(1280,48),(1240,68),(1219,97),(1208,137),(1150,172),(1148,205),(1182,226),(1244,241),(1290,270),(1280,304),(1250,334),(1259,372),(1236,402),(1201,444),(1194,474),(1254,512),(1254,542),(1212,565),(1164,584),(1151,609),(1167,637),(1241,656),(1239,686),(1214,720),(1214,744),(1215,773),(1290,823),(1290,854),(1257,884),(1198,912),(1190,941),(1227,966),(1290,1024)])*scale
def river(z):
    return np.interp(z,waterline[:,1],waterline[:,0])
routes=[]
def road(*nodes):
    points=np.array([pt(p) for p in nodes],dtype=float)
    padded=np.vstack([points[0],points,points[-1]])
    result=[]
    for a,b,c,d in zip(padded,padded[1:],padded[2:],padded[3:]):
        n=max(1,math.ceil(math.dist(b,c)/8))
        t=np.arange(n)[:,None]/n
        curve=b+.5*t*((c-a)+t*((2*a-5*b+4*c-d)+t*(3*b-a-3*c+d)))
        result.extend(curve.round(2).tolist())
    routes.append(result+[points[-1].tolist()])
road((180,900),(144,886),(137,886),(95,869),(101,825),(143,775),(124,726),(51,687),(48,626),(100,596),(180,572),(212,555),(290,533),(310,494),(269,451),(211,422),(154,406),(81,400),(52,353),(75,300),(157,273),(192,231),(264,198),(294,166),(346,163),(410,176),(454,149),(504,99),(561,98),(631,112),(684,92),(722,103),(749,135),(810,135),(896,92),(978,118),(1050,128),(1154,95),(1197,91),(1219,97),(1241,103),(1306,125),(1374,113))
road((1374,113),(1393,151),(1453,190),(1466,241),(1438,275),(1375,306),(1302,325),(1280,374),(1324,400),(1323,444),(1396,499),(1397,549),(1356,591),(1328,642),(1265,695),(1240,742),(1296,751),(1346,731),(1384,799),(1490,862),(1490,916),(1414,953),(1297,917),(1248,941),(1227,966),(1202,980),(1060,981),(993,941),(916,910),(864,918),(779,932),(683,936),(581,894),(459,916),(397,916),(302,952),(211,939),(180,900))
road((211,422),(238,398),(310,376),(341,355),(334,326))
road((294,166),(285,151),(231,147),(209,143))
road((749,135),(742,192),(704,235),(642,252),(620,297),(661,362),(628,413),(606,459),(632,514),(603,588),(575,629),(575,663),(509,689),(460,730),(398,761),(327,768),(281,804),(219,831),(186,895),(180,900))
road((704,235),(766,259),(839,311),(931,355),(1019,309),(1080,304),(1164,358),(1238,367),(1259,372),(1280,374))
road((931,355),(926,401),(862,462),(833,532),(839,573),(784,648),(775,669),(772,702),(843,781),(841,819),(769,866),(683,936))
road((603,588),(692,581),(764,546),(833,532))
road((575,663),(648,673),(738,689),(775,669))
road((839,573),(897,586),(1006,644),(1026,729),(961,806),(957,854),(916,910))
road((957,854),(1034,806),(1114,801),(1166,750),(1192,744),(1214,744),(1240,742))
road((628,413),(535,463),(486,525),(428,548))
road((1006,644),(1082,612),(1169,655))
road((1374,113),(1424,63),(1430,40))
road((1346,731),(1418,710))

exec((src/'villages.py').read_text(encoding='utf-8'))
# Village landmarks in atlas order. Metres east, south, yaw facing the approach.
landmarks=[[1401.98,7038.96,2.1954],[2417,2926,0.3946],[1640,1104,-0.17],[5648.3,794.24,-0.5962],[10727.76,870.87,0.7804],[10346.62,3461.51,-0.9566],[10509.88,5722.47,2.6517],[6747.89,7159.17,0.163],[6520.77,4158.44,-1.7594]]
mask=np.zeros((4000,6000,3),np.uint8)
for path in routes:
    for (x,z),(u,v) in zip(path,path[1:]):
        left,top=int(min(x,u)/2)-4,int(min(z,v)/2)-4
        patch=mask[top:int(max(z,v)/2)+5,left:int(max(x,u)/2)+5,0]
        yy,xx=np.indices(patch.shape)
        xx=(xx+left)*2+1-x
        yy=(yy+top)*2+1-z
        dx,dz=u-x,v-z
        t=np.clip((xx*dx+yy*dz)/max(.001,dx*dx+dz*dz),0,1)
        dist=np.hypot(xx-dx*t,yy-dz*t)
        patch[:]=np.maximum(patch,np.clip(1-dist/6,0,1)*255)
for x,z in towns+[farm]:
    if (x,z) in [towns[0],farm]:mask[z//2-8:z//2,x//2-8:x//2+8,0]=200
# Gate paths and cultivation on the edges of each settlement.
fields=np.zeros((2000,3000,3),np.uint8)
for index,group in enumerate(lots):
    for x,z,yaw,_ in group:
        left,top=int(x/2)-13,int(z/2)-13
        area=mask[top:top+27,left:left+27,0]
        zz,xx=np.indices(area.shape)
        xx=(xx+left)*2+1-x
        zz=(zz+top)*2+1-z
        fwd=xx*math.sin(yaw)+zz*math.cos(yaw)
        lat=xx*math.cos(yaw)-zz*math.sin(yaw)
        area[:]=np.maximum(area,155*np.clip(1-np.hypot(lat,np.maximum(0,6-fwd))/2.4,0,1)*(fwd<22))
    cx,cz=towns[index]
    for k in range(7):
        a=k*math.tau/7+index*1.14
        x,z=cx+171*math.cos(a),cz+171*math.sin(a)
        l,t=int(x/4)-11,int(z/4)-11
        patch=fields[t:t+22,l:l+22]
        zz,xx=np.indices(patch.shape[:2])
        dx,dz=(xx+l)*4+2-x,(zz+t)*4+2-z
        u,v=dx*math.cos(a)+dz*math.sin(a),dz*math.cos(a)-dx*math.sin(a)
        if np.max(mask[t*2:t*2+44,l*2:l*2+44,0])>0:continue
        patch[(abs(u)<19)&(abs(v)<34)]=[255,int((a%math.pi)*255/math.pi),50+((k+index)*69)%205]
# Small worn forecourts connect the entrances to the road edge.
for index,(x,z,yaw) in enumerate(landmarks):
    l,t=int(x/2)-11,int(z/2)-11
    patch=mask[t:t+22,l:l+22,0]
    zz,xx=np.indices(patch.shape)
    dx,dz=(xx+l)*2+1-x,(zz+t)*2+1-z
    along=dx*math.sin(yaw)+dz*math.cos(yaw)
    across=dx*math.cos(yaw)-dz*math.sin(yaw)
    path=np.hypot(across,np.maximum(0,np.maximum(-along,along-(7 if index==0 else 13))))
    yard=np.hypot(dx,dz)-(2 if index==0 else 4)
    patch[:]=np.maximum(patch,151*np.clip(1-np.minimum(path,yard)/3,0,1))
ref=bpy.data.images.load(str(src.parents[1]/'docs/art/references/rural_valley/v003/map.png'))
pixels=np.empty(1536*1024*4,np.float32)
ref.pixels.foreach_get(pixels)
rgb=pixels.reshape(1024,1536,4)[::-1,:,:3]
bpy.data.images.remove(ref)
woods=(rgb.max(axis=2)<.35).astype(float)
for axis in [0,1]:
    woods=sum(np.roll(woods,k,axis=axis) for k in range(-7,8))/15
woods=np.clip((woods-.035)*1.8,0,1)
lake=np.array([(54,139),(110,116),(166,72),(198,61),(220,82),(202,110),(206,141),(241,174),(215,194),(156,201),(102,181),(54,139)])*scale
for row in range(4000):
    z=row*2+1
    x=np.arange(6000)*2+1
    edges=sorted(a+(z-b)*(c-a)/(d-b) for (a,b),(c,d) in zip(lake,lake[1:]) if min(b,d)<=z<max(b,d))
    shore=np.abs(x-river(z))-17
    for a,b in zip(edges[::2],edges[1::2]):
        shore=np.minimum(shore,np.maximum(a-x,x-b))
    mask[row,:,1]=np.clip(.5-shore/6,0,1)*255
    mask[row,:,2]=woods[int(z/scale),(x/scale).astype(int)]*255
def block(tag,data):
    return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
def png(path,image):
    with path.open('wb') as file:
        h,w=image.shape[:2]
        file.write(b'\x89PNG\r\n\x1a\n'+block(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0)))
        file.write(block(b'IDAT',zlib.compress(b''.join(b'\0'+row.tobytes() for row in image),5))+block(b'IEND',b''))
png(out/'land.png',mask)
png(out/'fields.png',fields)
data=dict(landmarks=landmarks,lots=lots,angles=[.27,.16,-.04,-.73],towns=towns,bridges=bridges,farm=farm,roads=routes,river=[[round(float(river(z))),z] for z in range(0,8001,20)])
(out/'region.json').write_text(json.dumps(data,separators=(',',':')))
exec((src/'relief.py').read_text(encoding='utf-8'))
# Low timber truss, aligned with the four road tangents. Blender X east, Z up.
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
def beam(x,y,z,length,width,height,angle=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z))
    part=bpy.context.object
    part.scale=(length,width,height)
    part.rotation_euler.y=angle
for i in range(120):
    beam(-23.8+i*.4,0,-.12,.393,7,.28)
for y in [-3.35,3.35]:
    beam(0,y,1.3,48,.22,.21)
    beam(0,y,.16,48,.3,.3)
    for i in range(24):
        beam(i*2-23,y,.73,2.31,.15,.15,(-1)**i*.52)
    for i in range(13):
        beam(i*4-24,y,.64,.26,.26,1.5)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.join()
obj=bpy.context.object
obj.name='TimberBridge'
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
uv=obj.data.uv_layers.active
for poly in obj.data.polygons:
    for i in poly.loop_indices:
        uv.data[i].uv.x*=4 if poly.index>=720 else 1
        uv.data[i].uv.y*=1 if poly.index>=720 else 5
bpy.ops.wm.save_as_mainfile(filepath=str(src/'bridge.blend'))
bpy.ops.export_scene.gltf(filepath=str(out/'bridge.glb'),export_format='GLB')
