shader_type spatial;
render_mode specular_disabled;
uniform bool cat=false;
#include "res://characters/fox_ink.gdshaderinc"
uniform vec4 eye_l=vec4(1.,0.,0.,0.);
uniform vec4 eye_r=vec4(1.,0.,0.,0.);
uniform vec2 mouth=vec2(0.);
uniform vec3 ink : source_color=vec3(.161,.110,.125);
uniform vec3 light_fur : source_color=vec3(.99,.83,.58);
uniform vec3 amber : source_color=vec3(1.,.72,.23);

void fragment(){
    vec3 palette=OUTPUT_IS_SRGB?pow(COLOR.rgb,vec3(1./2.2)):COLOR.rgb;
    vec3 paint=block_colour(palette,COLOR.rgb,rest_position);
    vec2 p=UV*vec2(288.,180.)+vec2(-144.,280.);
    float x=abs(p.x);
    float aa=clamp(fwidth(p.y)*.52,.55,3.5);
    if(p.y>282. && p.y<458.){
        if(x>12. && x<134. && p.y<398.){
            paint=postal_eye(paint,p,p.x<0.?eye_l:eye_r,ink,cat?amber:light_fur,aa);
        }else if(x<38. && p.y>=400.){
            paint=postal_mouth(paint,p,mouth);
        }
    }
    int kind=int(floor(UV2.x/16.));
    ALBEDO=paint;
    ROUGHNESS=kind==3?.49:(kind==2?.72:.89);
    NORMAL=normalize(mix(NORMAL,vec3(0.,0.,1.),.61));
}
