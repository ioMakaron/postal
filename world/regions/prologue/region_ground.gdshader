shader_type spatial;

uniform sampler2D forest_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trail_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D trail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_pos;
varying vec3 world_normal;
varying vec2 route_mask;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	route_mask = COLOR.rg;
}

void fragment() {
	vec2 uv = world_pos.xz * 0.48;
	vec3 base = texture(forest_color, uv).rgb;
	vec3 bump = texture(forest_normal, uv).rgb;
	float asphalt = route_mask.r;
	float trail = route_mask.g * (1.0 - asphalt);
	vec3 road = texture(road_color, uv).rgb;
	float value = dot(road, vec3(0.299, 0.587, 0.114));
	road = mix(road, vec3(value) * vec3(0.94, 0.97, 1.0), 0.55);
	base = mix(base, texture(trail_color, uv).rgb, trail);
	base = mix(base, road, asphalt);
	bump = mix(bump, texture(trail_normal, uv).rgb, trail);
	bump = mix(bump, texture(road_normal, uv).rgb, asphalt) * 2.0 - 1.0;
	vec3 n = normalize(world_normal);
	vec3 tangent = normalize(vec3(1.0, 0.0, 0.0) - n * n.x);
	vec3 bitangent = normalize(vec3(0.0, 0.0, 1.0) - n * n.z);
	NORMAL = (VIEW_MATRIX * vec4(normalize(n + (tangent * bump.x - bitangent * bump.y) * 0.62), 0.0)).xyz;
	vec3 forest_tint = mix(vec3(0.80, 0.87, 0.75), vec3(1.0), max(asphalt, trail * 0.75));
	ALBEDO = base * forest_tint * (0.86 + 0.14 * sin(world_pos.x * 0.22 + world_pos.z * 0.13));
	ROUGHNESS = mix(0.96, 0.76, asphalt);
}
