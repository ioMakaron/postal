# Preserve all input vertices. The dark inner mouth and tongue fold under the lip at rest.
import bmesh
mesh=head.data
def where(px,dep,row):
    if cat and dep>895:dep=895+.28*(dep-895)
    return V((px,790-dep,893-row))/383-head.location
def unpack(v):
    p=(v+head.location)*383
    return p.x,790-p.y,893-p.z
def front(x,z):
    sections=[(249,51,831),(272,79,852),(296,103,870),(320,120,882),(350,141,893),(371,157,899),(388,162,895),(408,138,846)]
    for (a,w,y),(d,w2,y2) in zip(sections,sections[1:]):
        if a<=z<=d:
            u=(z-a)/(d-a);r=abs(x)/(w+u*(w2-w))
            return 763-42*r**4+(y+u*(y2-y)-763)*max(0,1-r**2.3)**(1/2.3)
    raise ValueError(z)
components=[]
seen=set()
for i in range(len(adj)):
    if i in seen:continue
    todo=[i];indices=set()
    while todo:
        k=todo.pop()
        if k in indices:continue
        indices.add(k);todo.extend(adj[k])
    seen.update(indices);components.append(sorted(indices))
eyes=[v for v in components if len(v)==150]
lips=[v for v in components if len(v)==36 and abs(unpack(mesh.vertices[v[0]].co)[2]-416)<5]
assert len(eyes)==len(lips)==2
bm=bmesh.new();bm.from_mesh(mesh)
mat=b.data.materials.new('MouthInterior');mat.diffuse_color=(.065,.012,.019,1);mesh.materials.append(mat)
pink=b.data.materials.new('Tongue');pink.diffuse_color=(.67,.13,.1,1);mesh.materials.append(pink)
for material in (mat,pink):
    material.use_nodes=True
    bs=material.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=material.diffuse_color
    bs.inputs['Roughness'].default_value=.95
mouth=[]
for layer in range(2):
    rings=[]
    for j in range(4):
        ring=[]
        for k in range(13):
            a=k/6-1;f=j/3
            x=a*(19 if layer else 28)
            row=417+(1-a*a)*f*2
            v=bm.verts.new(where(x,917-a*a*6,row))
            ring.append(v)
            z=417+3*abs(a)+(1-a*a)**.68*((14+f*7) if layer else f*23)
            depth=931-.8*(z-418)-a*a*5+layer*2.5
            if cat:depth+=3
            mouth.append((v,where(x,depth,z)))
        rings.append(ring)
    for j in range(3):
        for k in range(12):
            vs=[rings[j][k],rings[j][k+1],rings[j+1][k+1],rings[j+1][k]]
            f=bm.faces.new(vs[::-1]);f.material_index=len(mesh.materials)-2+layer
bm.verts.index_update()
mouth=[(v.index,p) for v,p in mouth]
bm.to_mesh(mesh);bm.free();mesh.update()
head.vertex_groups['Head'].add([i for i,p in mouth],1,'REPLACE')
base=head.shape_key_add(name='Basis')
def morph(name):return head.shape_key_add(name=name,from_mix=False)
blink=morph('Blink');focus=morph('Focus');wide=morph('Startle')
left=morph('LookLeft');right=morph('LookRight')
for shell in eyes:
    for j,index in enumerate(shell):
        pos=base.data[index].co
        x,y,z=unpack(pos)
        s=1 if x>0 else -1
        col=(j%75)//5;row=j%5
        shadow=10 if j>=75 else 0
        a=col/14
        line=366-12*a+6*4*a*(1-a)
        # Upper lid keeps its dark rim when the light part retracts.
        closed=line+[-4.7,.0,.18,.33,.45][row]*min(1,a*6,(1-a)*6)
        narrowed=z+((1-[0,.14,.54,.91,1][row])*(38-29*a)-[0,0,0,3,4][row])*min(1,col/4,(14-col)/3)
        for key,nz in [(blink,closed),(focus,narrowed),(wide,z-11*4*a*(1-a)*(1-row/4))]:
            key.data[index].co=where(x,front(x,nz)+6-shadow,nz)
        for key,sign in [(left,-1),(right,1)]:
            nx=x+sign*14*min(1,col/6,(14-col)/8)
            key.data[index].co=where(nx,front(nx,z)+6.7-shadow,z)
op=morph('OpenMouth');frown=morph('Frown');happy=morph('Smile')
for shell in lips:
    for i in shell:
        x,y,z=unpack(base.data[i].co)
        a=min(1,abs(x)/30)
        if cat:y=895+(y-895)/.28+2
        for key,dz in [(op,(418-z)*.8),(frown,-6+17*a),(happy,-8*a*a)]:
            key.data[i].co=where(x,y-dz*.79+1.8,z+dz)
for i,pos in mouth:op.data[i].co=pos
for ob in [head]:
    for v in ob.data.vertices:
        assert abs(sum(g.weight for g in v.groups)-1)<.0001