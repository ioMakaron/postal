shader_type spatial;
render_mode specular_disabled;

// Each face triangle references a 512 x 448-pixel expression tile.
// UV2 carries the local position, UV carries its offset in the palette atlas.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform int character = 0;
uniform vec4 left_eye = vec4(1.0,0.0,0.0,0.0);
uniform vec4 right_eye = vec4(1.0,0.0,0.0,0.0);
uniform vec2 lips = vec2(0.0);

void fragment() {
    vec2 texel = 1.0 / vec2(textureSize(atlas,0));
    vec2 p = UV2 * vec2(256.0,224.0) + vec2(-128.0,208.0);
    float x = abs(p.x);
    float y = p.y;
    vec3 color = texture(atlas, UV).rgb;
    if (UV2.x>0.001 && UV2.y>0.001) {
        vec2 origin = UV-UV2*vec2(512.0,448.0)*texel;
        vec3 base = textureLod(atlas,origin+vec2(8.0)*texel,0.0).rgb;
        vec4 ctrl = p.x<0.0 ? left_eye:right_eye;
        float aa=clamp(fwidth(p.y)*0.6,0.5,3.0);
        vec3 ink=textureLod(atlas,origin+(character==0?vec2(354.0,158.0):(character==1?vec2(352.0,108.0):vec2(322.0,200.0)))*texel,0.0).rgb;
        float start=character==0?28.0:(character==1?26.0:17.0);
        float span=character==0?70.0:(character==1?75.0:79.0);
        float t=clamp((x-start)/span,0.0,1.0);
        float arc=sin(PI*t);
        float close=character==0?284.0+10.0*t+6.0*arc:(character==1?264.0-18.0*t+9.0*arc:329.0-18.0*t-11.0*arc);
        if (x>start-6.0 && x<start+span+6.0 && y<(character==0?334.0:(character==1?304.0:342.0))) {
            float lid=clamp(ctrl.y,0.0,1.0);
            float open=max(0.055,ctrl.x*(1.0-lid));
            float sy=(y-close)/open+close;
            vec2 pos=vec2(p.x,sy);
            // Pin the corners and rim so the pupil can travel without dragging the eyelid.
            float center=character==0?49.0:(character==1?48.0:33.0);
            float shift=ctrl.z*14.0;
            float u=x-center-sign(p.x)*shift;
            float radius=u<0.0 ? center+sign(p.x)*shift-start : start+span-center-sign(p.x)*shift;
            float weight=1.0-smoothstep(0.0,max(4.0,radius-3.0),abs(u));
            pos.x-=shift*weight;
            float mid=character==0?296.0:(character==1?266.0:306.0);
            pos.y+=ctrl.w*9.0*(1.0-smoothstep(0.0,character==2?28.0:16.0,abs(sy-mid)));
            vec2 sample_at=origin+(pos+vec2(128.0,-208.0))*2.0*texel;
            color=textureLod(atlas,sample_at,clamp(log2(aa),0.0,2.0)).rgb;
            if (sy<212.0 || sy>(character==0?332.0:(character==1?300.0:341.0))) color=base;
            float edge=min(min(x-start,start+span-x),1.5+2.5*arc-abs(y-close));
            color=mix(color,mix(base,ink,smoothstep(-aa,aa,edge)),smoothstep(0.7,0.94,lid));
        }
        if (character==2 && x<32.0 && y>344.0) {
            float lip=349.0+7.0*sin(min(x/27.0,1.0)*PI);
            float sy=(y-lip+4.0*lips.y*x/27.0)/max(0.09,1.0+lips.x*.28)+lip;
            color=textureLod(atlas,origin+vec2(p.x+128.0,sy-208.0)*2.0*texel,clamp(log2(aa),0.0,2.0)).rgb;
            if (sy>406.0) color=base;
        } else if (character!=2 && y>(character==0?350.0:313.0) && x<(character==0?88.0:41.0)) {
            float line=character==0?404.0-.0048*x*x:345.0-.004*x*x;
            float sy=line+(y-line+3.0*lips.y*x/42.0)/(1.0+max(lips.x,0.0)*3.5);
            color=textureLod(atlas,origin+vec2(p.x+128.0,sy-208.0)*2.0*texel,clamp(log2(aa),0.0,2.0)).rgb;
        }
    }
    ALBEDO=color;
    ROUGHNESS=.86;
}
