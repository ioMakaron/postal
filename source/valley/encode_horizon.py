"""Optional silent review video from review_horizon.gd -- --frames (Blender 5.3)."""
from pathlib import Path
import bpy

root = Path(__file__).resolve().parents[2]
folder = root / ".godot/horizon_frames"
paths = [folder / f"{i:04d}.jpg" for i in range(324)]
assert all(f.is_file() for f in paths)
s = bpy.context.scene
strip = s.sequence_editor_create().strips.new_image("Valley", str(paths[0]), 1, 1)
for f in paths[1:]:
    strip.elements.append(f.name)
s.frame_start = 1
s.frame_end = len(paths)
strip.frame_final_duration = len(paths)
s.view_settings.view_transform = "Standard"
r = s.render
r.resolution_percentage = 100
r.resolution_x = 960
r.resolution_y = 540
r.fps = 24
r.image_settings.media_type = 'VIDEO'
r.image_settings.file_format = 'FFMPEG'
r.ffmpeg.format = 'MPEG4'
r.ffmpeg.codec = 'H264'
r.ffmpeg.constant_rate_factor = 'HIGH'
r.ffmpeg.audio_codec = 'NONE'
r.filepath = str(root / "docs/art/valley_review/horizon_v001/valley.mp4")
bpy.ops.render.render(animation=True)
print("Video",r.filepath,Path(r.filepath).stat().st_size)
