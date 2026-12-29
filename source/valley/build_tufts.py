"""Blender 5.3 meadow. Reference rural_valley/pixel_materials/v001/03_flora.png
and rural_valley/v001/07_materials.png, lower meadow and golden flower swatches.
Run blender -b --factory-startup -P source/valley/build_tufts.py.
"""
from pathlib import Path
import struct
import zlib
exec((Path(__file__).parent/'vegetation_base.py').read_text(encoding="utf-8"))

# Eight 32 px tiles, hand-selected autumn palette. Coordinates start at the roots.
atlas = [bytearray(128*4) for _ in range(64)]
def dot(x,y,c):
    if 0 <= x < 32 and 0 <= y < 32:
        i = 4*((tile%4)*32+x)
        atlas[(tile//4)*32+31-y][i:i+4] = bytes.fromhex(c+"ff")

def bloom(x,y,cream):
    colours = ("b47022","ffce53","fff1b0","fffbe1") if cream else ("a14715","f99a1c","ffc435","ffe875")
    shape = ("..33..","22.233","221122",".2002.","12.21.",".1..1.")
    for j,row in enumerate(shape):
        for i,k in enumerate(row):
            if k != '.': dot(x+i-2,y+3-j,colours[int(k)])

def blade(x,y,h,dx,palette):
    for k in range(h+1):
        t = k/h
        u = round(x+dx*(t*t*.65+t*.35))
        idx = min(3,int(t*4))
        dot(u,y+k,palette[idx])
        if t < .72: dot(u-1,y+k,palette[max(0,idx-1)])
        if .25 < t < .63: dot(u+1,y+k,palette[idx])

olive = ("474922","68712f","8e903d","b8b654")
gold = ("5d5128","8c712d","b78d36","e1b34f")
straw = ("68482b","ad783e","d6a558","f4cf83")
fern = ("344528","52682f","738536","abb44e")
for tile in range(8):
    for j in range(15):
        x = rng.randint(6,25)
        h = rng.randint(10,24 if tile<4 else 15)
        dx = rng.randint(max(-9,2-x),min(9,29-x))
        colours = rng.choice([olive,olive,gold] if tile!=3 else [gold,straw])
        blade(x,0,h,dx,fern if tile>=6 else colours)
    if 4<=tile<=5:
        for x,y,dx in [(7,22,-4),(16,28,2),(24,20,3)]:
            blade(x-dx,0,y,dx,olive)
            bloom(x,y,tile==4)
    if tile>=6:
        for x,h,dx in [(12,22,-8),(15,29,1),(18,23,9)]:
            blade(x,0,h,dx,fern)
            for y in range(9,h,3):
                t=y/h
                u=round(x+dx*(t*t*.65+t*.35))
                for s in [-1,1]:
                    for i in range(1,round(8-5*t)):
                        dot(u+s*i,y+i//2,fern[2])
                        dot(u+s*i,y+i//2+1,fern[3 if t>.5 else 1])

def chunk(tag, data):
    return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data))
path=OUT/"pixels"/"tufts.png"
path.write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",128,64,8,6,0,0,0))+
                 chunk(b"IDAT",zlib.compress(b"".join(b"\0"+row for row in atlas),9))+chunk(b"IEND",b""))

# Preview uses a packed atlas. Godot binds the one external atlas on all cards.
tex=nodes.new("ShaderNodeTexImage")
tex.image=bpy.data.images.load(str(path))
tex.image.pack()
tex.interpolation="Closest"
mat.node_tree.links.new(tex.outputs["Color"],shader.inputs["Base Color"])
mat.node_tree.links.new(tex.outputs["Alpha"],shader.inputs["Alpha"])
up=Vector((0,0,1))
for index,(name,tiles) in enumerate([("grasses",[0,1,2,3,1,2,0]),("daisies",[4,1,5,0,4,2,5]),("fern",[6,7,6,7,6])]):
    mesh=bmesh.new()
    uv=mesh.loops.layers.uv.new("UVMap")
    for k,tile in enumerate(tiles):
        a=k*2.399
        base=radial(a)*(.31*k**.5)-up*.105
        size=rng.uniform(.68,.92) if tile!=3 else .85
        right=radial(k*1.12+.4)*(size*.52)
        tip=base+up*size+radial(a)*rng.uniform(.09,.24)
        f=mesh.faces.new([mesh.verts.new(p) for p in (base-right,base+right,tip+right,tip-right)])
        for loop,(u,v) in zip(f.loops,[(0,0),(1,0),(1,1),(0,1)]):
            loop[uv].uv=((tile%4+u)/4,(1-tile//4+v)/2)
    data=bpy.data.meshes.new(name)
    mesh.to_mesh(data)
    mesh.free()
    data.materials.append(mat)
    data.update()
    assert not data.validate()
    obj=bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    bpy.context.view_layer.update()
    print("KIT",name,tuple(obj.dimensions),len(data.polygons)*2)
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+".glb")),export_format="GLB",
                              use_selection=True,export_yup=True,export_materials="NONE",export_texcoords=True)
    obj.select_set(False)
    obj.location.x=index*3
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"tufts.blend"))
