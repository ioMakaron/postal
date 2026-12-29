"""Run in a disposable Blender background process, after GLB export."""
from pathlib import Path
import bpy
root = Path(__file__).resolve().parents[2] / "campaign" / "valley"
marks={"bus_stop","lookout","boathouse","water_tower","silos","winch","windpump","elevator","windmill"}
tree_kits={"pine","pine_young","pine_wind","spruce","spruce_young","larch",
           "autumn_tree","aspen","rowan","apple","aspen_bare","rowan_bare","oak_bare","apple_bare","willow_bare","elm_bare",
           "pine_burnt","spruce_burnt","hollow_burnt","oak_burnt","split_burnt","orchard_burnt","snag_burnt"}
for name in sorted(marks)+sorted(tree_kits)+["region", "bridge", "home0", "home1", "home2", "birch", "birch_young", "birch_twin", "birch_bare", "birch_bare_twin", "birch_burnt", "grove", "brush", "stones", "rushes","home3","home4","home5","grasses","daisies","fern","windfall","hayroll","wire","pole","rail","sunflowers","logs","signpost"]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(root / (name+".glb")))
    meshes = [o for o in bpy.context.scene.objects if o.type=="MESH"]
    if name=="region":
        tiles=[o for o in meshes if o.name.startswith("Hill_")]
        far=[o for o in meshes if o.name.startswith("Ridge_")]
        assert len(tiles)==384 and len(far)==384 and len(meshes)==769
        by_name={o.name:o for o in meshes}
        for tile in tiles:
            lod=by_name[tile.name.replace("Hill_","Ridge_")]
            def rim(model):
                return {tuple(round(c,3) for c in v.co) for v in model.data.vertices if v.co.x in (0,500) or v.co.y in (0,-500)}
            assert rim(tile)==rim(lod) and len(lod.data.polygons)<500
        print("CHECK",len(far),"far tiles",len(far[0].data.polygons),"tris per tile")
        assert all(tuple(round(v) for v in o.dimensions[:2])==(500,500) for o in tiles)
        tris=sum(len(o.data.polygons) for o in tiles)
        assert tris==1920000
        print("CHECK",len(tiles),"tiles",tris,"triangles")
        continue
    assert len(meshes)==1
    obj = meshes[0]
    mesh = obj.data
    dims = tuple(round(d,2) for d in obj.dimensions)
    triangles = sum(len(p.vertices)-2 for p in mesh.polygons)
    print("CHECK", name, dims, triangles, "tris", len(mesh.materials), "materials")
    assert len(mesh.materials)<=1 and triangles<21000
    if name=="bridge":
        assert 48<=dims[0]<49 and dims[1]==7 and mesh.uv_layers.active
    else:
        assert len(mesh.color_attributes)==1
        tint = mesh.color_attributes[0].data
        assert min(min(c.color[:3]) for c in tint)<.45
        if name in marks:
            assert triangles<=6000 and dims[0]<=12 and dims[1]<=10 and 2<dims[2]<18
            assert min(p.area for p in mesh.polygons)>1.e-8
        elif name.startswith("home"):
            assert dims[0]<=16 and dims[1]<=14 and 5<dims[2]<6
        elif name=="grove":
            assert triangles==90 and 10<=dims[2]<=16
        elif name in ["brush","stones","rushes"]:
            assert .4<dims[2]<1.7 and triangles<=160
        elif name.startswith("birch"):
            assert mesh.uv_layers.active and triangles<=850
            assert (5 if name in ("birch_young","birch_burnt") else 8)<=dims[2]<=11
        elif name in tree_kits:
            assert mesh.uv_layers.active and len(mesh.materials)==1
            assert 2<dims[2]<15 and triangles<=900
            assert min(f.area for f in mesh.polygons)>1.e-8
        else:
            assert triangles<=2000 and 0<dims[2]<8
        if name=="home4":
            assert all(p.area>1e-8 for p in mesh.polygons), "Collapsed log"
