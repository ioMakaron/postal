shader_type spatial;
render_mode cull_disabled;

uniform float metalness = 0.3;
uniform float wear = 0.2;
varying vec3 object_pos;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}
void vertex() { object_pos = VERTEX; }
void fragment() {
	vec3 grid = floor(object_pos * vec3(56.0, 29.0, 56.0));
	float grit = hash(grid);
	float stain = hash(floor(object_pos * 5.0));
	float chipped = smoothstep(0.94 - wear * 0.15, 0.99, grit) * smoothstep(0.42, 0.9, stain);
	ALBEDO = mix(COLOR.rgb * (0.90 + stain * 0.13), vec3(0.20, 0.10, 0.065), chipped);
	ROUGHNESS = mix(0.62, 0.96, chipped);
	METALLIC = metalness * (1.0 - chipped);
}
