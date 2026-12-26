shader_type spatial;
render_mode cull_disabled;
uniform float wind_strength = 0.12;
uniform float flexible_height = 0.0;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float phase = root.x * 0.23 + root.z * 0.17;
	float weight = max(VERTEX.y - flexible_height, 0.0);
	VERTEX.x += sin(TIME * 1.65 + phase + VERTEX.y * 0.7) * weight * wind_strength;
	VERTEX.z += cos(TIME * 1.1 + phase) * weight * wind_strength * 0.5;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.93;
	SPECULAR = 0.18;
}
