uniform sampler2D muzzle : source_color, filter_nearest_mipmap,repeat_disable;
uniform sampler2D fox_ink : source_color, filter_nearest_mipmap, repeat_disable;
uniform sampler2D rest_map : filter_nearest, repeat_disable;

varying vec3 rest_position;
void vertex(){
    rest_position=texelFetch(rest_map,ivec2(VERTEX_ID%256,VERTEX_ID/256),0).xyz;

}
uniform sampler2D uniform_sheet : source_color,filter_nearest_mipmap,repeat_disable;
vec3 swatch(vec2 tile,vec2 point,float h){
    vec2 pixel=tile*16.+clamp(point,vec2(.55),vec2(15.45,h-.55));
    return texture(uniform_sheet,pixel/64.).rgb;
}
vec3 block_colour(vec3 original,vec3 c,vec3 r){
    float x=abs(r.x);
    float y=r.y;
    vec2 uv=vec2(0.);
    bool ginger=c.r>.46 && c.g<.15 && c.b<.04;
    bool pale=c.r>.5 && c.g>.23 && c.b>.065;
    // Preserve the cat whiskers and the original cap palette.
    if(cat){
        bool grey=c.r>.04 && c.b>c.r && c.b<.22;
        bool tail=r.z<-.16 && y<1.12 && (grey||pale);
        if(tail){
            vec2 tile=vec2((x-.51)*155.+12.,(.99-y)*89.);
            return texture(fox_ink,(vec2(0.,32.)+clamp(tile,vec2(1.),vec2(30.)))/64.).rgb;
        }
        if(y>1.12 && (grey || pale || (x<.045 && r.z>.27 && y<1.34))){
            if(y>1.56 && x>.17 && r.z<.1 && (pale || y>1.68)){
                vec2 tile=clamp(vec2((x-.17)*107.,(1.87-y)*102.),vec2(1.),vec2(30.));
                if(grey && tile.y>8.)tile.x=3.;
                return texture(fox_ink,(vec2(32.,0.)+tile)/64.).rgb;
            }
            if(r.z<.012)return original;
            vec2 q=vec2(x*383.,654.-y*383.)/4.5;
            return texture(muzzle,clamp(q,vec2(.5),vec2(46.,50.))/64.).rgb;
        }
    }
    bool navy=c.b>c.r*1.6 && c.b<.14;
    if(y>1.12 && (ginger||pale||(r.z>.038 && r.y<1.38 && c.r>.22 && c.g<.13)|| (r.z>.23 && x<.057 && y<1.38 && y>1.24))){
        if(y>1.56 && x>.17 && r.z<.11 && (pale || y>1.69)){
            uv=vec2(32.,0.)+clamp(vec2((x-.17)*100.,(2.-y)*80.),vec2(1.),vec2(30.));
            if(ginger && uv.y>10.)uv.x=35.;
        }else{
            if(r.z<.015)return original;
            vec2 q=vec2(x*383.,654.-y*383.)/4.5;
            return texture(muzzle,clamp(q,vec2(.5),vec2(46.,50.))/64.).rgb;
        }
    }else if(r.z<-.13 && y<1. && (ginger||pale)){
        uv=vec2(0.,32.)+clamp(vec2(x*83.+r.z*19.+10.,(1.-y)*41.),vec2(1.),vec2(30.));
    }else if(navy){
        if(y>1.4){
            if(c.b<.04)return swatch(vec2(1,0),vec2(8,14),16.);
            return swatch(vec2(1,0),vec2(r.z<.04?13.:x*70.,(1.87-y)*71.),16.);
        }
        if(y<.64)return swatch(vec2(1,0),vec2(8,14),16.);
        if(x>.21)return swatch(vec2(1,1),vec2(r.z*84.+8.,(1.04-y)*52.),16.);
        return swatch(vec2(0,r.z<0.?2.:0.),vec2(x*76.,(1.08-y)*69.),32.);
    }else if(c.r>.76 && c.b<.01){
        float band=y>1.4?(1.72-y)*310.:(.98-y)*128.;
        return swatch(vec2(1,2),vec2(8,band),16.);
    }else if(y<1.12){
        if(c.r>.5 && c.g>.35)return swatch(vec2(3,2),vec2(8),16.);
        if(c.r>.38)return swatch(vec2(1,3),vec2(8,8),16.);
        if(c.r>.16 && c.g>.15)return swatch(vec2(2,3),vec2(8,7),16.);
        if(c.r>.14 && c.g<.13){
            return swatch(vec2(3,1),vec2((x-.15)*230.+8.,8.),16.);
        }
        if(y<.29 && r.z>-.13){
            if(c.r>.08 && c.g>.05)return swatch(vec2(2,1),vec2(4,12),16.);
            if(c.r<.05)return swatch(vec2(2,2),vec2(8.),16.);
            return swatch(vec2(2,1),vec2((x-.16)*64.+8.,(.295-y)*59.),16.);
        }
        if(x>.32){
            float along=(x-.37)*.62+(.79-y)*.78;
            return swatch(vec2(2,0),vec2(8.,along*68.),16.);
        }
        if(y<.62)return swatch(vec2(3,0),vec2((x-.1)*80.+8.,(.62-y)*49.),16.);
        return swatch(vec2(3,3),vec2(8.),16.);
    }else{return original;}
    return texture(fox_ink,uv/64.).rgb;
}

uniform sampler2D fox_eyes : filter_nearest_mipmap,repeat_disable;
vec3 postal_eye(vec3 base, vec2 p, vec4 ctrl, vec3 line,vec3 cream,float aa){
    // The mask moves continuously in expression UV. The pupil has its own origin.
    float x=(abs(p.x)-20.)*(24./106.);
    float y=(p.y-298.)*(1./4.65);
    float shut=clamp(ctrl.y,0.,1.);
    float lid=18.-max(0.,x-8.)*.34;
    float opening=mix(max(.42,ctrl.x),.08,shut);
    float sy=lid+(y-lid)/opening;
    float mip=clamp(log2(max(.01,aa*.42)),0.,2.);
    vec2 uv=vec2(1.+x,clamp(sy+1.,.5,20.5))/32.;
    vec2 mask=textureLod(fox_eyes,uv,mip).rg;
    float dx=sign(p.x)*ctrl.z;
    vec2 pupil_uv=vec2(x-(cat?5.7:4.1)-6.5*dx-3.*abs(dx)+12.,y-1.6+ctrl.w*4.);
    float pupil=textureLod(fox_eyes,pupil_uv/32.,mip).b;
    vec3 honey=cream*vec3(1.,.67,.43);
    vec3 iris=mix(honey,cream,smoothstep(.42,1.,mask.g));
    float lash=textureLod(fox_eyes,vec2(1.+x,clamp(y+12.5,22.5,31.5))/32.,mip).r;
    vec3 painted=mix(base,mix(line,iris,smoothstep(.12,.41,mask.g)*(1.-pupil)),mask.r);
    return mix(painted,mix(base,line,lash),smoothstep(.72,.93,shut));
}

vec3 postal_mouth(vec3 base,vec2 p,vec2 ctrl){
    vec2 cell=vec2(abs(p.x),p.y-401.)/4.5;
    float pose=ctrl.x>.22?(ctrl.y>.56?2.:1.):(ctrl.y<-.4?3.:0.);
    cell.y/=1.+.27*ctrl.x;
    vec2 at=(cell+vec2(50.,2.+pose*14.))/64.;
    vec3 glyph=textureLod(muzzle,at,0.).rgb;
    return (cell.x<8. && cell.y>=0. && cell.y<9. && glyph.g<.59)?glyph:base;
}
