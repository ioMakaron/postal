from pathlib import Path
from math import sin, cos, tau
import random
import bpy
import bmesh
from mathutils import Vector

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1] / "campaign/valley"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
scene.unit_settings.scale_length = 1
mat = bpy.data.materials.new("Autumn | canopy")
mat.use_nodes = True
nodes = mat.node_tree.nodes
color = nodes.new("ShaderNodeVertexColor")
color.layer_name = "Tint"
shader = nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value = .92
mat.node_tree.links.new(color.outputs["Color"],shader.inputs["Base Color"])
rng = random.Random(1256)

def face(verts, tint, value=1):
    f = mesh.faces.new(verts)
    shade = rng.uniform(.87,1.08)*value
    for loop in f.loops:
        loop[layer] = tuple(min(1,(c/255)**2.2*shade) for c in bytes.fromhex(tint))+(1,)

def radial(a):
    return Vector((cos(a),sin(a),0))

def stem(a,b,r,s,tint,n=5):
    axis=(b-a).normalized()
    u=axis.cross(Vector((1,0,0)) if abs(axis.x)<.98 else Vector((0,1,0))).normalized()
    v=axis.cross(u)
    rings=[]
    for p,radius in [(a,r),(b,s)]:
        rings.append([mesh.verts.new(p+radius*(u*cos(tau*i/n)+v*sin(tau*i/n))) for i in range(n)])
    lower,upper=rings
    for i in range(n):
        face([lower[i-1],lower[i],upper[i],upper[i-1]],tint)
    face(lower[::-1],tint)
    face(upper,tint)

def tuft(center,r,h,tint,needles=False):
    n=14 if needles else 6
    top=mesh.verts.new(center+Vector((0,0,h)))
    low=mesh.verts.new(center-Vector((0,0,h*(.18 if needles else .72))))
    ring=[]
    for i in range(n):
        scale=rng.uniform(.78,1.18)
        z=rng.uniform(-.2,.15)
        if needles:
            scale*=.58 if i%2 else 1
            z+=.2 if i%2 else -.16
        ring.append(mesh.verts.new(center+radial(i*tau/n)*scale*r+Vector((0,0,z*h))))
    for i in range(n):
        face([top,ring[i-1],ring[i]],tint)
        face([low,ring[i],ring[i-1]],tint,.56)
