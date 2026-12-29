"""Blender regional topography, world X east / -Y south. Metres."""
# One elevation grid drives rendering, placement and Godot suspension.
def ramp(x):
    t=np.clip(x,0,1)
    return t*t*(3-2*t)
Z,X=np.mgrid[0:8001:10,0:12001:10]
# Signed shoreline distance to the traced lake segments and river.
def banks(x,z):
    inside=np.zeros_like(x,dtype=bool)
    d=np.full_like(x,1e6,dtype=float)
    for (a,b),(c,e) in zip(lake,lake[1:]):
        u,v=c-a,e-b
        t=np.clip(((x-a)*u+(z-b)*v)/(u*u+v*v),0,1)
        d=np.minimum(d,(x-a-u*t)**2+(z-b-v*t)**2)
        if v:
            inside^=((z>b)!=(z>e))&(x<a+(z-b)*u/v)
    edge=np.sqrt(d)*np.where(inside,-1,1)
    width=17+2.6*np.sin(z/49)+1.3*np.sin(z/17)
    return np.minimum(edge,np.abs(x-river(z))-width)
shore=banks(X,Z)
# Rolling uplands, a river floodplain and incised side valleys.
# Seeded, warped value noise avoids a repeating lattice of round hills.
rng=np.random.default_rng(411)
def noise(x,z,period):
    u=x/period+5
    v=z/period+5
    i,j=np.floor(u).astype(int),np.floor(v).astype(int)
    a,b=ramp(u-i),ramp(v-j)
    f=rng.uniform(-1,1,(j.max()+2,i.max()+2))
    return (1-b)*((1-a)*f[j,i]+a*f[j,i+1])+b*((1-a)*f[j+1,i]+a*f[j+1,i+1])
def smooth(h,n):
    for _ in range(n):
        p=np.pad(h,1,mode='edge')
        h=(p[1:-1,:-2]+p[1:-1,2:]+p[:-2,1:-1]+p[2:,1:-1]+4*h)/8
    return h
u=X+noise(X,Z,540)*128+noise(X,Z,152)*26
v=Z+noise(X,Z,656)*114+noise(X,Z,174)*25
along=.82*u-.56*v
cross=.56*u+.82*v
# The folded upland runs NW-SE. Low saddles connect neighbouring watersheds.
upland=75+noise(u,v,1370)*33+noise(along*.55+5000,cross,355)*31
upland+=23*noise(u,v,224)+10*noise(u,v,111)+3.5*noise(u,v,58)
upland+=39*np.exp(-((X-3260)/1350)**2-((Z-1540)/950)**2)
upland-=31*np.exp(-((X-5900)/1920)**2-((Z-3860)/1450)**2)
flood=smooth(np.maximum(0,shore),82)
height=1.6+np.maximum(12,upland)*ramp((flood-35)/640)
# Accumulate downhill catchment area to cut branching hollows in the shoulders.
def drainage(h):
    rows,cols=h.shape
    p=np.pad(h,1,constant_values=np.inf)
    steep=np.zeros_like(h)
    targets=np.arange(h.size).reshape(h.shape)
    idx=targets.copy()
    for di,dj in [(0,1),(1,0),(0,-1),(-1,0),(1,1),(1,-1),(-1,1),(-1,-1)]:
        fall=(h-p[1+di:1+di+rows,1+dj:1+dj+cols])/math.hypot(di,dj)
        m=fall>steep
        targets[m]=idx[m]+di*cols+dj
        steep[m]=fall[m]
    dest=targets.ravel()
    area=np.ones(h.size)
    for k in h.ravel().argsort()[::-1]:
        if dest[k]!=k:area[dest[k]]+=area[k]
    return np.log1p(area.reshape(h.shape))*ramp(steep/1.2)
cuts=drainage(smooth(height,5))
height-=np.minimum(height*.28,1.8*smooth(cuts,5)+2.5*smooth(cuts,33))
# Keep the road bench narrow. Outside it the natural relief can steepen again.
road_nodes=np.zeros_like(X,dtype=bool)
for path in routes:
    coords=np.rint(np.array(path)/10).astype(int)
    road_nodes[coords[:,1],coords[:,0]]=True
def limit(h,n,step):
    for _ in range(n):
        pad=np.pad(h,1,mode='edge')
        sides=np.minimum(np.minimum(pad[1:-1,:-2],pad[1:-1,2:]),np.minimum(pad[:-2,1:-1],pad[2:,1:-1]))
        diag=np.minimum(np.minimum(pad[:-2,:-2],pad[2:,2:]),np.minimum(pad[:-2,2:],pad[2:,:-2]))
        h=np.minimum(h,np.minimum(sides+step,diag+step*1.414))
    return h
dist=limit(np.where(road_nodes,0.,300.),24,10.)
hills=smooth(limit(height,26,4.7),2)
bench=smooth(limit(smooth(height,25),85,1.38),5)
blend=ramp((dist-20)/148)
height=bench+(hills-bench)*blend
# Preserve the road gradient while grading individual building pads.
# Only triangles directly underneath a yard must be coplanar.
def settle(cx,cz,pads):
    j,k=round(cz/10),round(cx/10)
    sl=np.s_[j-25:j+26,k-25:k+26]
    x,z=X[sl],Z[sl]
    groups=[]
    for px,pz,yaw,w,d in pads:
        a,b=math.cos(yaw),math.sin(yaw)
        dx,dz=x-px,z-pz
        # Rectangle vs triangle cell expanded by half a grid in both axes.
        gx,gz=dx[:-1,:-1]+5,dz[:-1,:-1]+5
        cells=((abs(gx)<w*abs(a)+d*abs(b)+5)&(abs(gz)<w*abs(b)+d*abs(a)+5)&
               (abs(gx*a-gz*b)<w+5*(abs(a)+abs(b)))&(abs(gx*b+gz*a)<d+5*(abs(a)+abs(b))))
        m=np.zeros_like(x,bool)
        for jj in (0,1):
            for ii in (0,1):m[jj:jj+50,ii:ii+50]|=cells
        keep=[]
        for old in groups:
            if (old&m).any():m|=old
            else:keep.append(old)
        groups=keep+[m]
    # Every linked set shares one foundation elevation.
    for m in groups:
        jj,ii=np.where(m)
        foundations.append((jj+j-25,ii+k-25))
foundations=[]
for i,(cx,cz) in enumerate(towns+[farm]):
    pads=[(x,z,a,8.05,7.05) for x,z,a,_ in lots[i]] if i<9 else []
    if i in (0,9):pads.append((cx,cz-14,0,11 if i==0 else 18,17))
    if i<9 and i!=2:
        x,z,a=landmarks[i]
        pads.append((x,z,a,3.3 if i==0 else 6.3,2.1 if i==0 else 5.2))
    settle(cx,cz,pads)
x,z,a=landmarks[2]
settle(x,z,[(x,z,a,5.3,5.3)])
# Resolve shared pads over the entire height field, never against a tile border.
step=1.085+3.1*ramp((dist-20)/65)
for _ in range(180):
    prev=height.copy()
    for group in foundations:height[group]=height[group].min()
    height=limit(height,1,step)
    if np.max(prev-height)<.0001:break
height=height*ramp((shore+10)/36)+np.clip(shore*.13,-2,0)
angles=[.27,.16,-.04,-.73]
for (x,z),angle in zip(bridges,angles):
    along=np.abs((X-x)*math.cos(angle)+(Z-z)*math.sin(angle))
    across=np.abs((Z-z)*math.cos(angle)-(X-x)*math.sin(angle))
    w=ramp((np.hypot(X-x,Z-z)-42)/45)
    channel=1.6-3.2*ramp((16-along)/9)
    height=w*height+(1-w)*(channel+(1.6-3.2*ramp((10-shore)/22)-channel)*ramp((across-9)/29))
# The final shoreline falloff must stop before the boathouse footings.
bx,bz,_=landmarks[2]
footing=ramp((np.maximum(abs(X-bx),abs(Z-bz))-15)/12)
height=height*footing+height[round(bz/10),round(bx/10)]*(1-footing)
height=np.round(height,2)
assert height.min()>-5 and height.max()<210
print("Elevation",height.min(),height.max(),flush=True)
# Encode signed centimetres with offset. No compression artifacts, even on GLES.
codes=((height+5)*100).round().astype(np.uint16)
rgb=np.stack([codes>>8,codes&255,np.zeros_like(codes)],axis=2).astype(np.uint8)
png(out/'elevation.png',rgb)
# Tiles share edge samples, normals and triangle orientation.
s=50
inds=np.arange((s+1)**2).reshape(s+1,s+1)[:-1,:-1].ravel()
faces=np.stack([inds,inds+s+1,inds+1,inds+1,inds+s+1,inds+s+2],axis=1).reshape(-1,3).tolist()
dz,dx=np.gradient(height,10.)
norms=np.stack([-dx,dz,np.ones_like(dx)],axis=2)
norms/=np.linalg.norm(norms,axis=2,keepdims=True)
# The outer ring of vertices stays identical across LOD boundaries.
# A 50 m interior grid with edge fans retains the 10 m seam.
coarse=[]
for z in range(0,s,5):
    for x in range(0,s,5):
        a=z*(s+1)+x
        b=a+5*(s+1)
        if x not in (0,45) and z not in (0,45):
            coarse.extend([[a,b,a+5],[a+5,b,b+5]])
            continue
        perimeter=([a+k*51 for k in range(5)] if x==0 else [a])
        perimeter+=([b+k for k in range(5)] if z==45 else [b])
        perimeter+=([b+5-k*51 for k in range(5)] if x==45 else [b+5])
        perimeter+=([a+5-k for k in range(5)] if z==0 else [a+5])
        coarse.extend([[a+104,v,w] for v,w in zip(perimeter,perimeter[1:]+perimeter[:1])])
subset=sorted({n for f in coarse for n in f})
mapping={n:i for i,n in enumerate(subset)}
coarse=[[mapping[v] for v in f] for f in coarse]
# Conservative terrain occlusion: every vertex is below every 100m cell it touches.
occlusion=[[float(height[max(0,j-10):j+11,max(0,i-10):i+11].min()-1) for i in range(0,1201,10)] for j in range(0,801,10)]
(out/'occlusion.json').write_text(json.dumps(occlusion,separators=(',',':')))
for j in range(0,800,s):
    for i in range(0,1200,s):
        sl=np.s_[j:j+s+1,i:i+s+1]
        verts=np.stack([X[sl]-i*10,j*10-Z[sl],height[sl]],axis=2)
        mesh=bpy.data.meshes.new(f"Hill_{i}_{j}")
        mesh.from_pydata(verts.reshape(-1,3).tolist(),[],faces,shade_flat=False)
        mesh.update()
        mesh.normals_split_custom_set_from_vertices(norms[sl].reshape(-1,3).tolist())
        obj=bpy.data.objects.new(mesh.name,mesh)
        obj.location=(i*10-6000,4000-j*10,0)
        bpy.context.collection.objects.link(obj)
        far=bpy.data.meshes.new(f"Ridge_{i}_{j}")
        far.from_pydata(verts.reshape(-1,3)[subset].tolist(),[],coarse,shade_flat=False)
        far.update()
        far.normals_split_custom_set_from_vertices(norms[sl].reshape(-1,3)[subset].tolist())
        lod=bpy.data.objects.new(far.name,far)
        lod.location=obj.location
        bpy.context.collection.objects.link(lod)
# Water surface, independent of the submerged bed.
bpy.ops.mesh.primitive_plane_add(size=2)
obj=bpy.context.object
obj.name='Water'
obj.scale=(6000,4000,1)
bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
bpy.ops.wm.save_as_mainfile(filepath=str(src/'region.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(out/'region.glb'),export_format='GLB',export_texcoords=False)
