shader_type spatial;
uniform bool pump;
#include "res://campaign/valley/pixels.gdshaderinc"
void vertex(){
	vec2 uv_local;
	float kind;
	project_surface(VERTEX,NORMAL,COLOR.rgb,uv_local,kind);
	surface_uv=uv_local;
	sheet=kind;
	vec2 hub=vec2(0.,pump?10.85:10.54);
	if(VERTEX.z>(pump?1.:4.1)&&VERTEX.y>(pump?7.5:3.)){
		float angle=TIME*(pump?1.034:-.256);
		mat2 turn=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
		VERTEX.xy=hub+turn*(VERTEX.xy-hub);
		NORMAL.xy=turn*NORMAL.xy;
	}
}
void fragment(){ ALBEDO=finish_surface(COLOR.rgb); ROUGHNESS=.84; }
