"""Original 64px colour atlas for the postal fox. Run with Steam Blender."""
from pathlib import Path
import bpy, struct, zlib
root=Path(__file__).resolve().parents[2]
assert (root/'source/motion/fox_refined.blend').exists()
out=root/'characters/textures/fox_ink.png'
canvas=[[bytes.fromhex("ea661e")]*64 for _ in range(64)]
def dot(x,y,c):
    canvas[y][x]=bytes.fromhex(c)
def stamp(x,y,rows,colors):
    for j,row in enumerate(rows):
        for i,k in enumerate(row):
            if k!='.':dot(x+i,y+j,colors[int(k)])
red='e75d20'; dark='c54119'; gold='ff963a'; amber='fc7a20'
ivory='ffe5ac'; cream='f4bd80'; ochre='e78e53'; brown='85342c'
# Face, from centreline to whiskers. A stepped high cheek under the eye.
# Face half, 4.5 expression units per pixel. Top row is 239.
fur_line=[31,31,32,32,33,33,33,33,33,33,33,33,33,33,32,32,
      32,32,32,31,31,31,30,30,30,29,29,28,28,27,27,27,
      28,28,28,27,27,27,26,26,26,26,25,25,25,25,25,25]
for x in range(32):
    for y in range(32):
        # Ear lining, warm base and broken dark tip.
        edge=7
        ear=brown if y<edge else dark if y<edge+2 else red
        if y>11 and x>6 and x<26: ear=ochre if y<16+abs(x-16)//3 else cream

        dot(x+32,y,ear)
        # Brush, light tip broken into stepped clumps with two isolated sparks.
        t=10+[0,0,1,1,2,2,3,3,2,2,1,1,0,0,0,0][x//2]
        col=ivory if y<t-3 else cream if y<t else amber if y<t+3 else red
        if y>26:col=dark
        dot(x,y+32,col)
def chunk(k,d):return struct.pack('>I',len(d))+k+d+struct.pack('>I',zlib.crc32(k+d))
raw=b''.join(b'\0'+b''.join(row) for row in canvas)
out.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',64,64,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(raw))+chunk(b'IEND',b''))
print(bpy.app.version_string,out)

# Mirrored eye, from the bridge outward. Packed coverage, amber ramp, pupil.
# Each entry is one authored column, ranges are inclusive.
top=[17,13,10,8,6,5,4,3,2,2,1,1,1,1,2,2,3,4,5,6,8,10,12,13]
bottom=[18,18,18,18,18,18,18,18,18,18,18,17,17,17,17,16,16,16,15,15,14,14,13,13]
eyes=[[[0,0,0] for x in range(32)] for y in range(32)]
for x,(a,b) in enumerate(zip(top,bottom)):
    for y in range(a,b+1):
        inside=a+2<=y<b-1 and 0<x<22
        eyes[y+1][x+1][:2]=[255,(160 if y<7 else 255) if inside else 0]
# Pupil mask in its own channel, tall dark shape with flat central runs.
for y,w in enumerate([2,4,6,6,8,8,8,8,8,8,8,8,8,8,8,8,8,6,6,4,2]):
    for x in range(12-w//2,12+w//2):
        eyes[y][x][2]=255
# Curved closed lash. R channel below the neutral eye.
for x,y in enumerate([7,6,5,5,4,4,3,3,2,2,2,1,1,1,1,1,1,1,2,2,2,3,3,4]):
    for k in range(2 if 1<x<22 else 1):
        eyes[22+y+k][x+1][0]=255
raw=b''.join(bytes([0]+[v for px in row for v in px]) for row in eyes)
out.with_name('fox_eyes.png').write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',32,32,8,2,0,0,0))
    +chunk(b'IDAT',zlib.compress(raw,9))+chunk(b'IEND',b''))

# Full symmetric face field plus four mouth shapes on a single 64px sheet.
canvas=[[bytes.fromhex("ea661e")]*64 for _ in range(64)]
for x in range(64):
    for y in range(64):
        col=red
        if x>=48:col=ivory
        else:
            if y<6 or x>31:col=dark
            if y<3 and x<13:col=brown
            if y<7 and x<12:col=dark
            if y>=fur_line[x]-1:col=ivory
            if y>=42-min(5,x//7):col=cream
            if y>=46-min(4,x//8):col=cream
            if y>50:col='bd5725'
        dot(x,y,col)
# Keep forehead and muzzle clear, let the silhouette define the fur.
# Small umber nose, lower shadow. No glints on the eyes.
ink='301d25'
stamp(0,32,['0000.','11110','1111.','111..','11...','1....'],['633133',ink])
# Four mouth poses in the spare vertical strip. Neutral, vowel, smile.
for j,rows in enumerate([
    ['1.......','1.......','1.....1.','.11..11.','..111...'],
    ['1.......','1111....','22221...','22221...','33331...','3331....','111.....'],
    ['1.......','11111111','2222221.','222221..','33331...','1111....'],
    ['1.......','1.......','111.....','...11...','.....1..','......1.']]):
    stamp(50,2+j*14,rows,[ivory,ink,'6b292b','e56a53'])
raw=b''.join(b'\0'+b''.join(row) for row in canvas)
out.with_name('fox_muzzle.png').write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',64,64,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(raw))+chunk(b'IEND',b''))
