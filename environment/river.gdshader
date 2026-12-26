shader_type spatial;
render_mode cull_disabled;

uniform sampler2D sky_map : source_color, filter_linear_mipmap, repeat_enable;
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
	return textureLod(sky_map, uv, 1.5).rgb;
}
void fragment() {
	vec2 p = world_pos.xz;
	vec2 flow = p - vec2(TIME * 0.76, 0.0);
	float broad = noise2(flow * vec2(0.35, 1.13));
	float fine = noise2(flow * vec2(2.1, 6.7) + broad * 1.8);
	float wave = sin(p.y * 6.4 + p.x * 0.83 - TIME * 1.4 + broad * 6.0);
	float cross_wave = sin(p.y * 19.2 - p.x * 3.8 + TIME * 3.2 + fine * 5.1);
	vec3 n = normalize(vec3((fine - 0.5) * 0.09 + cross_wave * 0.027, 1.0, wave * 0.045 + (broad - 0.5) * 0.09));
	vec3 view_ray = normalize(CAMERA_POSITION_WORLD - world_pos);
	float fresnel = 0.028 + 0.72 * pow(1.0 - max(dot(view_ray, n), 0.0), 5.0);
	vec3 reflected_sky = min(panorama(reflect(-view_ray,n)),vec3(0.9));
	float shoreline = abs(p.y + 20.0) + (noise2(vec2(p.x*0.49,p.y)) - 0.5) * 0.35;
	float bank = smoothstep(3.8, 6.0, shoreline);
	float ford = 1.0 - smoothstep(2.5, 4.1, abs(p.x));
	float shallow = max(bank,ford*0.59);
	float foam = smoothstep(0.70, 0.89, fine) * smoothstep(0.82, 0.99, bank) * smoothstep(0.27,0.70,broad);
	vec3 depth_color = mix(vec3(0.020,0.045,0.050),vec3(0.085,0.107,0.080),shallow);
	ALBEDO = mix(depth_color + (fine - 0.5) * 0.023,vec3(0.48,0.52,0.47),foam*.23);
	NORMAL = normalize((VIEW_MATRIX * vec4(n,0.0)).xyz);
	ROUGHNESS = mix(0.24, 0.40,foam);
	METALLIC = 0.0;
	SPECULAR = 0.53;
	EMISSION = reflected_sky * fresnel * 0.075;
}
