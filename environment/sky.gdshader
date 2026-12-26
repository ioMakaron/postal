shader_type sky;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
void sky() {
	float elevation = max(EYEDIR.y, 0.0);
	vec3 horizon = vec3(0.43, 0.51, 0.54);
	vec3 zenith = vec3(0.15, 0.26, 0.36);
	vec3 base = mix(horizon, zenith, smoothstep(0.0, 0.86, elevation));
	vec2 p = EYEDIR.xz / (elevation + 0.15) * 2.8 + vec2(8.7, 17.4);
	float cloud_field = noise2(p) * 0.57 + noise2(p * 2.07) * 0.27 + noise2(p * 4.12) * 0.11 + noise2(p * 8.21) * 0.05;
	float cloud = smoothstep(0.43, 0.66, cloud_field) * smoothstep(0.02, 0.24, elevation);
	vec3 cloud_color = mix(vec3(0.39, 0.43, 0.44), vec3(0.64, 0.65, 0.63), smoothstep(0.44, 0.77, cloud_field));
	if (LIGHT0_ENABLED) {
		float glow = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		base += vec3(0.23, 0.17, 0.09) * pow(glow, 28.0);
		cloud_color += vec3(0.13, 0.09, 0.04) * pow(glow, 8.0);
	}
	COLOR = mix(base, cloud_color, cloud);
	if (EYEDIR.y < 0.0) COLOR = mix(horizon, vec3(0.15, 0.20, 0.17), smoothstep(0.0, 0.65, -EYEDIR.y));
}
