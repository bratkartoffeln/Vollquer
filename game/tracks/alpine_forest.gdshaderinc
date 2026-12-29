// Spruce boughs carry irregular pillows of snow. The darker edge marks
// the underside where green sprays emerge from under the snow.
vec3 alpine_forest(vec3 base, vec2 st, vec2 tag, vec2 xz) {
	if (tag.y>=0.0 || st.x<1.0) { return base; }
	float powder = river_noise(xz*4.9);
	float depth = st.y+0.15*(powder-0.5);
	float blur = min(0.20,fwidth(depth));
	float cover = smoothstep(0.415-blur,0.53+blur,depth);
	float bevel = smoothstep(0.43,0.99,depth);
	vec3 snow = mix(vec3(0.50,0.62,0.71),vec3(0.94,0.97,1.0),bevel);
	snow *= 0.88+0.12*powder;
	float needles = 0.92+0.12*sin(st.x*78.0+powder*2.9)*(1.0-smoothstep(0.009,0.045,fwidth(st.x)));
	return mix(base*vec3(0.72,0.92,1.23)*needles,snow,cover);
}
