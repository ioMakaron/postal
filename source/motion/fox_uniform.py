"""Postal fox. 64x64 material sheet, no resampling or screen effects."""
from pathlib import Path
import bpy, struct, zlib
root=Path(__file__).resolve().parents[2]
assert (root/'docs/Postal_Astra_Art03/art/10_fox.png').is_file()
out=root/'characters/textures/fox_uniform.png'
# Three values per fabric. Shared plum shadow and amber trim.
palette=dict(D='151d35',N='263657',B='344e76',L='4d6b8c',
             P='2b2030',W='552f2b',C='874a34',T='b87042',
             G='ee9423',Y='ffcb58',R='a95a27',I='ffedb9',
             S='49415a',A='362f45',H='766271')
canvas=[['D']*64 for _ in range(64)]
def rect(x,y,w,h,key):
    assert x+w<=64 and y+h<=64
    for row in canvas[y:y+h]:row[x:x+w]=[key]*w
def draw(x,y,rows):
    for j,row in enumerate(rows):
        for i,k in enumerate(row):
            if k!='.':canvas[y+j][x+i]=k
# Coat half, 16 x 32. Lapel, placket, pocket flap, piping at hem.
rect(0,0,16,32,'N')
rect(0,0,16,6,'B')
rect(0,0,1,32,'D')
rect(1,8,1,19,'B')
draw(0,1,['DDDDDDDDDD......','DDDDDDDDD.......','DDDDDDDL........',
          'DDDDDDL.........','DDDDDL..........','DDDDL...........',
          'DDDL............','DDL.............','DL..............'])
draw(4,17,['BBBBBBBBBB','LLLLLLLLLL','BBBBBBBBBB','DBBBYYBBBD',
           'DNNNGGNNND','DDDDDDDDDD','DNNNNNNNND','DNNNNNNNND','DDDDDDDDDD'])
rect(0,27,16,1,'B')
rect(0,28,16,4,'D')
# Cap front, small winged badge, bound brim, sleeve folds.
rect(16,0,16,16,'N')
rect(16,0,16,4,'B')
draw(16,2,['................','................','NNNBBB..........',
           'Y...............','YYYYYY..........','GYYY............','GG..............'])
rect(16,11,16,1,'B')
rect(16,12,16,4,'D')
rect(16,16,16,16,'N')
rect(16,16,16,3,'B')
draw(16,21,['....BBBBBBBB....','......BBBB......','........BB......'])
rect(16,28,16,1,'B')
rect(16,29,16,3,'D')
# Gloves and boots. Distinct edge, inset toe and cuff.
rect(32,0,16,16,'W')
rect(32,0,16,2,'C')
rect(32,3,16,2,'P')
rect(32,6,16,2,'C')
rect(32,14,16,2,'P')
rect(32,16,16,16,'W')
rect(32,17,16,1,'T')
rect(32,18,16,2,'C')
rect(32,20,16,1,'P')
draw(32,25,['....CCCCCCCC....','..CCCTTTTCCCC...','..WWWWWWWWWWWW..'])
rect(32,28,16,1,'C')
rect(32,29,16,3,'P')
# Trousers and leather straps.
rect(48,0,16,16,'A')
rect(48,0,16,4,'P')
rect(48,10,16,3,'P')
rect(48,13,16,3,'P')
rect(48,16,16,16,'C')
rect(48,16,4,16,'W')
rect(52,16,1,16,'C')
rect(59,16,5,16,'W')
# Back, gold band, hardware, sole, steel and letter.
rect(0,32,16,32,'N')
rect(0,32,16,6,'B')
rect(0,38,16,1,'D')
rect(0,39,16,1,'B')
rect(0,59,16,1,'B')
rect(0,60,16,4,'D')
rect(16,32,16,16,'G')
rect(16,32,16,4,'Y')
rect(16,45,16,3,'R')
rect(16,48,16,16,'G')
rect(16,48,16,6,'Y')
rect(16,59,16,5,'R')
rect(32,32,16,16,'P')
rect(32,48,16,16,'S')
rect(32,48,16,6,'H')
rect(48,32,16,16,'I')
rect(48,48,16,16,'W')
def chunk(k,d):return struct.pack('>I',len(d))+k+d+struct.pack('>I',zlib.crc32(k+d))
raw=b''.join(b'\0'+b''.join(bytes.fromhex(palette[c]) for c in row) for row in canvas)
out.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',64,64,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(raw))+chunk(b'IEND',b''))
print(bpy.app.version_string,out)
