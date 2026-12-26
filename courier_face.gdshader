shader_type spatial;
// Palette remains anchored to the original rig and expression atlas.
varying vec3 surface_pos;

// Non-colour data maps. No texture frame switches or mesh morphs.
uniform sampler2D lids : filter_linear, repeat_disable;
uniform sampler2D features : filter_linear, repeat_disable;
uniform bool cat = false;
uniform sampler2D uniform_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D uniform_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D uniform_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leather_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leather_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leather_arm : filter_linear_mipmap_anisotropic, repeat_enable;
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
	// SurfaceDetail is a second, rest-space projection. The original Expression
	// UV remains entirely independent and continues to drive the facial atlas.
	int kind = int(floor(UV2.x / 16.0));
	vec2 detail_uv = vec2(UV2.x - float(kind) * 16.0 - 8.0, UV2.y);
	vec3 map_normal = vec3(0.0,0.0,1.0);
	float material_roughness = 0.84;
	float material_metal = 0.0;
	float material_specular = 0.18;
	float detail_strength = 0.10;
	if (kind == 1) {
		vec3 cloth_tex = texture(uniform_albedo, detail_uv).rgb;
		vec3 arm = texture(uniform_arm, detail_uv).rgb;
		float luma = dot(cloth_tex,vec3(0.299,0.587,0.114));
		paint *= (0.82 + luma * 0.57) * mix(0.90,1.04,arm.r);
		map_normal = texture(uniform_normal,detail_uv).rgb * 2.0 - 1.0;
		material_roughness = clamp(mix(0.94,arm.g,0.46),0.66,0.98);
		detail_strength = 0.34;
	} else if (kind == 2) {
		vec3 leather_tex = texture(leather_albedo, detail_uv).rgb;
		vec3 arm = texture(leather_arm,detail_uv).rgb;
		float luma = dot(leather_tex,vec3(0.299,0.587,0.114));
		paint *= (0.69 + luma * 0.77) * mix(0.93,1.03,arm.r);
		map_normal = texture(leather_normal,detail_uv).rgb * 2.0 - 1.0;
		material_roughness = clamp(mix(0.71,arm.g,0.57),0.43,0.90);
		material_specular = 0.28;
		detail_strength = 0.29;
	} else if (kind == 3) {
		float abrasion = detail_noise(detail_uv*vec2(34.0,12.0));
		paint *= 0.79 + abrasion * 0.31;
		material_roughness = 0.45 + abrasion * 0.20;
		material_metal = 0.55;
		material_specular = 0.44;
	} else {
		float fur_grain = detail_noise(detail_uv*vec2(42.0,16.0));
		float fur_lines = detail_noise(detail_uv*vec2(110.0,26.0));
		paint *= 0.91 + fur_grain*0.14 + fur_lines*0.045;
		map_normal.xy = vec2(fur_lines-0.5,fur_grain-0.5)*0.20;
		material_roughness = 0.83 + fur_grain * 0.09;
	}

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
			vec3 iris_tone = mix(cat ? amber : light_fur, (cat ? amber : light_fur)*0.83, smoothstep(319.0,385.0,p.y));
			vec3 iris = mix(ink,iris_tone,light);
			float catchlight = 1.0-smoothstep(0.065,0.105,length((pupil_uv-vec2(-0.15,-0.16))*vec2(1.0,0.78)));
			catchlight *= smoothstep(0.47,0.55,pupil) * (1.0-smoothstep(0.15,0.68,blink));
			iris = mix(iris,vec3(0.87,0.90,0.87),catchlight*0.72);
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
	// Secondary UVs use their own cotangent frame, independent of the face UV tangents.
	vec3 n = normalize(NORMAL);
	vec3 dp1 = dFdx(VERTEX);
	vec3 dp2 = dFdy(VERTEX);
	vec2 duv1 = dFdx(detail_uv);
	vec2 duv2 = dFdy(detail_uv);
	vec3 tangent = cross(dp2,n)*duv1.x + cross(n,dp1)*duv2.x;
	vec3 bitangent = cross(dp2,n)*duv1.y + cross(n,dp1)*duv2.y;
	float norm_factor = inversesqrt(max(dot(tangent,tangent),dot(bitangent,bitangent))+0.0000001);
	NORMAL = normalize(n+(tangent*map_normal.x-bitangent*map_normal.y)*norm_factor*detail_strength*(1.0-eye_finish));
	ALBEDO = paint;
	ROUGHNESS = mix(material_roughness,0.32,eye_finish);
	METALLIC = material_metal * (1.0-eye_finish);
	SPECULAR = mix(material_specular,0.38,eye_finish);
}
