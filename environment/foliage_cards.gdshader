shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float wind_strength = 0.023;
varying vec3 local_pos;
void vertex() {
	local_pos = VERTEX;
	vec3 root = MODEL_MATRIX[3].xyz;
	float phase = root.x * 0.21 + root.z * 0.18;
	float weight = max(VERTEX.y - 0.65, 0.0);
	VERTEX.x += sin(TIME * 1.45 + phase + VERTEX.y * 0.51) * weight * wind_strength;
	VERTEX.z += cos(TIME * 1.13 + phase) * weight * wind_strength * 0.77;
}
void fragment() {
	vec4 leaf = texture(atlas, UV);
	ALBEDO = leaf.rgb * COLOR.rgb * (0.87 + clamp(local_pos.y * 0.03,0.0,0.18));
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.36;
	ROUGHNESS = 0.85;
	SPECULAR = 0.22;
	// Very small transmitted-light contribution keeps fine canopy details legible.
	EMISSION = leaf.rgb * COLOR.rgb * 0.032;
}
