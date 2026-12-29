"""Build the shared 64 m meadow and yard tiles. Run with Blender --background --python."""
from pathlib import Path
import math
import bpy
import bmesh

source = Path(__file__).resolve().parent
output = source.parents[1] / "campaign" / "valley"
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
scene.unit_settings.scale_length = 1.0
bpy.context.preferences.filepaths.save_version = 0

def material(name, color):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.roughness = .93
    return mat

palette = [material("Meadow", (.23,.29,.085)), material("Gravel", (.43,.28,.14)),
           material("Ruts", (.24,.14,.065))]

def build(yard):
    name = "Yard" if yard else "Track"
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rows = []
    for i in range(65):
        x = i - 32
        bend = math.sin(math.pi*i/64)**2 * (1 if yard else 4) * math.sin(math.pi*i/32)
        verge = 2.5 + .12 * math.sin(i*math.pi/4)
        north = -16 if yard else -12
        offsets = [-32, north, bend-verge, bend-1.23, bend-.72, bend+.72, bend+1.23, bend+verge, 13, 32]
        rows.append([bm.verts.new((x,-z,0)) for z in offsets])
        if i:
            for j in range(len(offsets)-1):
                face = bm.faces.new([rows[i-1][j],rows[i-1][j+1],rows[i][j+1],rows[i][j]])
                if yard and -14 < x <= 14 and j==1:
                    face.material_index=1
                elif j in (3,5):
                    face.material_index=2
                elif 2 <= j <= 6:
                    face.material_index=1
    uv = bm.loops.layers.uv.new("Terrain")
    for face in bm.faces:
        for loop in face.loops:
            loop[uv].uv = loop.vert.co.xy / 4
    bm.to_mesh(mesh)
    bm.free()
    for mat in palette:
        mesh.materials.append(mat)
    obj = bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(output/(name.lower()+'.glb')),use_selection=True,export_format='GLB')
    return obj

build(False)
build(True).location.x = 64
bpy.ops.wm.save_as_mainfile(filepath=str(source/'terrain.blend'))
