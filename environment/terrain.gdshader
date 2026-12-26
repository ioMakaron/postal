shader_type spatial;
render_mode cull_disabled;

uniform vec4 base_color : source_color = vec4(0.35, 0.37, 0.22, 1.0);
uniform int surface_kind = 0;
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
	float large = noise2(p * 0.3);
	float detail = noise2(p * 4.2);
	float grit = noise2(p * 29.0);
	vec3 color = base_color.rgb * (0.72 + large * 0.38 + detail * 0.23 + grit * 0.14);
	float roughness = 0.93;
	if (surface_kind == 1) {
		float cracks = abs(noise2(p * 1.8 + noise2(p * 0.7) * 2.0) - 0.5);
		float crack = (1.0 - smoothstep(0.005, 0.014, cracks)) * smoothstep(0.40, 0.66, noise2(p * 2.8));
		float worn = smoothstep(0.55, 0.79, noise2(p * 0.5));
		color = mix(color, vec3(0.21, 0.19, 0.15), worn * 0.42);
		color *= 1.0 - 0.23 * crack;
		roughness = 0.78;
	} else if (surface_kind == 2) {
		float track = smoothstep(0.35, 0.1, abs(abs(p.x - 10.0) - 1.15 + noise2(p * vec2(0.2, 0.9)) * 0.22));
		color *= 1.0 - track * 0.32;
		roughness = mix(0.91, 0.44, track * large);
	} else if (surface_kind == 3) {
		color *= mix(0.85, 1.13, step(0.45, noise2(world_pos.xz * vec2(8.0, 0.12))));
	} else {
		color = mix(color, vec3(0.25, 0.19, 0.095), smoothstep(0.61, 0.86, large) * 0.33);
	}
	ALBEDO = color;
	ROUGHNESS = roughness;
	SPECULAR = 0.26;
}
