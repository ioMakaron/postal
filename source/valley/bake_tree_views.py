"""Blender background job: 8 azimuths of the real GLBs with the valley cutout material.

Run after build_trees.py. 16x16 slots, 13 m square, roots 0.5 m above
the bottom of the slot. Camera orbit starts at -Y in Blender (+Z in Godot)
and moves towards +X. Output is unlit sRGB with straight alpha.
"""
from pathlib import Path
import struct
import zlib
import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[2] / "campaign" / "valley"
KITS = {
    "birch_fans": "birch birch_young birch_twin birch_bare birch_bare_twin birch_burnt",
    "conifer_fans": "pine pine_young pine_wind spruce spruce_young larch",
    "deciduous_fans": ("autumn_tree aspen rowan apple aspen_bare rowan_bare "
                       "oak_bare apple_bare willow_bare elm_bare"),
    "charred_bark": ("pine_burnt spruce_burnt hollow_burnt oak_burnt split_burnt "
                     "orchard_burnt snag_burnt")
}
SS = 4
SIZE = 64 * SS


def png(path, image):
    def block(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag+data))
    raw = b"".join(b"\0" + row.tobytes() for row in image)
    header = struct.pack(">IIBBBBB", image.shape[1], image.shape[0], 8, 6, 0, 0, 0)
    data = (b"\x89PNG\r\n\x1a\n" + block(b"IHDR", header)
            + block(b"IDAT", zlib.compress(raw, 9)) + block(b"IEND", b""))
    if not path.exists() or path.read_bytes()!=data:
        path.write_bytes(data)


def texture(name):
    image = bpy.data.images.load(str(ROOT / "pixels" / (name+".png")))
    # Blender decodes sRGB into linear RGB; alpha stays linear.
    image.alpha_mode = 'CHANNEL_PACKED'
    w, h = image.size
    result = np.empty(h*w*4, np.float32)
    image.pixels.foreach_get(result)
    return result.reshape(h, w, 4)[::-1].copy()


def triangles(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(ROOT / (name+".glb")))
    obj, = [o for o in bpy.context.scene.objects if o.type=="MESH"]
    mesh = obj.data
    xyz = np.array([obj.matrix_world @ v.co for v in mesh.vertices])
    loops = np.array([t.loops[:] for t in mesh.loop_triangles])
    verts = np.array([l.vertex_index for l in mesh.loops])[loops]
    uv = np.array([e.uv[:] for e in mesh.uv_layers.active.data])[loops]
    uv[...,1] = 1.-uv[...,1]
    attr = mesh.color_attributes[0]
    colors = np.array([e.color[:3] for e in attr.data])[verts if attr.domain=="POINT" else loops]
    return xyz[verts], uv, colors


def raster(geometry, tex, view):
    xyz, uv, color = geometry
    a = view * np.pi/4.
    right = np.array([np.cos(a), np.sin(a), 0])
    eye = np.array([np.sin(a), -np.cos(a), 0])
    x = (xyz @ right + 6.5)*(SIZE/13.)-.5
    y = (12.5-xyz[...,2])*(SIZE/13.)-.5
    z = xyz @ eye
    # Vectorise each triangle's bounding box into a stream of candidate samples.
    xmin, ymin = (np.ceil(q.min(axis=1)).astype(int).clip(0, SIZE) for q in (x,y))
    xmax, ymax = (np.floor(q.max(axis=1)).astype(int).clip(-1, SIZE-1) for q in (x,y))
    width = np.maximum(0, xmax-xmin+1)
    count = width*np.maximum(0, ymax-ymin+1)
    t = np.repeat(np.arange(len(count)), count)
    offsets = np.arange(len(t))-np.repeat(np.cumsum(count)-count, count)
    px, py = xmin[t]+offsets%width[t], ymin[t]+offsets//width[t]
    ax, bx = x[:,1]-x[:,0], x[:,2]-x[:,0]
    ay, by = y[:,1]-y[:,0], y[:,2]-y[:,0]
    area = ax*by-ay*bx
    dx,dy = px-x[t,0],py-y[t,0]
    # Ignore edge-on triangles before computing barycentric coordinates.
    valid = abs(area[t])>1.e-9
    denominator = np.where(valid,area[t],1.)
    u = (dx*by[t]-dy*bx[t])/denominator
    v = (dy*ax[t]-dx*ay[t])/denominator
    ok = valid&(u>=0)&(v>=0)&(u+v<=1)
    t = t[ok]
    weights = np.stack((1.-u[ok]-v[ok],u[ok],v[ok]),axis=1)
    coords = np.einsum("ni,nij->nj",weights,uv[t])
    tx,ty = (coords%1.*tex.shape[0]).astype(int).T
    values = tex[ty,tx]
    alpha = values[:,3] >= .42
    cards = np.zeros(len(uv),dtype=bool)
    if tex.shape[0]==128:
        cards = uv[:,0].max(axis=1)>=.49
        alpha &= ~cards[t] | (np.abs((coords*2)%1.-.5).max(axis=1)<.465)
    pixel = (py[ok]*SIZE+px[ok])[alpha]
    t,weights = t[alpha],weights[alpha]
    depth = np.einsum("ni,ni->n", weights, z[t])
    zbuf = np.full(SIZE*SIZE,-np.inf)
    np.maximum.at(zbuf,pixel,depth)
    front = depth == zbuf[pixel]
    t,weights = t[front],weights[front]
    rgb = values[alpha][front,:3]*np.einsum("ni,nij->nj",weights,color[t])
    rgb[cards[t]] *= [.93,.88,.725]  # mean of the per-instance palette
    # Small curvature cue on woody parts. Sun, fog and weather remain dynamic.
    normals = np.cross(xyz[:,1]-xyz[:,0],xyz[:,2]-xyz[:,0])
    normals /= np.maximum(np.linalg.norm(normals,axis=1)[:,None],1.e-10)
    bark = ~cards[t]
    rgb[bark] *= (.92+.08*(normals[t[bark]]@eye))[:,None]
    samples = np.zeros((SIZE*SIZE,4))
    samples[pixel[front],:3] = rgb
    samples[pixel[front],3] = 1.
    tile = samples.reshape(64,SS,64,SS,4).mean(axis=(1,3))
    coverage = tile[:,:,3:]
    linear = tile[:,:,:3]/np.maximum(coverage,1.e-8)
    tile[:,:,:3] = np.where(linear<.0031308,12.92*linear,1.055*linear**(1/2.4)-.055)
    # Keep narrow branches legible when alpha testing the distant proxy.
    tile[:,:,3] = np.sqrt(tile[:,:,3])
    return np.rint(tile.clip(0,1)*255).astype(np.uint8)


atlas = np.zeros((1024,1024,4),np.uint8)
index = 0
for kit, names in KITS.items():
    albedo = texture(kit)
    for model in names.split():
        mesh_data = triangles(model)
        coverage = []
        for view in range(8):
            row,col = divmod(index,16)
            tile = raster(mesh_data, albedo, view)
            mask = tile[:,:,3]>100
            assert mask.sum()>10 and not mask[[0,-1],:].any() and not mask[:,[0,-1]].any(), model
            coverage.append(mask.sum())
            atlas[row*64:row*64+64,col*64:col*64+64]=tile
            index+=1
        print("BAKED",model,int(min(coverage)),int(max(coverage)))
assert index==232
png(ROOT/"pixels/tree_views.png",atlas)
print("TREE_VIEWS",index)
