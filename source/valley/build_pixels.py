"""Blender material bake for the standalone valley. Run blender -b -t 2 -P source/valley/build_pixels.py.
The approved sheets are the input, not runtime dependencies. One palette per swatch.
"""
from pathlib import Path
import struct
import zlib
import bpy
import numpy as np

root = Path(__file__).resolve().parents[2]
refs = root / "docs/art/references/rural_valley/pixel_materials/v001"
out = root / "campaign/valley/pixels"
out.mkdir(exist_ok=True)

def save(name, rows):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag+data))
    header = struct.pack(">IIBBBBB", len(rows[0]), len(rows), 8, 2, 0, 0, 0)
    data = b"".join(b"\0"+row.tobytes() for row in rows)
    (out / (name+".png")).write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
                                      + chunk(b"IDAT", zlib.compress(data, 9)) + chunk(b"IEND", b""))



def indexed(samples, count):
    # Stable median cut with a preference for patches with high colour variance.
    groups = [samples.reshape(-1,3)]
    while len(groups) < count:
        i = np.argmax([np.var(g, axis=0).sum()*len(g) for g in groups])
        g = groups.pop(i)
        axis = np.var(g, axis=0).argmax()
        groups.extend(np.array_split(g[np.argsort(g[:,axis])],2))
    palette = np.array([g.mean(axis=0) for g in groups])
    distance = ((samples[:,:,None,:]-palette)**2).sum(axis=-1)
    return palette[distance.argmin(axis=-1)].round().astype(np.uint8)


def bake(sheet, names):
    image = bpy.data.images.load(str(refs/(sheet+".png")))
    image.colorspace_settings.name = 'Non-Color'
    w,h = image.size
    assert (w,h) == (1536,1024)
    data = np.empty(w*h*4, np.float32)
    image.pixels.foreach_get(data)
    pixels = data.reshape(h,w,4)[::-1,:,:3]*255
    for i,name in enumerate(names.split()):
        y,x = i//3*512,i%3*512
        # Sample the core of each texel, skipping the join on the sheet.
        patch = pixels[y:y+512,x:x+512].reshape(64,8,64,8,3)[:,2:6,:,2:6].mean(axis=(1,3))
        if sheet != "01_architecture":
            # Share the low frequency colour of opposite edges, retain small clusters.
            for axis in (0,1):
                a = patch.swapaxes(axis,0)
                for j in range(5):
                    diff = (a[-1-j]-a[j])*(.42-.08*j)
                    a[j] += diff
                    a[-1-j] -= diff
        tile = indexed(patch,16)
        tiles[name] = tile
        save(name,tile)
    bpy.data.images.remove(image)


tiles = {}
bake("01_architecture","blue red tin boards ivory roof")
bake("02_ground","gravel tracks mud meadow litter rock")
bake("03_flora","birch bark needles canopy flowers straw")

# Break up short repeats offline. Overlapping irregular stamps wrap around a
# larger tile without interpolating the palette or increasing texel density.
rng = np.random.default_rng(945)
for name in ("meadow", "gravel", "rock", "litter"):
    original = tiles[name]
    canvas = np.tile(original,(4,4,1))
    yy,xx = np.mgrid[-28:28,-28:28]
    for _ in range(320):
        ox,oy,sx,sy = rng.integers(0,256,size=4)
        scale = rng.uniform(.72,1.26)
        edge = rng.uniform(14,24)+2*np.sin(xx*.31+yy*.43)+1.2*np.cos(yy*.7)
        mask = (xx*scale)**2+(yy/scale)**2 < edge**2
        y,x = yy[mask],xx[mask]
        source = original if rng.integers(2) else original[:,::-1]
        canvas[(oy+y)%256,(ox+x)%256] = source[(sy+y)%64,(sx+x)%64]
    save(name+"_patch",canvas)

# Keep the original bottom-up UV layout and four weathering variants of each paint.
for name, colors in [
    ("post","466563 966043 85573b c99a67 51443a e2c99d d49450 19375b 604133 645e55 ffbd49 3b2920"),
    ("farm","a44630 966043 85573b c99a67 51443a afb7bc d49450 233241 604133 645e55 ffbd49 3b2920")
]:
    rows = []
    for row, color in enumerate(colors.split()):
        rgb = np.array(list(bytes.fromhex(color)))
        material = ["blue" if name=="post" else "red","roof","boards","boards","boards",
                    "ivory" if name=="post" else "tin","boards","blue","boards","tin","ivory","boards"][row]
        tile = tiles[material].astype(float)
        # Each UV island is a single plank. Use one continuous strip of the swatch.
        if material=="boards":
            tile = tile.transpose(1,0,2)
        variants = []
        for col,x in enumerate([4,19,36,51]):
            strip = tile[::2,x:x+8].repeat(4,axis=1)
            base = strip.mean(axis=(0,1))
            detail = .11 if row in (7,10) else .83
            paint = rgb*(.94+.04*col)+(strip-base)*detail
            if row!=7:
                paint[:,0] *= .76
            variants.append(indexed(paint.clip(0,255),8))
        rows.append(np.concatenate(variants,axis=1))
    save(name,np.concatenate(rows[::-1]))
