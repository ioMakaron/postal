"""Steam Blender, -b -P source/chapter00/villagers/pixel_clothes.py
One sheet for the three chapter-zero villagers. Every tile is painted in bind
space. No per-triangle grain, no camera projection, no character mesh changes.
"""
from pathlib import Path
import struct
import zlib
import bpy

root=Path(__file__).resolve().parents[3]
for ref in ('source/chapter00/villagers/cast.png','docs/art/character_pixels/v003/front.png',
            'docs/art/character_pixels/v003/uniform.png'):
    assert (root/ref).exists()
# Lettered ramps share shadows and gold highlights with the postal kit.
inks=dict(D='241e2a',N='383445',B='4b4d62',L='696a81',A='544148',
          W='532f26',C='874a34',T='b87042',R='a95a27',G='ed9938',Y='ffce6c',
          O='51502e',K='78703a',H='a3944c',J='382f24',F='6c5350',
          P='5b2334',M='903346',S='bf5051',I='ffe5b1',E='dfaa79',U='c2845e',
          V='713a24',Z='9c542b',X='b76539',Q='344e76')
image=[['D']*128 for _ in range(128)]
def box(x,y,w,h,key):
    assert 0<=x<x+w<=32 and 0<=y<y+h<=32
    for row in image[oy+y:oy+y+h]:
        row[ox+x:ox+x+w]=[key]*w
def tile(n,key):
    global ox,oy
    ox,oy=(n%4)*32,(n//4)*32
    box(0,0,32,32,key)
def stripe(y,h,key):
    box(0,y,32,h,key)
def mark(x,y,rows):
    for j,row in enumerate(rows):
        for i,k in enumerate(row):
            if k!='.':box(x+i,y+j,1,1,k)

# Borya. Broad olive panels with a reinforced pocket and lined hem.
tile(0,'K')
stripe(0,6,'O')
stripe(6,1,'H')
stripe(29,1,'H')
stripe(30,2,'O')
box(6,15,2,14,'O')
box(8,15,1,14,'H')
box(10,12,12,12,'O')
box(11,14,10,9,'K')
box(10,12,12,2,'H')
box(10,14,12,1,'O')
# Coat backs and sleeves.
tile(1,'K')
stripe(0,5,'O')
stripe(6,1,'H')
stripe(25,1,'H')
stripe(26,6,'O')
stripe(28,1,'J')
# Cap. Separate front peak and a stepped seam across the crown.
tile(2,'N')
stripe(0,8,'B')
stripe(8,1,'L')
stripe(10,4,'D')
stripe(14,1,'B')
for i in range(5):box(3+i*2,i,3,1,'L')
stripe(15,17,'D')
# Ribbed jumper and contrasting leather collar.
tile(3,'A')
stripe(0,7,'N')
stripe(7,1,'F')
stripe(10,9,'F')
stripe(24,8,'N')
box(16,0,16,32,'W')
box(16,7,16,1,'C')
box(16,10,16,2,'D')

# Semyonych. Deliberate large argyle diamonds. Ribbed waistband.
tile(4,'Z')
for y in range(32):
    for x in range(32):
        r=abs((x+5)%12-6)+abs((y+1)%16-8)*.75
        if r<4:box(x,y,1,1,'X')
        if 5.3<=r<=6.1:box(x,y,1,1,'V')
stripe(0,6,'V')
stripe(6,1,'T')
stripe(27,5,'V')
stripe(28,1,'T')
for x in range(1,32,4):box(x,29,2,2,'W')
# Shirt cuff, V collar, rolled sleeves.
tile(5,'I')
stripe(0,6,'E')
stripe(7,2,'U')
stripe(18,3,'E')
stripe(21,2,'U')
stripe(25,1,'E')
stripe(31,1,'E')
# Trousers, long left half and cuffed right half.
tile(6,'A')
stripe(0,6,'D')
stripe(23,2,'N')
stripe(27,5,'N')
stripe(30,2,'D')
for x in (4,20):box(x,6,2,11,'F')
box(16,25,16,1,'F')
box(16,26,16,3,'A')
# Shoes of three sizes. A stepped toe and a dark welt.
tile(7,'C')
stripe(0,8,'W')
stripe(9,2,'T')
stripe(21,1,'T')
stripe(22,3,'W')
stripe(25,7,'D')
mark(0,15,['TTTTTTT......','......TTT....','........TTT..'])

# Zina. Olive fitted coat, patch pockets and deeper shadow under scarf.
tile(8,'K')
stripe(0,7,'O')
stripe(28,1,'H')
stripe(29,3,'O')
box(4,6,1,22,'H')
box(5,7,1,22,'O')
box(8,18,10,8,'O')
box(9,20,8,5,'K')
box(8,18,10,1,'H')
# Knitted diamonds on folded scarf, lower section for hanging tails.
tile(9,'M')
stripe(0,3,'P')
stripe(4,1,'S')
stripe(15,2,'P')
stripe(25,1,'S')
stripe(30,2,'P')
for x in (0,16):
    mark(x,6,['.......YY.......','......Y..Y......','.....Y....Y.....',
              '..YY.Y.YY.Y.YY..','.....Y....Y.....','......Y..Y......',
              '.......YY.......'])
    box(x+3,27,10,1,'Y')
# Skirt follows the base folds. Woven double border.
tile(10,'E')
stripe(0,10,'U')
for x in range(3,31,7):box(x,14,2,10,'U')
stripe(24,1,'U')
stripe(26,2,'I')
stripe(30,2,'U')
box(16,9,16,15,'U')
# Gloves, leather belt, buttons and glasses. Small solid-colour regions.
tile(11,'W')
stripe(0,6,'A')
stripe(6,4,'D')
stripe(10,4,'W')
stripe(14,4,'C')
stripe(18,4,'G')
stripe(22,4,'Y')
stripe(26,3,'Q')
stripe(29,3,'I')
# Last row pads the square atlas with repeated backing colours for mips.
for i,key in enumerate(('O','V','E','A'),12):tile(i,key)
def chunk(tag,body):
    return struct.pack('>I',len(body))+tag+body+struct.pack('>I',zlib.crc32(tag+body))
pixels=b''.join(b'\0'+b''.join(bytes.fromhex(inks[c]) for c in line) for line in image)
out=root/'characters/textures/village_clothes.png'
out.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',128,128,8,2,0,0,0))+
                chunk(b'IDAT',zlib.compress(pixels,9))+chunk(b'IEND',b''))
print(bpy.app.version_string,out)
