shader_type spatial;
render_mode cull_disabled;
varying vec3 local_pos;
void vertex() { local_pos = VERTEX; }
void fragment() {
	vec2 uv=vec2(local_pos.x+local_pos.z*.81,local_pos.y+local_pos.z*.24);
	float weave=sin(uv.x*345.0)*sin(uv.y*345.0);
	float variation=sin(uv.x*24.4+sin(uv.y*15.3))*.029+cos(uv.y*31.7)*.026;
	ALBEDO=COLOR.rgb*(.62+weave*.027+variation);
	ROUGHNESS=.96;
	SPECULAR=.13;
}
