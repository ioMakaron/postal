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
	vec2 p = vec2(world_pos.x + world_pos.z, world_pos.y + world_pos.z * 0.17);
	float grain = noise2(p * vec2(21.0, 0.75) + noise2(p * 2.4) * 1.6);
	float wear = noise2(p * 1.4);
	float flake = smoothstep(0.74, 0.90, noise2(p * 12.0)) * smoothstep(0.44, 0.70, wear);
	ALBEDO = COLOR.rgb * (0.78 + grain * 0.29 + wear * 0.17);
	ALBEDO = mix(ALBEDO, vec3(0.27,0.22,0.16),flake * 0.24);
	ROUGHNESS = 0.85;
	SPECULAR = 0.24;
}
