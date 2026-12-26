"""Build non-colour data textures sampled by courier_face.gdshader using Steam Blender."""
import bpy, numpy as np
from pathlib import Path
root=Path(__file__).resolve().parents[2]
def save(name,channels):
    data=np.stack(channels+[np.ones_like(channels[0])],axis=-1).astype(np.float32)
    h,w=data.shape[:2]
    image=bpy.data.images.new(name,width=w,height=h,alpha=True,is_data=True)
    image.pixels.foreach_set(data[::-1].copy().ravel())
    image.filepath_raw=str(root/(name+'.png'));image.file_format='PNG';image.save()
# Eyelid profile in rows 280..460 of art/10_fox.png. Texture sampled by
# distance from facial midline, cover 144 units with 512 horizontal samples.
ax=np.tile((np.arange(512)+.5)*144/512,(4,1))
xs=[20,24,29,36,43,51,60,70,81,91,100,108,115,122,126]
top=np.interp(ax,xs,[382,363,344,327,316,308,304,303,306,312,321,332,343,351,353])
bottom=np.interp(ax,xs,[383,384,385,386,386,386,385,383,381,378,375,371,365,358,354])
t=np.clip((ax-20)/106,0,1)
crease=377-22*t-16*np.sin(np.pi*t)
save('courier_lids',[(v-280)/180 for v in [top,bottom,crease]])
# Smooth signed masks. Red is the pupil, green the tongue and blue the lip.
y,x=(np.mgrid[0:256,0:256]+.5)/128-1
save('courier_features',[np.clip(1-np.hypot(x,y)*.6,0,1),np.clip(.5+y-.5-x*x,0,1),np.clip(1-.6*(np.abs(x)**2.3+y*y)**.5,0,1)])
