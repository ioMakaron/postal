shader_type sky;

uniform sampler2D panorama : source_color, filter_linear, repeat_enable;
uniform float daylight = 1.0;
uniform float clouds = 0.0;
uniform float dusk = 0.0;
uniform float aurora = 0.0;
uniform float phase = 0.0;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
	vec3 view = EYEDIR;
	float y = max(view.y, 0.0);
	vec3 day_color = texture(panorama, SKY_COORDS).rgb * 0.23;
	vec3 gray = vec3(0.84,0.93,1.0) * dot(day_color, vec3(0.3,0.6,0.1)) * 0.42;
	day_color = mix(day_color, gray + vec3(0.052,0.06,0.07), clouds);
	day_color += vec3(0.17,0.062,0.017) * dusk * exp(-5.5*y);
	vec3 night = mix(vec3(0.034,0.052,0.085), vec3(0.003,0.007,0.024), smoothstep(0.0,0.64,y));
	vec2 cell = view.xz / (y+1.0) * 254.0;
	float stars = step(0.987, grain(floor(cell))) * (1.0-smoothstep(0.02,0.16,length(fract(cell)-0.5)));
	night += vec3(stars * smoothstep(0.04,0.3,y) * (1.0-clouds) * 0.46);
	if (aurora > 0.0 && view.z < 0.0) {
		float x = view.x;
		float base = 0.25 + 0.065*sin(x*5.4+phase) + 0.02*sin(x*14.0-0.7*phase);
		float h = y - base;
		float rays = 0.80+0.12*sin(104.0*x+phase)+0.08*sin(177.0*x-phase*0.5);
		float arc = smoothstep(-0.024,0.0,h) * exp(-11.0*max(h,0.0));
		arc += 0.32*exp(-27.0*abs(h-0.16-0.03*cos(8.0*x+phase)));
		night += vec3(0.038,0.19,0.116)*aurora*arc*rays*smoothstep(0.25,0.84,-view.z);
	}
	COLOR = mix(night,day_color,daylight);
}
