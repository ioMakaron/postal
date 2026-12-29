// Broad value groups with soft thresholds preserve small pixel clusters.
void light(){
	float nl=max(dot(NORMAL,LIGHT),0.);
	float band=.33*smoothstep(.03,.19,nl)+.34*smoothstep(.34,.52,nl)+.33*smoothstep(.71,.91,nl);
	float key=mix(nl,band,.55);
	vec3 sun_tone=mix(vec3(.91,.935,1.),vec3(1.,.992,.95),band);
	DIFFUSE_LIGHT+=sun_tone*LIGHT_COLOR*(key*ATTENUATION/PI);
}
