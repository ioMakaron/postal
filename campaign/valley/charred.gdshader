shader_type spatial;
#include "res://campaign/valley/tree_distance.gdshaderinc"
uniform sampler2D bark : source_color, filter_nearest_mipmap, repeat_enable;
varying flat float fade;
void vertex(){
	fade=PROJECTION_MATRIX[3].w>.5?0.:tree_fade(tree_distance(MODEL_MATRIX[3].xyz,CAMERA_POSITION_WORLD));
	if(fade>=1.)VERTEX=vec3(0.);
}
void fragment(){
	ALBEDO=texture(bark,UV).rgb*COLOR.rgb;
	if(fade>0. && tree_rank(FRAGCOORD.xy)<fade)discard;
	ROUGHNESS=.92;
}
#include "res://campaign/valley/valley_light.gdshaderinc"
