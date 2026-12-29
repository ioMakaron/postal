uniform sampler2D boards : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D tin : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D blue : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D red : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D roof : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D ivory : source_color, repeat_enable, filter_nearest_mipmap;
uniform bool metal;
varying vec2 surface_uv;
varying flat float sheet;
// Local projection follows the original mesh, including the moving windmill.
void project_surface(vec3 point,vec3 n,vec3 c,out vec2 projected,out float type_id){
	vec3 axis=abs(n);
	bool top=axis.y>max(axis.x,axis.z);
	bool logs=c.r>.11 && c.r<.165 && c.g<.073 && c.b<.035;
	bool pitched=point.y>2. && axis.y>.61 && axis.y<.993 && c.r<.51 && !logs;
	type_id=(metal || pitched)?1.:0.;
	vec2 uv=top?point.xz:(axis.x>axis.z?point.zy:point.xy);
	if(pitched)uv=axis.x>axis.z?vec2(point.z,point.x/axis.y):vec2(point.x,point.z/axis.y);
	else if(!top)uv.y=-uv.y;
	projected=uv*.5;
}
vec3 finish_surface(vec3 c){
	if(sheet>.5){
		if(c.r>c.b*1.6 && !metal)return mix(c,texture(roof,surface_uv).rgb,.74);
		return mix(c,texture(tin,surface_uv).rgb,.48);
	}
	if(c.b>c.r*1.48 && c.b>.115)return mix(c,texture(blue,surface_uv).rgb,.78);
	if(c.r>.27 && c.r>c.g*3.35 && c.b<.09)return mix(c,texture(red,surface_uv).rgb,.78);
	if(c.r>.45 && c.g>.3)return mix(c,texture(ivory,surface_uv).rgb,.59);
	if(c.g>c.r && c.r>.078 && c.b<c.r)
		return c*clamp(texture(blue,surface_uv).ggg*6.4,vec3(.54),vec3(1.65));
	vec3 timber=texture(boards,surface_uv).rgb;
	return c*clamp(timber.rrr*2.35,vec3(.5),vec3(1.58));
}
