shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float texture_scale = 1.0;
uniform float palette_mix = 0.65;
uniform float normal_strength = 0.8;
uniform bool birch_bark = false;
varying vec3 object_pos;
varying vec3 object_normal;
varying vec3 world_normal;
varying vec3 world_x;
varying vec3 world_y;
varying vec3 world_z;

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
	object_pos = VERTEX;
	object_normal = NORMAL;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	world_x = normalize(MODEL_MATRIX[0].xyz);
	world_y = normalize(MODEL_MATRIX[1].xyz);
	world_z = normalize(MODEL_MATRIX[2].xyz);
}
void fragment() {
	vec3 n = normalize(object_normal);
	vec3 geom = normalize(world_normal);
	vec3 axis = abs(n);
	vec2 uv = object_pos.xy * texture_scale;
	vec3 u_axis = world_x;
	vec3 v_axis = world_y;
	if (axis.y > axis.x && axis.y > axis.z) {
		uv = object_pos.xz * texture_scale;
		v_axis = world_z;
	} else if (axis.x > axis.z) {
		uv = object_pos.zy * texture_scale;
		u_axis = world_z;
	}
	vec3 tex = texture(albedo_map, uv).rgb;
	vec3 detail = texture(normal_map, uv).rgb * 2.0 - 1.0;
	vec3 arm = texture(arm_map, uv).rgb;
	float lightness = dot(tex, vec3(0.299, 0.587, 0.114));
	vec3 palette = COLOR.rgb * (0.46 + lightness * 1.52);
	ALBEDO = mix(tex, palette, palette_mix);
	if (birch_bark) {
		float around = atan(object_pos.z, object_pos.x) * 2.0;
		float streak = noise2(vec2(around * 2.6, object_pos.y * 19.0));
		float scar = smoothstep(0.65, 0.80, streak) * smoothstep(0.29, 0.60, noise2(vec2(around, object_pos.y * 2.4)));
		ALBEDO = mix(vec3(0.71,0.68,0.60) * (0.72 + lightness * 0.48), vec3(0.075,0.065,0.051), scar);
	}
	vec3 u_projected = normalize(u_axis - geom * dot(geom, u_axis));
	vec3 v_projected = normalize(v_axis - geom * dot(geom, v_axis));
	vec3 perturbed = normalize(geom + (u_projected * detail.x - v_projected * detail.y) * normal_strength);
	NORMAL = normalize((VIEW_MATRIX * vec4(perturbed, 0.0)).xyz);
	AO = arm.r;
	ROUGHNESS = clamp(arm.g, 0.17, 1.0);
	METALLIC = arm.b;
	SPECULAR = 0.43;
}
