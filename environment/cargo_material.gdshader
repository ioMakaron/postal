shader_type spatial;

uniform vec4 base_color : source_color = vec4(.58,.42,.25,1.0);
uniform bool enamel = false;
varying vec3 local_pos;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { local_pos = VERTEX; }
void fragment() {
	vec2 p = vec2(local_pos.x + local_pos.z * 0.73, local_pos.y);
	float fiber = noise2(p * vec2(110.0, 72.0));
	float grime = noise2(p * vec2(9.0, 3.2));
	vec3 color = base_color.rgb * (0.78 + grime * 0.30 + fiber * 0.09);
	if (enamel) {
		float edge_dirt=1.0-smoothstep(-.86,-.52,local_pos.y);
		float rust=smoothstep(.71,.91,noise2(p*vec2(37.0,13.0))) * (0.18 + edge_dirt*.56);
		color=mix(color,vec3(.30,.19,.12),rust);
		color*=1.0-edge_dirt*.18;
		ROUGHNESS=mix(.40,.78,grime*.72+edge_dirt*.28);
		METALLIC=.15;
		SPECULAR=.43;
	} else {
		ROUGHNESS=.88;
		SPECULAR=.21;
	}
	ALBEDO=color;
}
