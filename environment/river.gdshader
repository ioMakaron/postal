shader_type spatial;
render_mode cull_disabled;

uniform sampler2D sky_map : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D depth_map : filter_linear, repeat_disable;
uniform bool depth_ready = false;
uniform vec4 ripple_sources[12]; // world x/z, age, strength
uniform float flow_speed = 2.4;
varying vec3 world_pos;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
vec3 panorama(vec3 dir) {
	float theta = atan(dir.x, dir.z);
	vec2 uv = vec2(theta / (2.0 * PI) + 0.5 + 38.0 / 360.0, acos(clamp(dir.y,-1.0,1.0)) / PI);
	vec2 pixels = vec2(256.0,128.0);
	return textureLod(sky_map, (floor(uv*pixels)+0.5)/pixels, 2.0).rgb;
}
void fragment() {
	// The ford is seen at foot level. Keep 16 texels/m for narrow wake rings.
	vec2 p = (floor(world_pos.xz*16.0)+0.5)/16.0;
	vec2 flow = p - vec2(TIME * flow_speed * 0.32, 0.0);
	float broad = noise2(flow * vec2(0.35, 1.13));
	float fine = noise2(flow * vec2(2.1, 6.7) + broad * 1.8);
	float wave = sin(p.y * 6.4 + p.x * 0.83 - TIME * 1.4 + broad * 6.0);
	float cross_wave = sin(p.y * 19.2 - p.x * 3.8 + TIME * 3.2 + fine * 5.1);
	vec2 disturbance = vec2(0.0);
	float moving_foam = 0.0;
	for (int i=0; i<12; i++) {
		vec4 ripple = ripple_sources[i];
		if (ripple.w > 0.0) {
			vec2 delta = p - ripple.xy - vec2(ripple.z * flow_speed * 0.20,0.0);
			float distance_to_ripple = length(delta * vec2(0.82,1.12));
			float radius = 0.07 + ripple.z * (0.63 + ripple.w * 0.24);
			float band = distance_to_ripple - radius;
			float fade = 1.0 - smoothstep(0.46, 1.85, ripple.z);
			float crest = (1.0 - smoothstep(0.035,0.17,abs(band))) * fade * ripple.w;
			disturbance += normalize(delta + vec2(0.0001)) * sin(band * 27.0) * crest * 0.18;
			float line = (1.0 - smoothstep(0.032,0.094,abs(band))) * fade;
			moving_foam = max(moving_foam,line * ripple.w * mix(0.32,1.0,step(0.36,fine)));
		}
	}
	vec3 n = normalize(vec3((fine - 0.5) * 0.09 + cross_wave * 0.027 + disturbance.x, 1.0, wave * 0.045 + (broad - 0.5) * 0.09 + disturbance.y));
	n = normalize(round(n*64.0)/64.0);
	vec3 view_ray = normalize(CAMERA_POSITION_WORLD - vec3(p.x,world_pos.y,p.y));
	float fresnel = 0.028 + 0.72 * pow(1.0 - max(dot(view_ray, n), 0.0), 5.0);
	vec3 reflected_sky = min(panorama(reflect(-view_ray,n)),vec3(0.9));
	float shoreline = abs(p.y + 20.0) + (noise2(vec2(p.x*0.49,p.y)) - 0.5) * 0.35;
	float bank = smoothstep(3.8, 6.0, shoreline);
	float ford = 1.0 - smoothstep(2.5, 4.1, abs(p.x));
	float depth = mix(2.94,0.52,max(bank,ford*0.72));
	if (depth_ready) depth = texture(depth_map, (p+vec2(125.0,26.0))/vec2(250.0,12.0)).r * 4.0;
	float shallow = 1.0-smoothstep(0.20,2.50,depth);
	float foam_strip = (1.0-smoothstep(0.28,0.68,depth))*smoothstep(0.02,0.10,depth);
	float shore_foam = smoothstep(0.62,0.85,fine)*foam_strip*smoothstep(0.28,0.70,broad);
	float foam = clamp(shore_foam*0.50 + moving_foam,0.0,0.80);
	foam = round(foam*8.0)/8.0;
	shallow = round(shallow*6.0)/6.0;
	vec3 depth_color = mix(vec3(0.020,0.045,0.050),vec3(0.085,0.107,0.080),shallow);
	ALBEDO = mix(depth_color + (round(fine*5.0)*0.2 - 0.5) * 0.023,vec3(0.48,0.52,0.47),foam*.72);
	NORMAL = normalize((VIEW_MATRIX * vec4(n,0.0)).xyz);
	ROUGHNESS = mix(0.24, 0.42,foam);
	METALLIC = 0.0;
	SPECULAR = 0.53;
	float glint = step(0.9,0.65*wave+0.35*cross_wave)*step(0.32,fine);
	EMISSION = reflected_sky * (round(fresnel*32.0)/32.0 * 0.075 + glint*0.16)
		+ vec3(0.17,0.21,0.19) * (round(moving_foam*8.0)/8.0);
}
