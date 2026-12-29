shader_type spatial;
#include "res://campaign/valley/breeze.gdshaderinc"
uniform float gust=1.;
uniform sampler2D canopy : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D needles : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D birch : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D bark : source_color, repeat_enable, filter_nearest_mipmap;
varying vec2 surface_uv;
varying flat int species;
void vertex(){
	// Linear vertex palette in the four Blender vegetation meshes.
	vec3 c=COLOR.rgb;
	species=c.g>c.r?0:(c.b>.15*c.r?(c.b>.5*c.r?2:3):1);
	vec3 axis=abs(NORMAL);
	vec2 uv=axis.x>axis.z?VERTEX.zy:VERTEX.xy;
	if(axis.y>max(axis.x,axis.z))uv=VERTEX.xz;
	surface_uv=uv*(species<2?.43:1.);
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float wind=breeze_sway(p.xz);
	float reach=smoothstep(.22,9.,VERTEX.y);
	vec3 dir=breeze_local(MODEL_MATRIX);
	VERTEX+=dir*wind*gust*(reach*.091+.017*smoothstep(.12,1.3,VERTEX.y));
}
void fragment(){
	vec3 c=COLOR.rgb;
	if(species==0)c*=clamp(texture(needles,surface_uv).rgb/vec3(.043,.057,.018),vec3(.42),vec3(1.84));
	else if(species==1)c*=clamp(texture(canopy,surface_uv).rrr*4.2,vec3(.48),vec3(1.65));
	else if(species==2)c=mix(c,texture(birch,surface_uv).rgb,.76);
	else c*=clamp(texture(bark,surface_uv).rrr*6.,vec3(.35),vec3(1.83));
	ALBEDO=c;
	ROUGHNESS=.93;
	SPECULAR=.16;
}
