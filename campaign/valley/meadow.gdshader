shader_type spatial;
render_mode cull_disabled;
#include "res://campaign/valley/breeze.gdshaderinc"
uniform sampler2D tufts : source_color, filter_nearest_mipmap, repeat_disable;
varying float tint;
varying float meadow_blend;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float pulse=breeze_front(p.xz);
	float bend=breeze_sway(p.xz)+.48*sin(dot(p.xz-valley_wind.xy*.25,vec2(1.9,-1.24)))+pulse;
	float h=clamp(VERTEX.y*2.,0.,1.);
	float range_m=distance(p,CAMERA_POSITION_WORLD);
	float fade=1.-smoothstep(39.,96.,range_m);
	meadow_blend=smoothstep(18.,82.,range_m);
	VERTEX.y=(VERTEX.y+.1)*fade-.1;
	VERTEX+=breeze_local(MODEL_MATRIX)*(.035+.0036*length(valley_wind.zw))*h*h*bend;
	tint=mix(.69,1.08+.23*pulse,h);
}
void fragment(){
	NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
	vec4 sprig=texture(tufts,UV);
	if(sprig.a<.42) discard;
	// Linear palette mean of the ground meadow_patch, flowers and straw tiles.
	ALBEDO=mix(sprig.rgb*tint,vec3(.145,.113,.020),meadow_blend);
	ROUGHNESS=1.;
}
