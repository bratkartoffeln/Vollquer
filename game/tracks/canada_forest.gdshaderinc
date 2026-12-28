// Branch-local coordinates follow the centre vein, even as the tips sway.
// The smaller needles fade out before they could shimmer at racing speed.
vec3 canadian_forest(vec3 base, vec2 st, vec2 tag, vec2 xz) {
	// Other props are tagged separately. Only the pine sprays use UV.x >= 1.
	if (tag.y!=0.0 || st.x<1.0) { return base; }
	float leaf = st.x + 0.39*abs(st.y);
	float span = fwidth(leaf);
	float ripple = sin(leaf*31.0+sin(leaf*13.0)*0.82);
	float sprays = 0.10*ripple*(1.0-smoothstep(0.028,0.090,span));
	float tips = 0.11*sin(leaf*103.0+sin(st.y*13.0)+1.2*ripple);
	float mottling = 0.09*sin(dot(xz,vec2(4.0,6.0))+st.y);
	return base*(1.0+sprays+mottling+tips*(1.0-smoothstep(0.009,0.029,span)));
}
