shader_type spatial;
render_mode specular_disabled;

// Each face triangle references a 512 x 448-pixel expression tile.
// UV2 carries the local position, UV carries its offset in the palette atlas.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D stitches : filter_nearest_mipmap,repeat_enable;
uniform int character = 0;
uniform vec4 left_eye = vec4(1.0,0.0,0.0,0.0);
uniform vec4 right_eye = vec4(1.0,0.0,0.0,0.0);
uniform vec2 lips = vec2(0.0);

uniform sampler2D coat_pixels : filter_nearest_mipmap, repeat_enable;
uniform sampler2D rest_map : filter_nearest, repeat_disable;
varying vec3 rest_position;
void vertex(){
    rest_position=texelFetch(rest_map,ivec2(VERTEX_ID%256,VERTEX_ID/256),0).xyz;
}
void fragment() {
    vec2 texel = 1.0 / vec2(textureSize(atlas,0));
    vec2 p = UV2 * vec2(256.0,224.0) + vec2(-128.0,208.0);
    float aa=clamp(fwidth(p.y)*0.6,0.55,3.0);

    float x = abs(p.x);
    float y = p.y;
    vec3 color = texture(atlas, UV).rgb;
    if (UV2.x>0.001 && UV2.y>0.001) {
        vec2 origin = UV-UV2*vec2(512.0,448.0)*texel;
        vec3 base = textureLod(atlas,origin+vec2(8.0)*texel,0.0).rgb;
        vec4 ctrl = p.x<0.0 ? left_eye:right_eye;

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
            color=textureLod(atlas,sample_at,clamp(log2(aa),0.,2.)).rgb;
            if (sy<212.0 || sy>(character==0?332.0:(character==1?300.0:341.0))) color=base;
            float edge=min(min(x-start,start+span-x),1.5+2.5*arc-abs(y-close));
            color=mix(color,mix(base,ink,smoothstep(-aa,aa,edge)),smoothstep(0.7,0.94,lid));
        }
        if (character==2 && x<32.0 && y>344.0) {
            float opening=clamp(lips.x,0.,1.);
            float lip=349.+5.*sin(min(x/25.,1.)*PI)-4.*lips.y*x/25.;
            float edge=min(25.-x,1.65-abs(y-lip));
            edge=max(edge,min(1.6-x,350.-y));
            color=mix(base,ink,smoothstep(-aa,aa,edge));
            if(opening>.01){
                float sy=(y-lip)/max(.08,opening)+349.+7.*sin(min(x/27.,1.)*PI);
                vec2 at=origin+vec2(p.x+128.,clamp(sy,344.,405.)-208.)*2.*texel;
                vec3 speech=textureLod(atlas,at,clamp(log2(aa),0.,2.)).rgb;
                float mask=smoothstep(-1.,1.,sy-346.)*(1.-smoothstep(392.,396.,sy));
                color=mix(color,speech,mask*smoothstep(.01,.18,opening));
            }
        } else if (character!=2 && y>(character==0?350.0:313.0) && x<(character==0?88.0:41.0)) {
            float line=character==0?404.0-.0048*x*x:345.0-.004*x*x;
            float sy=line+(y-line+3.0*lips.y*x/42.0)/(1.0+max(lips.x,0.0)*3.5);
            color=textureLod(atlas,origin+vec2(p.x+128.0,sy-208.0)*2.0*texel,clamp(log2(aa),0.,2.)).rgb;
        }
    }
    vec3 n=abs(cross(dFdx(rest_position),dFdy(rest_position)));
    vec2 uv=n.x>max(n.y,n.z)?rest_position.zy:(n.y>n.z?rest_position.xz:rest_position.xy);
    vec3 pattern=texture(coat_pixels,uv*2.4).rgb;
    float head=character==2?.93:(character==1?1.09:1.04);
    float grain=rest_position.y>head ? pattern.r : (rest_position.y<.19 ? pattern.b : pattern.g);
    float relief=OUTPUT_IS_SRGB ? .73 : 1.54;
    if(UV2.x>0.001 && UV2.y>0.001 && (y<341. || x<34.))relief*=.36;
    ALBEDO=color*(1.+(grain-.502)*relief);
    // Small woven diamonds follow the dipped front edge of the scarf.
    if(character==2 && rest_position.y>.8 && rest_position.y<1.06 && color.b>color.g && color.r>color.b*1.35){
        float dip=max(0.,1.-abs(rest_position.x/.16-.19));
        vec2 st=vec2(rest_position.x/.102, .75+(.974-rest_position.y-.04*dip-.066*rest_position.x)/.102);
        float thread=texture(stitches,vec2(st.x,clamp(st.y,.53125,.96875))).r;
        thread*=1.-smoothstep(.19,.25,abs(st.y-.75));
        ALBEDO=mix(ALBEDO,vec3(.93,.51,.19),thread*.76);
    }
    ROUGHNESS=.86;
}
