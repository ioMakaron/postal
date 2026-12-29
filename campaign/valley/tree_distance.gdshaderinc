// Both levels use the same radial blend and the same stationary pixel ranks.
// The focus guard includes arbitrarily high or oblique map views.
uniform vec3 tree_focus;
float tree_distance(vec3 root,vec3 eye){
	return max(length(root-eye),length(root.xz-tree_focus.xz)-50.);
}
float tree_fade(float d){
	return smoothstep(128.,205.,d);
}
float tree_rank(vec2 px){
	return fract(52.982*fract(dot(floor(px),vec2(.06711056,.00583715))));
}
