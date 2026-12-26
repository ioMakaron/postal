shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 base_color : source_color = vec4(0.35, 0.37, 0.22, 1.0);
uniform int surface_kind = 0;
uniform float meters_per_tile = 2.0;
uniform float normal_strength = 0.8;
uniform vec2 patch_center = vec2(0.0);
uniform vec2 patch_half = vec2(4.0,9.0);
varying vec3 world_pos;
varying vec3 world_normal;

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
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec2 p = world_pos.xz;
	vec3 geometric_normal = normalize(world_normal);
	vec3 u_axis = vec3(1.0, 0.0, 0.0);
	vec3 v_axis = vec3(0.0, 0.0, 1.0);
	vec2 uv = p / meters_per_tile;
	if (abs(geometric_normal.y) < 0.45) {
		if (abs(geometric_normal.z) > abs(geometric_normal.x)) {
			uv = world_pos.xy / meters_per_tile;
			v_axis = vec3(0.0, 1.0, 0.0);
		} else {
			uv = world_pos.zy / meters_per_tile;
			u_axis = vec3(0.0, 0.0, 1.0);
			v_axis = vec3(0.0, 1.0, 0.0);
		}
	}
	float macro = noise2(p * 0.21);
	float fine = noise2(p * 2.7);
	vec3 color = texture(albedo_map, uv).rgb;
	vec3 bump = texture(normal_map, uv).rgb;
	vec3 arm = texture(arm_map, uv).rgb;
	float verge = 0.0;
	float wet = 0.0;
	float puddle = 0.0;
	if (surface_kind == 1) {
		verge = smoothstep(3.28, 4.0, abs(p.x) + 0.28 * (fine - 0.5));
		wet = smoothstep(0.62, 0.83, macro) * 0.27;
		float asphalt_luma=dot(color,vec3(0.299,0.587,0.114));
		color=mix(color,vec3(asphalt_luma)*vec3(0.92,0.96,1.0),0.60);
	} else if (surface_kind == 2) {
		verge = smoothstep(2.42, 3.0, abs(p.x - 10.0) + 0.23 * (fine - 0.5));
		float track_x = abs(abs(p.x - 10.0) - 1.08 + noise2(vec2(p.x * 0.16, p.y * 0.38)) * 0.22 - 0.10);
		wet = (1.0 - smoothstep(0.17, 0.46, track_x)) * smoothstep(0.25, 0.71, macro);
		puddle = smoothstep(0.62, 0.90, wet) * smoothstep(0.34,0.65,noise2(p*vec2(2.4,.62)));
	} else if (surface_kind == 0) {
		float leaf_patch = smoothstep(0.44, 0.78, macro) * 0.38;
		wet = leaf_patch * smoothstep(0.15, 0.66, fine);
	} else if (surface_kind == 5) {
		vec2 edge = abs(p-patch_center)/patch_half;
		float edge_factor=max(edge.x,edge.y)+(fine-0.5)*0.075;
		verge=smoothstep(0.76,1.0,edge_factor);
	}
	if (verge > 0.005) {
		vec2 leaf_uv = p * 0.5 + vec2(0.33, 0.82);
		color = mix(color, texture(forest_albedo, leaf_uv).rgb, verge);
		bump = mix(bump, texture(forest_normal, leaf_uv).rgb, verge);
		arm = mix(arm, texture(forest_arm, leaf_uv).rgb, verge);
	}
	if (wet > 0.005) {
		vec2 mud_uv = p * 0.61 + vec2(1.71, 0.49);
		color = mix(color, texture(mud_albedo, mud_uv).rgb, wet * (1.0 - verge));
		bump = mix(bump, texture(mud_normal, mud_uv).rgb, wet);
		arm = mix(arm, texture(mud_arm, mud_uv).rgb, wet);
	}
	// Broad variation reduces scan repetition while preserving photographed detail.
	color *= (0.78 + macro * 0.35) * mix(vec3(1.0), base_color.rgb * 2.0, 0.16);
	vec3 sampled = bump * 2.0 - 1.0;
	vec3 tangent = normalize(u_axis - geometric_normal * dot(u_axis, geometric_normal));
	vec3 bitangent = normalize(v_axis - geometric_normal * dot(v_axis, geometric_normal));
	vec3 perturbed = normalize(geometric_normal + (tangent * sampled.x - bitangent * sampled.y) * normal_strength * max(0.5, 1.0 - wet * 0.4));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(mix(perturbed,geometric_normal,puddle*.84)), 0.0)).xyz);
	ALBEDO = mix(color,color*.48,puddle*.65);
	AO = arm.r;
	ROUGHNESS = clamp(mix(mix(arm.g, 0.34, wet * 0.78),.14,puddle), 0.14, 0.98);
	METALLIC = 0.0;
	SPECULAR = mix(0.34,.68,puddle);
}
