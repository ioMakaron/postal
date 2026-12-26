shader_type spatial;
render_mode cull_disabled;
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
void fragment() {
	vec2 p = world_pos.xz;
	float t = TIME;
	vec2 flow = p - vec2(t * 0.73, 0.0);
	float broad = noise2(flow * vec2(0.7, 1.4));
	float fine = noise2(flow * vec2(2.4, 6.3) + broad * 1.5);
	float wave = sin(p.y * 6.2 + p.x * 0.65 - t * 1.1 + broad * 6.1);
	float cross_wave = sin(p.y * 17.9 - p.x * 3.2 + t * 2.9 + fine * 5.2);
	NORMAL_MAP = vec3(0.5 + (fine - 0.5) * 0.12 + cross_wave * 0.024, 0.5 + wave * 0.07 + (broad - 0.5) * 0.1, 1.0);
	NORMAL_MAP_DEPTH = 0.52;
	float bank = smoothstep(4.0, 6.0, abs(p.y + 20.0));
	float gravel = 1.0 - smoothstep(2.4, 4.0, abs(p.x));
	float foam = smoothstep(0.66, 0.82, fine) * smoothstep(0.88, 1.0, bank);
	vec3 deep = vec3(0.052, 0.103, 0.113);
	vec3 shallow = vec3(0.13, 0.18, 0.15);
	ALBEDO = mix(deep, shallow, max(bank, gravel * 0.55)) + (fine - 0.5) * 0.04;
	ALBEDO = mix(ALBEDO, vec3(0.45, 0.52, 0.49), foam * 0.33);
	ROUGHNESS = 0.42;
	METALLIC = 0.03;
	SPECULAR = 0.55;
}
