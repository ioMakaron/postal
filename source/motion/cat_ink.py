"""Atlas for the second courier. Shared cell size and mouth registration with fox v003."""
from pathlib import Path
import bpy,struct,zlib
root=Path(__file__).resolve().parents[2]
assert (root/'source/motion/cat_refined.blend').is_file()
folder=root/'characters/textures'
def chunk(k,d):return struct.pack('>I',len(d))+k+d+struct.pack('>I',zlib.crc32(k+d))
def save(name):
    raw=b''.join(b'\0'+b''.join(row) for row in pixels)
    (folder/name).write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',64,64,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(raw))+chunk(b'IEND',b''))
def dot(x,y,c): pixels[y][x]=bytes.fromhex(c)
slate='5b586c'; shadow='403c53'; ink='2b2030'; cream='ffe4ab'; sand='f3bc81'
pixels=[[bytes.fromhex(slate)]*64 for _ in range(64)]
for y in range(32):
    for x in range(32):
        tone=shadow if y<6 else slate
        if 5<x<27 and y>=10:tone='da896b' if y<14+abs(x-16)//3 else sand
        dot(32+x,y,tone)
        edge=9+[0,1,1,2,2,1,0,0][x//4]
        dot(x,y+32,cream if y<edge-2 else sand if y<edge else slate if y<25 else shadow)
save('cat_ink.png')
for y in range(64):
    for x in range(64):
        tone=shadow if y<7 or x>32 else slate
        if y>=8 and x<1+(y-8)//4:tone=cream
        if y>=32-min(x//8,4):tone=cream
        if y>=42-min(5,x//7):tone=sand
        if x>=48:tone=cream
        dot(x,y,tone)
# Port the same four mouth drawings from the approved original sheet.
sheet=bpy.data.images.load(str(folder/'fox_muzzle.png'),check_existing=False)
sheet.colorspace_settings.name='Non-Color'
data=sheet.pixels[:]
for y in range(64):
    for x in range(48,64):
        i=((63-y)*64+x)*4
        pixels[y][x]=bytes(round(255*c) for c in data[i:i+3])
for y,w in enumerate([4,5,4,3,2,1]):
    for x in range(w):dot(x,32+y,ink if y else '60313a')
save('cat_muzzle.png')
print("Baked cat courier atlases",bpy.app.version_string)
