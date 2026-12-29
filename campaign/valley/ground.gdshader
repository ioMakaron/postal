shader_type spatial;
#include "res://campaign/valley/breeze.gdshaderinc"
uniform vec3 weather;
uniform vec3 cloud_light;
uniform sampler3D cumulus : filter_linear, repeat_enable;
uniform sampler2D coverage : filter_linear, repeat_disable;
uniform sampler2D soil : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D grit : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D fields : filter_linear, repeat_disable;
uniform sampler2D stone : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform sampler2D litter : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D flowers : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D straw : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D tracks : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D mud : source_color, repeat_enable, filter_nearest_mipmap;
varying vec2 pos;
varying float height;
varying float slope;
void vertex(){
	slope=length(NORMAL.xz);
	height=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec3 m=texture(coverage,pos/vec2(12000.,8000.)).rgb;
	vec2 uv=pos*.125;
	vec3 grain=texture(soil,uv).rgb;
	vec3 gravel=texture(grit,uv).rgb;
	float patchiness=clamp((textureLod(clouds,pos/53.,1.).g-.46)*1.25+.19,.03,.35);
	float mosaic=sin(pos.x*.018+sin(pos.y*.032))*cos(pos.y*.021+height*.089);
	float dry=smoothstep(.12,.38,patchiness+height*.00035+mosaic*.12);
	vec3 grass=grain*vec3(.69,.85,.77);
	if (m.b>.05) {
		vec3 leaves=texture(litter,uv).rgb;
		grass=mix(grass,leaves*vec3(.74,.87,.82),smoothstep(.07,.88,m.b)*.89);
	} else {
		vec3 tufts=texture(straw,uv*4.).rgb;
		vec3 bloom=texture(flowers,uv*4.).rgb;
		grass=mix(grass,mix(bloom,tufts,dry),.53*smoothstep(.12,.35,patchiness));
	}
	grass*=mix(vec3(.69,.86,.92),vec3(1.),smoothstep(1.2,11.,height));
	vec3 farm=texture(fields,pos/vec2(12000.,8000.)).rgb;
	float angle=3.14159*farm.g;
	float row=dot(pos,vec2(cos(angle),sin(angle)));
	float rows=.79+.16*sin(row*5.2)+.052*sin(row*15.6);
	vec3 crops=mix(vec3(.185,.085,.029),vec3(.47,.306,.066),farm.b);
	grass=mix(grass,crops*rows*(.77+grain.g),smoothstep(.2,.8,farm.r));
	vec3 rock=texture(stone,uv).rgb;
	float exposed=smoothstep(.28,.58,slope+grain.g*.31);
	grass=mix(grass,rock,exposed);
	grass=mix(rock*vec3(.78,.74,.66),grass,smoothstep(.22,1.32,height+grain.r*.52));
	float grit_line=m.r+.08*(grain.g-.21)+.018*sin(pos.x*1.41+pos.y*1.3);
	float rut=1.-smoothstep(.015,.083,abs(grit_line-.705));
	float damp=smoothstep(.29,.64,patchiness+grain.g*.52)*rut;
	vec3 dirt=gravel*vec3(.85,.92,.99);
	if(rut>.001){
		// Isolate a single tire imprint, with coverage defining both curved wheel paths.
		vec2 tread=vec2(.21+(grit_line-.705)*1.1,(pos.y+.81*pos.x)*.5);
		dirt=mix(dirt,textureLod(tracks,tread,clamp(log2(max(.01,length(VERTEX))*.053),0.,6.)).rgb,.66*rut);
	}
	float puddle=0.;
	if(weather.z>.001){
		vec3 wet=texture(mud,uv*4.).rgb;
		float hollows=.5+.25*sin(pos.x*1.72+pos.y*.86)+.25*sin(pos.y*2.7-pos.x*.58);
		puddle=weather.z*smoothstep(.49,.74,m.r)*smoothstep(.31,.445,patchiness+gravel.r*.38+rut*.09+.24*(hollows-.5));
		dirt=mix(dirt,wet,weather.z*(.32+.25*rut));
		grass*=1.-.12*weather.z;
	}
	// Sunlit wind fronts travel along the same vector as the ribbons and grass.
	float pulse=floor(4.*breeze_front(floor(pos*8.)*.125)+.5)*.25;
	grass*=1.+pulse*.117*(1.-m.b)*(1.-smoothstep(42.,105.,length(VERTEX)))*(1.-weather.y);
	vec3 land=mix(grass,dirt,smoothstep(.23,.52,m.r+grain.g*.39-.026));
	float altitude=900.-height;
	vec2 proj=(floor(pos*.5)*2.-valley_wind.xy+cloud_light.xy*altitude)*(.06/256.);
	float shade=textureLod(cumulus,vec3(proj+cloud_light.xy*.025,.145),0.).r;
	shade=max(shade,textureLod(cumulus,vec3(proj+cloud_light.xy*.061,.36),0.).r);
	float cloud=floor(smoothstep(.04,.79,shade)*3.+.5)/3.;
	land*=mix(vec3(1.035,1.,.96),vec3(.63,.74,.87),cloud*(.6+.4*cloud_light.z)*(1.-.78*weather.z));
ALBEDO=land*(.96+.12*smoothstep(.02,.23,patchiness));
	ROUGHNESS=mix(mix(.53,.96,smoothstep(0.,1.,height))-.31*damp,.29,puddle);
	SPECULAR=.34+.31*puddle;
	if (puddle>.02) {
		float drop=sin(length(fract(floor(pos*32.)*(2.7/32.))-.5)*29.-TIME*12.);
		NORMAL=normalize(NORMAL+vec3(drop*.038,0.,drop*.022)*puddle);
	}
}
