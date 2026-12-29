shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D image_3d : hint_screen_texture, filter_nearest, repeat_disable;

uniform float block = 2.;
void fragment(){
	// Integer screen pixels. Leave HUD and map at their native resolution.
	
	vec2 cell=floor(FRAGCOORD.xy/block);
	vec2 uv=(cell*block+floor(block*.5)+.5)*SCREEN_PIXEL_SIZE;
	vec3 c=textureLod(image_3d,uv,0.).rgb;
	float pattern=dot(mod(cell,2.),vec2(.25,.5));
	COLOR=vec4(floor(c*47.+.32+.46*pattern)/47.,1.);
}
