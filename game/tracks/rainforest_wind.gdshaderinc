// Branches share a gust, while secondary stems bend and individual
// leaves twist around their midrib. No displacement at the trunk.
vec3 jungle_wind(vec2 rest, float phase, float bend, vec2 st) {
	float t = wind_time;
	vec2 stream = vec2(0.82,0.57);
	float arrival = t - dot(rest,stream)*0.073;
	float gust = 0.26+0.74*wind_gust(0.63*arrival);
	float roll = sin(1.7*arrival+phase)+0.41*sin(2.86*t-phase*1.83);
	float drift = sin(0.84*arrival+phase*1.61);
	vec2 sway = stream*(0.41+0.27*roll)+vec2(-stream.y,stream.x)*(0.29*drift);
	float tip = max(0.0,st.x-1.0);
	float wave = dot(rest,vec2(0.79,-0.83))+phase*1.42;
	float flick = sin(6.7*t+wave)+0.44*sin(9.3*t-1.6*wave);
	float twist = st.y*sin(7.7*t+wave+1.6);
	vec2 ripple = stream*(0.13*tip*tip*flick);
	vec2 motion = bend*gust*(sway+ripple);
	return vec3(motion.x,bend*gust*(0.11*roll+0.18*tip*flick+0.12*twist),motion.y);
}

vec3 jungle_leaf(vec3 base, vec2 st, vec2 tag) {
	if (tag.y>=0.0 || st.x<1.0) { return base; }
	// Follow the bent blade and filter the veins at racing distance.
	float lateral = abs(st.y);
	float rib = 1.0-smoothstep(0.0,0.045+fwidth(st.y),lateral);
	float u = st.x-lateral*(0.15+0.07*st.y*st.y);
	float detail = 1.0-smoothstep(0.024,0.12,fwidth(u));
	float veins = pow(0.5+0.5*cos(u*72.0),5.0)*detail;
	float wax = 0.5+0.5*cos(1.9*wind_time+tag.y+st.y*2.7+u*5.2);
	float speckle = river_noise(vec2(st.x*14.0,st.y*4.5)+tag.y*36.0);
	float spots = smoothstep(0.69,0.92,speckle)*smoothstep(0.41,1.0,lateral);
	vec3 leaf = mix(base,vec3(0.36,0.27,0.06),spots*detail*0.77);
	return leaf*(0.82+0.14*veins+0.2*rib+0.1*wax+0.23*speckle)+vec3(0.09,0.085,0.025)*rib;
}
