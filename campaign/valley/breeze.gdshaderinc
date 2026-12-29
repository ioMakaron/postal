global uniform vec4 valley_wind; // integrated low cloud drift (m), surface velocity (m/s) in XZ

float breeze_front(vec2 xz){
	vec2 q=xz-valley_wind.xy;
	float wave=sin(dot(q,vec2(.31,.075))+.55*sin(q.y*.34));
	return smoothstep(.43,.98,wave);
}

vec3 breeze_local(mat4 model){
	vec2 heading=valley_wind.zw/max(length(valley_wind.zw),.01);
	return vec3(dot(model[0].xz,heading),0.,dot(model[2].xz,heading));
}

float breeze_sway(vec2 xz){
	vec2 q=xz-valley_wind.xy;
	return .27+sin(dot(q,vec2(.165,.18)))+.34*sin(dot(q,vec2(.39,.32)));
}
