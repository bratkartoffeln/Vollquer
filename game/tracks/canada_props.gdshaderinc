// Bundle coordinates are in metres, with x following the cut stems.
// Fade sub-pixel fibres out gradually as the camera moves away.
vec3 straw(vec3 base, vec2 st) {
	float span = max(length(dFdx(st)), length(dFdy(st)));
	float bend = 0.015*sin(st.x*4.7+st.y*2.7)+0.006*sin(st.x*13.0-st.y*8.0);
	vec2 uv = vec2(st.x,st.y+bend);
	float bunch = sin(uv.y*35.0+sin(uv.x*3.1))*0.075;
	vec2 cell = floor(uv*vec2(2.6,42.0));
	vec3 p = fract(vec3(cell.xyx)*vec3(0.1031,0.1030,0.0973));
	p += dot(p,p.yzx+33.33);
	float grain = fract((p.x+p.y)*p.z);
	float stem = fract(uv.y*42.0);
	float detail = (grain-0.5)*0.43+0.12*sin(stem*6.2832);
	return base*(1.0+bunch*(1.0-smoothstep(0.06,0.18,span))+
			detail*(1.0-smoothstep(0.012,0.065,span)));
}
