shader_type spatial;
render_mode cull_disabled;

void fragment() {
	vec2 uv=UV;
	vec3 burgundy=vec3(.27,.105,.068);
	vec3 gold=vec3(.69,.46,.24);
	vec3 cream=vec3(.76,.64,.41);
	vec3 dark=vec3(.12,.12,.095);
	vec3 color=burgundy;
	float boundary=min(min(uv.x,1.0-uv.x),min(uv.y,1.0-uv.y));
	if(boundary<.035)color=dark;
	else if(boundary<.064)color=gold;
	else if(boundary<.095)color=burgundy;
	else if(boundary<.14){
		float coordinate=uv.x;
		if(abs(uv.x-.5)>abs(uv.y-.5))coordinate=uv.y;
		color=mix(gold,dark,step(.47,fract(coordinate*19.0)));
	}else{
		vec2 p=(uv-.5)*vec2(1.0,1.12);
		float diamond=abs(p.x)+abs(p.y);
		if(diamond<.34)color=cream;
		if(diamond<.29)color=burgundy;
		if(diamond<.22)color=gold;
		if(diamond<.13)color=dark;
		if(diamond<.09)color=cream;
		if(abs(p.x)>.25&&abs(p.y)>.25){
			float small=abs(abs(p.x)-.29)+abs(abs(p.y)-.29);
			if(small<.07)color=gold;
		}
	}
	float weave=sin(uv.x*1250.0)*sin(uv.y*1050.0);
	ALBEDO=color*(.72+weave*.025);
	ROUGHNESS=.99;
	SPECULAR=.11;
}
