shader_type sky;
uniform vec3 weather;
uniform vec2 sky_grid=vec2(640.,360.);
global uniform vec4 valley_wind;
uniform vec4 drift;
uniform vec2 formation;
// Wind-stretched high ice filaments and a separate middle cloud deck.
float hash(vec2 p){
	vec3 f=fract(vec3(p.xyx)*.1031);
	f+=dot(f,f.yzx+33.33);
	return fract((f.x+f.y)*f.z);
}
float value_noise(vec2 p){
	vec2 i=floor(p), f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
vec3 upper_sky(vec3 c,vec3 ray,vec3 eye){
	vec2 plane=ray.xz/(ray.y+.09);
	vec2 high=plane*2.35+(eye.xz-drift.zw)*.0004;
	vec2 q=vec2(dot(high,vec2(.75,.66)),dot(high,vec2(-.66,.75)));
	q.y+=.36*value_noise(q*.8)+.22*sin(q.x*1.6);
	float veil=value_noise(q*vec2(.9,5.))*.65+value_noise(q*vec2(2.,16.))*.35;
	vec2 mid=plane*2.5+(eye.xz-drift.xy)*.0011;
	float cover=value_noise(mid)*.62+value_noise(mid*3.1)*.26+value_noise(mid*8.)*.12;
	float sheet=smoothstep(.57,.81,cover+.39*weather.z+.16*(formation.y-.54));
	float wisps=smoothstep(.51,.89,veil)*smoothstep(.19,.7,value_noise(high*.7));
	vec3 hue=mix(vec3(.94,.94,1.),vec3(1.,.51,.27),weather.x);
	hue=mix(hue,vec3(.17,.22,.38),weather.y);
	hue=mix(hue,vec3(.22,.29,.37),weather.z);
	float mask=floor(7.*(.43*wisps+.65*sheet)+.5)/7.;
	return mix(c,hue,mask*smoothstep(.035,.31,ray.y));
}
uniform sampler3D cumulus : filter_linear, repeat_enable;
// Traverse a repeating weather volume front to back. xy = ground, z = height.
float cloud_density(vec3 p){
	p.xy-=(drift.xy-valley_wind.xy)*(.00015*p.z);
	p.z*=1.33-.58*formation.x;
	if(p.z>.98)return 0.;
	float d=textureLod(cumulus,p,0.).r;
	d=smoothstep(.16-.14*formation.x,.78,d);
	if(weather.z>.01)d=max(d,weather.z*textureLod(cumulus,p+vec3(.36,.43,0.),0.).r);
	return d;
}
vec4 banks(vec3 ray,vec3 eye,float sun,float phase){
	float slope=max(ray.y,.0)+.066;
	
	vec2 origin=(eye.xz-valley_wind.xy)*.06;
	float bottom=max(8.,54.-eye.y*.06);
	vec3 scale=vec3(1./256.,1./256.,1./48.);
	float dz=min(1.05,1.56*slope+.09);
	vec3 step_ray=vec3(ray.xz/slope,1.)*scale*dz;
	vec3 p=vec3((origin+ray.xz*bottom/slope)/256.,0.)+step_ray*phase;
	vec3 light=vec3(LIGHT0_DIRECTION.xz,max(.18,LIGHT0_DIRECTION.y))*scale;
	vec3 lit=mix(vec3(.978,.934,.87),vec3(1.4,.74,.36),weather.x);
	vec3 shade=mix(vec3(.48,.60,.77),vec3(.39,.25,.39),weather.x);
	lit=mix(lit,vec3(.28,.31,.47),weather.y);
	shade=mix(shade,vec3(.053,.065,.139),weather.y);
	lit=mix(lit,vec3(.59,.64,.69),weather.z);
	shade=mix(shade,vec3(.146,.19,.25),weather.z);
	vec4 acc=vec4(0.);
	for(int i=0;i<114;i++){
		if(p.z>.91)break;
		float d=cloud_density(p);
		if(d>.01){
			float shadow=cloud_density(p+light*4.)*.62;
			shadow+=cloud_density(p+light*11.)*.38;
			float l=clamp(.12+1.08*p.z+.38*(1.-shadow)-.3*shadow,0.,1.);
			float level=.32*smoothstep(.15,.24,l)+.35*smoothstep(.43,.51,l)+.33*smoothstep(.69,.78,l);
			vec3 tint=mix(shade,lit,level);
			tint+=lit*(1.-shadow)*(.035+.27*pow(sun,6.))*(1.-weather.z);
			float weight=(1.-acc.a)*(1.-exp(-d*dz*.29/slope));
			acc+=vec4(tint,1.)*weight;
			if(acc.a>.988)break;
		}
		p+=step_ray;
	}
	return acc*smoothstep(.012,.153,ray.y);
}
void sky(){
	vec2 pixel=floor(SCREEN_UV*sky_grid);
	vec2 offset=(pixel+.5)/sky_grid-SCREEN_UV;
	vec3 ray=normalize(EYEDIR+dFdx(EYEDIR)*offset.x/max(abs(dFdx(SCREEN_UV.x)),.000001)
		+dFdy(EYEDIR)*offset.y/max(abs(dFdy(SCREEN_UV.y)),.000001)*sign(dFdy(SCREEN_UV.y)));
	if(AT_CUBEMAP_PASS)ray=EYEDIR;
	vec2 bit=mod(pixel,2.);
	float threshold=(2.*abs(bit.x-bit.y)+bit.y+.5)*.25;
	float y=max(0.,ray.y);
	float sun=max(dot(ray,LIGHT0_DIRECTION),0.);
	vec3 base=mix(vec3(.71,.81,.87),vec3(.085,.29,.57),pow(y,.53));
	vec3 band=mix(vec3(1.,.51,.21),vec3(.155,.22,.46),smoothstep(.01,.52,y));
	base=mix(base,band,weather.x);
	base=mix(base,mix(vec3(.17,.18,.33),vec3(.015,.026,.105),smoothstep(0.,.48,y)),weather.y);
	base=mix(base,mix(vec3(.42,.51,.55),vec3(.105,.18,.24),y),weather.z);
	if(weather.y>.001){
		vec2 stars=ray.xz/(y+.25)*180.;
		base+=vec3(.72,.79,1.)*weather.y*smoothstep(.08,.51,y)*step(.994,hash(floor(stars)))*(1.-smoothstep(.025,.19,length(fract(stars)-.5)));
	}
	base+=vec3(1.1,.37,.09)*weather.x*pow(sun,15.);
	base+=weather.y*vec3(.64,.81,1.)*(smoothstep(.99944,.99962,sun)+.16*pow(sun,40.));
	base+=(1.-weather.y-weather.z)*vec3(.85,.51,.22)*(pow(sun,7.)*.39+pow(sun,96.)*.36+smoothstep(.99965,.99979,sun)*1.6);
	if(y>.012 && !AT_CUBEMAP_PASS){
		// Composite distant layers behind the low volume.
		base=upper_sky(base,ray,POSITION);
		float phase=.35;
		vec4 cloud=banks(ray,POSITION,sun,phase);
		// Indexed light bands inside each puff, including the translucent edges.
		vec3 puff=cloud.rgb/max(cloud.a,.001);
		float value=max(dot(puff,vec3(.24,.62,.14)),.001);
		float steps=mix(9.,22.,weather.y);
		puff*=floor(value*steps+mix(.5,threshold,.52))/(steps*value);
		base=mix(base,puff,floor(cloud.a*6.+threshold)/6.);
	}
	vec3 palette=floor(max(base,vec3(0.))*40.+threshold)/40.;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	COLOR=palette;
#else
	COLOR=pow(palette,vec3(2.15));
#endif
}
