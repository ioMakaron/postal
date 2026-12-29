"""Rebuild all detailed trees with Steam Blender. Pixel inputs come from build_pixels.py.
Each generator resets the scene and saves its own editable source and runtime meshes.
"""
from pathlib import Path
import runpy

here=Path(__file__).resolve().parent
for kit in ("birches","conifers","deciduous","charred"):
    runpy.run_path(str(here/("build_"+kit+".py")), run_name="__main__")
