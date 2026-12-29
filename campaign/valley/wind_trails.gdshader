shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
varying float ink;
varying float edge;

// The trail reveals a stationary curve over time. One gust in three makes
// a small rolling eddy. The extra stroke always stays on the straight part.
vec3 sweep(float x,float seed) {
	float y=.32*sin(x*.53+seed*6.)+.16*sin(x*.85);
	float z=.57*sin(x*.41+seed*9.);
	if(seed>.68){
		float a=6.283185*clamp(x/3.4+.5,0.,1.);
		x+=1.53*sin(a);
		y+=.88*(1.-cos(a));
	}
	return vec3(x,y,z);
}

void vertex(){
	float age=INSTANCE_CUSTOM.r;
	float seed=INSTANCE_CUSTOM.g;
	float accent=VERTEX.z;
	float u=VERTEX.x;
	edge=VERTEX.y*2.;
	float t=mix(u,.24+.34*u,accent);
	float x=(1.36*age-.86+.36*t)*22.;
	vec3 path=sweep(x,seed);
	vec3 tangent=normalize(sweep(x+.045,seed)-path);
	vec3 view=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(path,1.)).xyz;
	float d=max(length(view),.001);
	vec3 across=cross(tangent,transpose(mat3(MODEL_MATRIX))*(view/d));
	float visibility=smoothstep(.03,.34,length(across));
	across/=max(.001,length(across));
	float taper=sin(u*3.14159265)*(.67+.55*u);
	float width=clamp(.00235*d,.029,.094)*taper*(1.-.32*accent);
	VERTEX=path+across*(edge*width+.19*accent);
	float life=smoothstep(.0,.21,age)*(1.-smoothstep(.76,1.,age));
	float range_fade=smoothstep(4.,10.,d)*(1.-smoothstep(38.,64.,d));
	float second=seed>.68?0.:.53;
	ink=.76*life*range_fade*visibility*INSTANCE_CUSTOM.b*mix(1.,second,accent);
}

void fragment(){
	ALBEDO=vec3(1.,.98,.86);
	// Sample the stroke at the retro pixel centre. The extra strip width keeps
	// a whole pixel available on either side without a full-screen effect.
	float grid=max(1.,floor(VIEWPORT_SIZE.y/400.+.5));
	vec2 delta=(.5-fract(FRAGCOORD.xy/grid))*grid;
	float e=abs(edge+dot(vec2(dFdx(edge),dFdy(edge)),delta));
	float coverage=1.-.45*step(.69,e)-.55*step(1.09,e);
	ALPHA=ink*coverage;
}
