"""Bake three hand-patterned material masks, one RGB texel per 1.3 cm.
Run in Blender's Python. The base hues stay in the rig's original palette."""
from pathlib import Path
import random, struct, zlib
import bpy

root = Path(__file__).resolve().parents[2]
assert (root/'docs/Postal_Astra_Art03/art/10_fox.png').is_file()
assert (root/'source/chapter00/villagers/cast.png').is_file()
out = root/'characters/textures/coat_pixels.png'
rng = random.Random(1903)
n = 32
pixels = [[[128,128,128] for x in range(n)] for y in range(n)]

def stamp(channel, pattern, shades, count):
    for _ in range(count):
        x,y = rng.randrange(n),rng.randrange(n)
        flip = rng.choice([-1,1])
        for j,row in enumerate(pattern):
            for i,c in enumerate(row):
                if c != '.':
                    pixels[(y+j)%n][(x+flip*i)%n][channel] = shades[int(c)]

# Broad clusters separated by clean palette areas. No checkerboard grain.
stamp(0, ['111....','..111..','.0..11.','..000..','....00.'], [111,140], 5)
stamp(0, ['.11','..0'], [117,145], 3)
stamp(1, ['...11','..11.','.00..','00...'], [115,144], 6)
stamp(1, ['111','00.'], [118,147], 4)
stamp(2, ['...000','00011.','.11...'], [111,150], 6)

def chunk(tag, data):
    return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
raw = b''.join(bytes([0]+[v for px in row for v in px]) for row in pixels)
out.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',n,n,8,2,0,0,0))
                +chunk(b'IDAT',zlib.compress(raw,9))+chunk(b'IEND',b''))
print(bpy.app.version_string, out)

# Two hand-placed motifs in a 16x16 mask. Top: short cheek tufts.
# Bottom: repeating diamond embroidery with a central running stitch.
art = [
    "................",
    ".........+++....",
    ".......++++.....",
    ".....+++........",
    "...........+++..",
    ".........+++....",
    "....++..........",
    "................",
    "................",
    ".......++.......",
    "......+..+......",
    "..++.+.++.+.++..",
    "......+..+......",
    ".......++.......",
    "................",
    ".++++...++++....",
]
assert all(len(row)==16 for row in art)
raw=b''.join(bytes([0]+[255 if c=='+' else 0 for c in row]) for row in art)
out.with_name('stitch_pixels.png').write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',16,16,8,0,0,0,0))
    +chunk(b'IDAT',zlib.compress(raw,9))+chunk(b'IEND',b''))
