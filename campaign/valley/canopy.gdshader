shader_type spatial;
render_mode cull_disabled;
#include "res://campaign/valley/tree_distance.gdshaderinc"
uniform sampler2D silhouettes : source_color, filter_nearest_mipmap, repeat_disable;
varying vec2 sample_uv;
varying flat vec2 tile_a;
varying flat vec2 tile_b;
varying flat float phase;
varying flat float fade;
varying flat float edge;
varying flat float hue;

vec2 cell(float id,float frame){
	float slot=id*8.+mod(frame,8.);
	return vec2(mod(slot,16.),floor(slot/16.));
}
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	vec3 ray=CAMERA_POSITION_WORLD-p;
	float d=tree_distance(p,CAMERA_POSITION_WORLD);
	float seed=fract(dot(p.xz,vec2(.12371,.34581)));
	hue=seed;
	fade=tree_fade(d);
	edge=1.-smoothstep(1410.+seed*265.,1810.,d);
	if(d<128. || d>1810.){
		VERTEX=vec3(0.);
		sample_uv=vec2(0.);
		tile_a=vec2(0.);
		tile_b=vec2(0.);
		phase=0.;
	}else{
		vec2 view=normalize(ray.xz+vec2(.0001));
		float f=(atan(view.x,view.y)-INSTANCE_CUSTOM.y)*1.273239545;
		tile_a=cell(INSTANCE_CUSTOM.x,floor(f));
		tile_b=cell(INSTANCE_CUSTOM.x,floor(f)+1.);
		phase=smoothstep(.18,.82,fract(f));
		// Axis-locked sprites with a slight lean for overhead views.
		vec2 right=vec2(view.y,-view.x);
		// Crop empty margins for long narrow trunks; leave room for windswept branches.
		float narrow=(INSTANCE_CUSTOM.x<6. || INSTANCE_CUSTOM.x==9.)?.54:.73;
		sample_uv=vec2(.5+VERTEX.x*narrow,UV.y);
		float h=VERTEX.y*13.+6.;
		vec2 offset=right*(VERTEX.x*13.*narrow)-view*max(ray.y/max(d,.01),0.)*h*.38;
		VERTEX=vec3(offset.x,h,offset.y);
	}
	NORMAL=vec3(0.,1.,0.);
}
void fragment(){
	float rank=tree_rank(FRAGCOORD.xy);
	if(rank>=fade || rank>edge)discard;
	vec2 frame=mix(tile_a,tile_b,step(fract(rank+.383),phase));
	vec2 uv=(frame+clamp(sample_uv,vec2(.012),vec2(.988)))/16.;
	vec4 paint=textureGrad(silhouettes,uv,dFdx(sample_uv)/16.,dFdy(sample_uv)/16.);
	float ao=mix(.46,.79,smoothstep(.04,.77,1.-sample_uv.y));
	ALBEDO=pow(paint.rgb,vec3(1.22))*ao*mix(vec3(.94,1.,.94),vec3(1.02,.92,.89),hue);
	ALPHA=paint.a;
	ALPHA_SCISSOR_THRESHOLD=.38;
	ROUGHNESS=1.;
	SPECULAR=0.;
}
#include "res://campaign/valley/valley_light.gdshaderinc"
