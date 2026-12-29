shader_type spatial;
render_mode cull_disabled;
#include "res://campaign/valley/breeze.gdshaderinc"
#include "res://campaign/valley/tree_distance.gdshaderinc"
varying flat float fade;
uniform sampler2D atlas : source_color, filter_nearest_mipmap, repeat_disable;
uniform float sway=1.;
uniform float gust=1.;
varying flat float card;
varying flat float tint;

void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	fade=PROJECTION_MATRIX[3].w>.5?0.:tree_fade(tree_distance(p,CAMERA_POSITION_WORLD));
	float seed=fract(dot(p.xz,vec2(.12371,.34581)));
	tint=seed;
	card=step(.49,max(UV.y,UV.x));
	float weight=smoothstep(.15,9.,VERTEX.y);
	float wind=breeze_sway(p.xz);
	vec3 dir=breeze_local(MODEL_MATRIX);
	float flutter=card*max(0.,fract(UV.y*2.)-.22)*sin(VERTEX.y+p.x-.49*valley_wind.x);
	VERTEX+=sway*(1.-fade)*(vec3(MODEL_MATRIX[0].x,0.,MODEL_MATRIX[2].x)*(seed-.5)*.81*weight+dir*gust*(weight*wind*.13+.064*flutter));
	if(fade>=1.)VERTEX=vec3(0.);
}
void fragment(){
	vec4 texel=texture(atlas,UV);
	if(fade>0. && tree_rank(FRAGCOORD.xy)<fade)discard;
	vec3 col=texel.rgb*COLOR.rgb;
	if(card>.5){
		// Blend varying branch planes into a single outward/upward crown.
		vec3 up=VIEW_MATRIX[1].xyz;
		NORMAL=normalize((FRONT_FACING?NORMAL:-NORMAL)*.39+up);
		col*=mix(vec3(.86,1.,.79),vec3(1.,.76,.66),tint);
	}
	ALBEDO=col;
	// Reject atlas neighbours even on near edge-on cards with coarse mip levels.
	vec2 border=abs(fract(UV*2.)-.5);
	ALPHA=texel.a*(1.-card*step(.465,max(border.x,border.y)));
	ALPHA_SCISSOR_THRESHOLD=.42;
	ROUGHNESS=.94;
	SPECULAR=.12;
}
#include "res://campaign/valley/valley_light.gdshaderinc"
