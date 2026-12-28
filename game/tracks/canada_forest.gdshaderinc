// A gust travels across the hillside. Stems respond at different rates
// while the outer sprays lift and settle faster than the trunk.
vec3 pine_wind(vec2 rest, float phase, float bend, float vein) {
	float t = wind_time;
	vec2 direction = vec2(0.8,0.6);
	float arrival = t-dot(rest,direction)*0.065;
	float gust = 0.28+0.72*wind_gust(0.59*arrival);
	float sway = sin(t*(1.9+0.32*sin(phase))+phase);
	float crosswind = sin(1.21*arrival+phase)+0.4*sin(0.79*t-phase);
	vec2 motion = direction*(0.39+0.54*sway+0.26*sin(2.17*arrival));
	motion += vec2(-direction.y,direction.x)*0.31*crosswind;
	float tip = max(vein-1.0,0.0);
	float flutter = tip*tip*sin(6.7*t+phase+dot(rest,vec2(0.84,-1.15)));
	motion = bend*motion+direction*0.10*flutter;
	return gust*vec3(motion.x,0.16*flutter,motion.y);
}

// Branch-local coordinates follow the centre vein, even as the tips sway.
// The smaller needles fade out before they could shimmer at racing speed.
vec3 canadian_forest(vec3 base, vec2 st, vec2 tag, vec2 xz) {
	// Other props are tagged separately. Only the pine sprays use UV.x >= 1.
	if (tag.y>=0.0 || st.x<1.0) { return base; }
	float leaf = st.x + 0.39*abs(st.y);
	float span = fwidth(leaf);
	float ripple = sin(leaf*31.0+sin(leaf*13.0)*0.82);
	float sprays = 0.10*ripple*(1.0-smoothstep(0.028,0.090,span));
	float tips = 0.11*sin(leaf*103.0+sin(st.y*13.0)+1.2*ripple);
	float mottling = 0.09*sin(dot(xz,vec2(4.0,6.0))+st.y);
	return base*(1.0+sprays+mottling+tips*(1.0-smoothstep(0.009,0.029,span)));
}
