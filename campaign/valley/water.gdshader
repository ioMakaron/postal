shader_type spatial;
#include "res://campaign/valley/breeze.gdshaderinc"
uniform vec3 weather;
uniform sampler2D elevation : filter_linear, repeat_disable;
varying vec2 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	vec2 cell=(floor(p*8.)+.5)*.125;
	vec2 code=texture(elevation,(cell/10.+.5)/vec2(1201.,801.)).rg;
	float depth=5.-dot(code,vec2(652.8,2.55));
	float dist=distance(CAMERA_POSITION_WORLD.xz,cell);
	float detail=1.-smoothstep(23.,138.,dist);
	// Ripples follow the low wind with inertia. Eight texels per metre in world space.
	vec2 swell=cell-.18*valley_wind.xy;
	vec2 wave=cell-.097*valley_wind.xy;
	float a=sin(dot(swell,vec2(.54,.29))+sin(swell.y*.35));
	float b=sin(dot(swell,vec2(.82,1.77))+a*1.26);
	float c=sin(dot(wave,vec2(1.04,5.27))+b+a);
	float d=cos(dot(wave,vec2(3.2,-2.16))+a*2.);
	// Reduce high frequency surface normals beyond the visible wave detail.
	vec2 ripple=vec2(.016*a+.023*b,.018*b-.014*a)*(.26+.74*detail)
		+vec2(c,d)*(.017+.028*weather.z)*detail;
	ripple=mix(ripple,round(ripple*80.)/80.,detail);
	vec3 normal=normalize(vec3(ripple.x,1.,ripple.y));
	vec3 view=normalize(CAMERA_POSITION_WORLD-vec3(cell.x,0.,cell.y));
	float fresnel=pow(1.-clamp(dot(view,normal),0.,1.),3.);
	vec3 deep=vec3(.025,.091,.128);
	vec3 shoal=vec3(.133,.263,.203);
	float waterline=.55*smoothstep(.09,.32,depth)+.45*smoothstep(.48,1.38,depth);
	// Break up long depth contours with small caustics and wind-driven facets.
	float facets=(.075*a+.042*d)*detail;
	vec3 lake=mix(shoal,deep,round(clamp(waterline+facets,0.,1.)*8.)*.125);
	float shoals=step(.16,depth)*(1.-smoothstep(.38,1.42,depth))*detail;
	float caustic=step(.83,1.-abs(.54*c+.46*d))*step(.15,.55*a+.45*b)*shoals;
	lake+=vec3(.16,.108,.038)*caustic;
	// Two offset crests follow the height field. Break the inner line into flecks.
	float shore=depth-.071-.035*b-.015*c;
	float lace=1.-smoothstep(.022,.068,abs(shore));
	float flecks=1.-smoothstep(.008,.045,abs(shore-.12-.022*a));
	float foam=(lace*smoothstep(-.85,.32,a+.34*d)+flecks*smoothstep(.39,.92,d)) * detail;
	foam=floor(foam*4.+.5)*.25;
	float pulse=.71*c+.13*d+.16*a;
	float spark=(step(.875,pulse)+.29*step(.74,pulse))*detail*smoothstep(.14,.6,depth);
	lake*=.94+.14*step(.21,.5*b+.5*a)*detail;
	ALBEDO=mix(lake,vec3(.68,.77,.71),foam*.76);
	NORMAL=normalize((VIEW_MATRIX*vec4(normal,0.)).xyz);
	ROUGHNESS=.315+.14*weather.z+.11*(1.-detail);
	SPECULAR=.43;
	vec3 glint=mix(vec3(.29,.48,.61),vec3(.92,.44,.17),weather.x);
	vec3 crest=mix(vec3(.72,.94,1.),vec3(1.,.65,.23),weather.x);
	float visibility_gain=1.-.81*weather.y-.52*weather.z;
	EMISSION=(glint*(.08+.015*round(16.*fresnel))+crest*(spark*.39+foam*.12))*visibility_gain;
}
