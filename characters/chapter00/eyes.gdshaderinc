// Mask channels and padding are authored in source/chapter00/villagers/pixel_eyes.py.
uniform sampler2D village_eyes : filter_nearest_mipmap,repeat_disable;

vec3 pixel_eye(vec3 base, vec2 p, vec4 ctrl, int id, float aa){
    vec2 origin=id==0 ? vec2(28.,275.) : (id==1 ? vec2(26.,237.) : vec2(17.,270.));
    vec2 cell=(vec2(abs(p.x),p.y)-origin)/4.4;
    if(cell.x< -2. || cell.x>20. || cell.y< -4. || cell.y>19.)return base;
    float t=clamp(cell.x/(id==0?16.:(id==1?17.:18.)),0.,1.);
    float fold=id==0 ? 2.+2.*t+sin(PI*t) : (id==1 ? 6.-4.*t+2.*sin(PI*t) : 13.-4.*t-3.5*sin(PI*t));
    float blink=clamp(ctrl.y,0.,1.);
    float opening=max(.065,ctrl.x*(1.-blink));
    float row=fold+(cell.y-fold)/opening;
    float mip=clamp(log2(max(.01,aa*.42)),0.,2.);
    vec2 dim=vec2(128.,32.);
    vec2 tile=vec2(32.*float(id),0.);
    vec2 interior=vec2(6.+cell.x,clamp(8.+row,2.,30.));
    vec2 mask=textureLod(village_eyes,(tile+interior)/dim,mip).rg;

    vec2 center=id==0?vec2(4.8,3.2):(id==1?vec2(5.,6.):vec2(3.9,8.7));
    vec2 gaze=vec2(sign(p.x)*ctrl.z*3.1,-ctrl.w*2.);
    vec2 pupil_uv=clamp(cell-center-gaze+vec2(16.),vec2(2.),vec2(30.));
    float pupil=textureLod(village_eyes,(tile+pupil_uv)/dim,mip).b;
    vec3 ink=vec3(.173,.114,.125);
    vec3 cream=id==2?vec3(1.,.876,.678):vec3(1.,.86,.612);
    vec3 honey=cream*vec3(1.,.84,.68);
    if(!OUTPUT_IS_SRGB){
        ink=pow(ink,vec3(2.2));
        cream=pow(cream,vec3(2.2));
        honey=pow(honey,vec3(2.2));
    }
    vec3 tone=mix(honey,cream,smoothstep(.62,.95,mask.g));
    vec3 iris=mix(ink,tone,smoothstep(.17,.55,mask.g)*(1.-pupil));
    vec3 open_eye=mix(base,iris,mask.r);
    vec3 lashes=textureLod(village_eyes,(vec2(102.,8.)+cell)/dim,mip).rgb;
    float lash=id==0?lashes.r:(id==1?lashes.g:lashes.b);
    return mix(open_eye,mix(base,ink,lash),smoothstep(.68,.92,blink));
}
