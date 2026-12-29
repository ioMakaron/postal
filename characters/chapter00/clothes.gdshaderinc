// The original GLB palette is the material mask. All coordinates in metres.
uniform sampler2D clothes : source_color, filter_nearest_mipmap,repeat_disable;

vec3 cloth_patch(int patch_no,float px,float py){
    vec2 origin=32.*vec2(float(patch_no%4),float(patch_no/4));
    return texture(clothes,(origin+clamp(vec2(px,py),vec2(.65),vec2(31.35)))/128.).rgb;
}

vec3 outfit(vec3 color,vec3 rest,int id){
    float x=abs(rest.x), y=rest.y, z=rest.z;
    // Palette comparisons are in sRGB for both Vulkan and Compatibility.
    vec3 c=color;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
    c=1.055*pow(max(c,vec3(0.)),vec3(1./2.4))-.055;
#endif
    float shoe=id==0?.18:(id==1?.139:.11);
    if(y<shoe && c.r<.65){
        float center=id==0?.22:.116;
        return cloth_patch(7,abs(x-center)*86.,(shoe-y)*32./shoe);
    }
    if(id==0){
        if(y>1.54 && c.b>c.r*.9){
            return cloth_patch(2,x*82.,(1.82-y)*60.);
        }
        // Keep the boar's hands, cheeks, snout and tusks intact.
        if(y>1.17 || (x>.4 && c.r>.57))return color;
        if(c.r>.69)return cloth_patch(11,8.,c.r>.83?24.:20.);
        if(y<.49 || (y<.56 && c.g<.24 && z<.3))
            return cloth_patch(6,16.+abs(x-.18)*72.,(.57-y)*79.);
        if(c.b<c.g*.68 && c.g>c.r*.72){
            float along=(1.143-y)*48.;
            if(x>.404 || z<0.)return cloth_patch(1,x*42.,along);
            return cloth_patch(0,x*51.,along);
        }
        if(y<.668)return cloth_patch(11,8.,y<.562?12.:16.);
        return cloth_patch(3,c.b>c.r*.58?6.:22.,(1.16-y)*56.);
    }
    if(id==1){
        // Copper rims and short temple bars in front of the face.
        if(y>1.265){
            if(z>.52 && y<1.418 && c.r>.34 && c.r<.48 && c.g<.28)
                return cloth_patch(11,8.,y>1.38?16.:12.);
            return color;
        }
        if(x>.23 && y<.7 && c.r<.38)return color;
        if(y<.61)return cloth_patch(6,abs(x-.102)*85.,(.61-y)*68.);
        if(c.b>c.r && c.b>.28)return cloth_patch(11,8.,27.);
        if(c.r>.8 && c.b<.48)return cloth_patch(11,8.,24.);
        if(c.r>.74){
            if(x<.19)return cloth_patch(11,8.,30.);
            return cloth_patch(5,x*50.,(1.2-y)*57.);
        }
        if(c.b>c.r*.64)return color;
        if(rest.x>.067 && rest.x<.18 && y>.80 && y<.95 && z>.127)
            return cloth_patch(11,8.,y>.913?12.:16.);
        return cloth_patch(4,x*56.,(1.24-y)*51.);
    }
    if(y>1.05)return color;
    if(c.b>c.g*.94 && c.r>c.b*1.35){
        float dip=max(0.,1.-abs(rest.x/.16-.19));
        float row=(1.032-y-.04*dip-.066*rest.x)*155.;
        if(y<.85)row=17.+(.85-y)*85.;
        return cloth_patch(9,mod(rest.x*148.+8.,16.)+8.,row);
    }
    if(y>.975 || (x>.27 && c.r>.77))return color;
    if(c.r>.89)return cloth_patch(11,8.,30.);
    if(c.g>c.r*.68 && c.b<c.g*.67){
        if(x>.26 || z<0.)return cloth_patch(1,x*54.,(.965-y)*60.);
        return cloth_patch(8,x*68.,(.965-y)*60.);
    }
    if(c.r>.66 && c.b<.31)return cloth_patch(11,8.,20.);
    if(y<.663 && c.r>.67){
        float fold=c.r<.82?16.:0.;
        return cloth_patch(10,fold+min(15.,x*53.),(.66-y)*68.);
    }
    if(y<.73 && c.r<.6)return cloth_patch(11,8.,12.);
    return color;
}
