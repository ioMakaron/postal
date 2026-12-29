"""Three NPC eye masks. Run blender -b --python-exit-code 1 -P this_file."""
from pathlib import Path
import struct
import zlib
import bpy

root = Path(__file__).resolve().parents[3]
assert (root / "source/chapter00/villagers/cast.png").is_file()
assert (root / "docs/art/character_pixels/v003/portrait.png").is_file()
out = root / "characters/textures/village_eyes.png"

# Each column is drawn from nose to temple. Rows grow down in expression UV.
# upper edge, lower edge, closed lash, widths of pupil rows
profiles = [
    # Borya has a heavy lid sloping down toward the outside of his eye.
    ([0,0,0,1,1,1,1,1,2,2,2,2,2,3,3,3],
     [3,5,7,8,8,9,9,9,9,9,9,9,8,8,7,5],
     [2,2,3,3,3,4,4,4,4,4,4,4,4,4,4,4],
     [2,4,4,6,6,6,4,4,2]),
    # Semyonych peers down over his glasses. Lift the outer corner.
    ([4,4,4,3,3,3,3,2,2,2,2,1,1,1,1,0,0],
     [7,9,10,10,11,11,11,11,11,10,10,9,9,8,7,6,4],
     [6,6,6,6,6,6,6,6,5,5,5,4,4,3,3,2,2],
     [2,4,4,4,4,4,4,4,2]),
    # Zina's wide arch rises to an outward-pointing corner.
    ([12,9,7,5,3,2,1,0,0,0,0,1,2,3,4,6,7,8],
     [14,14,14,14,14,14,14,14,14,13,13,13,12,12,11,10,9,9],
     [13,12,11,10,9,9,8,8,7,7,7,7,7,7,7,8,8,9],
     [2,4,4,6,6,6,6,8,8,8,8,8,6,6,4,2]),
]
# Three 32-square cells store R coverage, G fill, B pupil. The final cell
# packs one closed-lash pattern in each channel. Padding keeps mip levels apart.
width, height = 128, 32
image = bytearray(width*height*3)

def put(x,y,channel,value):
    assert 0 <= x < width and 0 <= y < height and 0 <= channel < 3
    image[(y*width+x)*3+channel] = value

for idx,(top,bottom,lash,pupil) in enumerate(profiles):
    assert len(top) == len(bottom) == len(lash)
    offset = 32*idx
    for x,(a,b,c) in enumerate(zip(top,bottom,lash)):
        assert a < b
        for y in range(a,b+1):
            put(offset+6+x,8+y,0,255)
            if 0 < x < len(top)-1 and a+2 <= y < b:
                put(offset+6+x,8+y,1,154 if y<a+4 else 255)
        put(102+x,8+c,idx,255)
        if 1 < x < len(top)-2:
            put(102+x,9+c,idx,255)
    for y,w in enumerate(pupil):
        for x in range(16-w//2,16+w//2):
            put(offset+x,16-len(pupil)//2+y,2,255)

def chunk(tag, data):
    return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data))
rows = b"".join(b"\x00"+image[p:p+width*3] for p in range(0,len(image),width*3))
out.write_bytes(b"\x89PNG\r\n\x1a\n" +
                chunk(b"IHDR",struct.pack(">IIBBBBB",width,height,8,2,0,0,0)) +
                chunk(b"IDAT",zlib.compress(rows,9)) + chunk(b"IEND",b""))
print(bpy.app.version_string,out,width,height)
