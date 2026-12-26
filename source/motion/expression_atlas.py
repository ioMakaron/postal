"""Rasterize original vector eyelids and mouth poses into a transparent 4x3 flipbook."""
import numpy as np

def atlas(who):
    size=512
    h=320
    y,x=np.mgrid[0:h,0:size]
    x=(x+.5)*288/size-144
    y=280+(y+.5)*180/h
    ax=np.abs(x)
    # The eyes on the model sheet meet the outer and inner corners at
    # rows 354 and 382. Preserve this slope when lowering the eyelid.
    t=np.clip((ax-20)/106,0,1)
    top=np.interp(ax,[20,24,29,36,43,51,60,70,81,91,100,108,115,122,126],[382,363,344,327,316,308,304,303,306,312,321,332,343,351,353])
    bot=np.interp(ax,[20,24,29,36,43,51,60,70,81,91,100,108,115,122,126],[383,384,385,386,386,386,385,383,381,378,375,371,365,358,354])
    ink='291c20'
    light='ffbb45' if who=='cat' else 'ffda98'
    full=np.zeros((h*3,size*4,4),dtype='float32')
    for j in range(12):
        a=full[(j//4)*h:(j//4+1)*h,(j%4)*size:(j%4+1)*size,:]
        def fill(mask,color):
            a[mask]=[*(int(color[k:k+2],16)/255 for k in (0,2,4)),1]
        valid=(ax>=20)&(ax<126)
        if who=='cat':fill((ax<(y-276)*.275)&(y>278)&(y<389),'f7cb94')
        if j in (2,7):
            line=377-22*t-(16 if j==2 else 24)*np.sin(np.pi*t)
            fill(valid&(np.abs(y-line)<(1+6*np.sin(np.pi*t))),ink)
        else:
            upper=top.copy()
            lower=bot.copy()
            if j==1:upper=np.maximum(upper,355-10*t)
            if j==5:
                lower-=5*np.sin(t*np.pi)
                upper=np.maximum(upper,368-32*t)
            if j==6:upper-=10*np.sin(t*np.pi)
            lid=(y>=upper)&(y<=lower)&valid
            fill(lid,ink)
            fill(lid&(y>=upper+7.5)&(y<lower-1.7)&(ax<120),light)
            pupil=44 if who=='cat' else 36
            if j in (3,4):pupil+=np.sign(x)*(34 if j==4 else -34)+18
            if j==6:pupil=49
            fill(lid&(((ax-pupil)/(11 if j==6 else 22))**2+((y-350)/(23 if j==6 else 47))**2<=1),ink)
        fill((ax<=1.5)&(y>401)&(y<417),ink)
        if j in (6,7,8,9,11):
            w,height={6:(13,25),7:(32,34),8:(15,10),9:(21,20),11:(27,27)}[j]
            q=np.minimum(1,ax/w)
            line=416-(6*q*q if j in (7,11) else 0)
            interior=(ax<w)&(y>=line)&(y<line+height*(1-q*q)**.88)
            if j==6:interior=(x/w)**2+((y-426)/13)**2<1
            fill(interior,ink)
            fill(interior&(ax<w-1.6)&(y>line+1)&(y<line+height*(1-q*q)**.88-1.5),'692826')
            fill(interior&(y>line+height*.48+height*q*q*.9),'cf5543')
        else:
            line=416+5*np.sin(ax/30*np.pi)-4*(ax/30)**3
            if j in (5,10):line=416+12*(ax/30)**2
            fill((ax<=30)&(np.abs(y-line)<1.9),ink)
    img=b.data.images.new('Expression_'+who,width=size*4,height=h*3,alpha=True)
    rgb=full[:,:,:3]
    rgb[:]=np.where(rgb<=.04045,rgb/12.92,((rgb+.055)/1.055)**2.4)
    img.pixels.foreach_set(full[::-1].copy().ravel())
    img.filepath_raw=str(D/(who+'_expressions.png'))
    img.file_format='PNG';img.save();img.pack()
    return img

image=atlas(who)
nt=mat.node_tree
p=nt.nodes.get('Principled BSDF')
p.inputs['Roughness'].default_value=.91
p.inputs['Specular IOR Level'].default_value=.15
color=nt.nodes.new("ShaderNodeVertexColor");color.layer_name='Palette'
mix=nt.nodes.new('ShaderNodeMixRGB')
tex=nt.nodes.new('ShaderNodeTexImage')
tex.image=image
tex.extension='EXTEND'
uvin=nt.nodes.new('ShaderNodeTexCoord')
mapping=nt.nodes.new('ShaderNodeMapping')
mapping.inputs['Scale'].default_value=(.25,1/3,1)
mapping.inputs['Location'].default_value=(0,2/3,0)
nt.links.new(uvin.outputs['UV'],mapping.inputs[0])
nt.links.new(mapping.outputs[0],tex.inputs['Vector'])
nt.links.new(color.outputs[0],mix.inputs[1])
nt.links.new(tex.outputs[0],mix.inputs[2])
nt.links.new(tex.outputs[1],mix.inputs[0])
nt.links.new(mix.outputs[0],p.inputs['Base Color'])
for node,xpos,ypos in [(uvin,-1300,0),(mapping,-1070,0),(tex,-820,0),(color,-785,-350),(mix,-475,0),(p,-170,0)]:
    node.location=(xpos,ypos)
b.ops.wm.save_as_mainfile(filepath=str(out)+'.blend')
