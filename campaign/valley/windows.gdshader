shader_type spatial;
uniform float glow;
varying float lamp;
varying flat float window_pane;
uniform bool house=false;
#include "res://campaign/valley/pixels.gdshaderinc"
void vertex(){
	vec2 uv_local;
	float kind;
	project_surface(VERTEX,NORMAL,COLOR.rgb,uv_local,kind);
	surface_uv=uv_local;
	sheet=kind;
	// Only the cool blue glazing in the vertex palette, not painted siding.
	vec3 c=COLOR.rgb;
	float glass=step(c.r*1.46,c.b)*step(c.g*1.19,c.b)*step(c.b,.112)*step(.026,c.b);
	float seed=dot(MODEL_MATRIX[3].xz,vec2(.169,.317));
	float room=floor(VERTEX.x*.47)+floor(VERTEX.y/3.);
	window_pane=house?max(glass,float(abs(VERTEX.x)>4.4 || VERTEX.z< -4.7)):0.;
	lamp=glass*step(.23,fract(sin(seed+room*42.18)*325.21));
}
void fragment(){
	ALBEDO=mix(finish_surface(COLOR.rgb),COLOR.rgb,window_pane);
	EMISSION=vec3(2.6,.96,.22)*lamp*glow;
	ROUGHNESS=.88-.46*lamp;
}
#include "res://campaign/valley/valley_light.gdshaderinc"
