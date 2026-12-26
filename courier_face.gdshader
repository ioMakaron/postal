shader_type spatial;
// Palette remains anchored to the original rig and expression atlas.
varying vec3 surface_pos;

// Non-colour data maps. No texture frame switches or mesh morphs.
uniform sampler2D lids : filter_linear, repeat_disable;
uniform sampler2D features : filter_linear, repeat_disable;
uniform bool cat = false;
// Channels: opening, closure, horizontal pupil control, vertical pupil control.
uniform vec4 eye_l = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec4 eye_r = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec2 mouth = vec2(0.0, 0.0);
uniform vec3 ink : source_color = vec3(0.161, 0.110, 0.125);
uniform vec3 light_fur : source_color = vec3(0.99, 0.83, 0.58);
uniform vec3 amber : source_color = vec3(1.0, 0.72, 0.23);
uniform vec3 palate : source_color = vec3(0.38, 0.13, 0.12);
uniform vec3 tongue : source_color = vec3(0.8, 0.29, 0.22);

float detail_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i,vec2(127.1,311.7)),dot(i+vec2(1,0),vec2(127.1,311.7)),dot(i+vec2(0,1),vec2(127.1,311.7)),dot(i+vec2(1,1),vec2(127.1,311.7)))) * 43758.5453);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}
void vertex() {
	surface_pos = VERTEX;
}
void fragment() {
	// glTF palette values are linear. Compatibility performs lighting in sRGB.
	vec3 paint = OUTPUT_IS_SRGB ? pow(COLOR.rgb,vec3(1.0/2.2)) : COLOR.rgb;
	float cloth = smoothstep(0.0,0.012,COLOR.b-COLOR.r) * (1.0-smoothstep(0.045,0.12,max(COLOR.r,COLOR.b)));
	float leather = smoothstep(0.025,0.075,COLOR.r-COLOR.b) * (1.0-smoothstep(0.18,0.35,COLOR.r));
	vec2 fabric_uv = vec2(surface_pos.x + surface_pos.z, surface_pos.y);
	float fur_grain = detail_noise(fabric_uv*vec2(98.0,40.0));
	float weave = sin(fabric_uv.x*280.0)*sin(fabric_uv.y*280.0);
	float patina = detail_noise(fabric_uv*28.0);
	paint *= 0.96 + fur_grain*0.08 + cloth*weave*0.025 - leather*patina*0.055;
	float eye_finish = 0.0;
	vec2 p = UV * vec2(288.0,180.0) + vec2(-144.0,280.0);
	float x = abs(p.x);
	float aa = clamp(fwidth(p.y)*0.52,0.48,3.5);
	if (x < 144.0 && p.y > 282.0 && p.y < 458.0) {
		if (cat && p.y < 389.0) {
			paint = mix(paint,light_fur,smoothstep(-aa,aa,(p.y-276.0)*0.275-x));
		}
		if (x > 19.0 && x < 127.0 && p.y < 390.0) {
			vec4 ctrl = p.x < 0.0 ? eye_l : eye_r;
			vec3 profile = texture(lids,vec2(x/144.0,0.5)).rgb * 180.0 + 280.0;
			float t = clamp((x-20.0)/106.0,0.0,1.0);
			float curve = sin(PI*t);
			float focus = clamp((1.0-ctrl.x)*2.0,0.0,1.0);
			float upper = mix(profile.r,max(profile.r,368.0-32.0*t),focus);
			upper -= max(ctrl.x-1.0,0.0)*40.0*curve;
			float lower = profile.g-5.0*focus*curve;
			float blink = ctrl.y;
			float line = profile.b - max(0.0,mouth.y)*6.0*curve;
			float stroke = 1.0 + 5.0*curve;
			upper = mix(upper,line-stroke,blink);
			lower = mix(lower,line+stroke,blink);
			float outline = min(min(p.y-upper,lower-p.y),min(x-20.0,126.0-x));
			float sclera = min(min(p.y-upper-7.5,lower-p.y-1.7),min(x-22.0,120.0-x));
			float pupil_x = sign(p.x)*((cat ? 44.0 : 36.0)+18.0*abs(ctrl.z))+34.0*ctrl.z;
			vec2 pupil_uv = (p-vec2(pupil_x,350.0-ctrl.w*18.0))/vec2(54.0,114.0);
			pupil_uv *= 1.0+max(0.0,ctrl.x-1.0)*3.5;
			float pupil = texture(features,vec2(0.5)+pupil_uv).r;
			float light = smoothstep(-aa,aa,sclera)*(1.0-smoothstep(0.43,0.47,pupil));
			light *= 1.0-smoothstep(0.75,0.97,blink);
			vec3 iris = mix(ink,cat ? amber : light_fur,light);
			paint = mix(paint,iris,smoothstep(-aa,aa,outline));
			eye_finish = smoothstep(-aa,aa,sclera)*(1.0-blink);
		}
		if (x < 38.0 && p.y > 401.0) {
			float open = mouth.x;
			float smile = mouth.y;
			float q = min(x/30.0,1.0);
			float lip = 416.0+5.0*sin(PI*q)-4.0*q*q*q;
			lip = mix(lip,416.0+12.0*q*q,max(-smile,0.0));
			lip -= max(smile,0.0)*5.0*q*q;
			float bridge = min(1.5-x,416.0-p.y);
			float lip_line = min(30.0-x,1.9-abs(p.y-lip));
			float half_h = 2.0+open*14.0;
			float width = 30.0-open*(13.0-smile*11.0);
			vec2 mouth_uv = vec2(p.x/width,(p.y-mix(lip,414.0-6.0*q*q*smile,open)-half_h+2.0)/half_h);
			vec3 shape = texture(features,mouth_uv*0.43+vec2(0.5)).rgb;
			float lip_mask = smoothstep(0.46,0.51,shape.b);
			vec3 inside = mix(palate,tongue,smoothstep(0.31,0.36,shape.g));
			vec3 mouth_color = mix(ink,inside,smoothstep(0.54,0.58,shape.b)*smoothstep(0.05,0.45,open));
			paint = mix(paint,ink,smoothstep(-aa,aa,max(bridge,lip_line))*(1.0-smoothstep(0.0,0.35,open)));
			paint = mix(paint,mouth_color,lip_mask);
		}
	}
	ALBEDO = paint;
	ROUGHNESS = mix(mix(0.84,0.94,cloth)-leather*0.13,0.36,eye_finish);
	SPECULAR = mix(0.18,0.36,eye_finish);
}
