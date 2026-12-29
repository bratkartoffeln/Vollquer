// Port water in metres. Only the fixed structures use the unmirrored
// coordinates. Splash centres already follow the current driving direction.
uniform int port_impacts = 0;
uniform vec3 port_rings[6];

vec3 tokyo_basin(vec3 p, float height, vec3 eye, float quay) {
	vec2 q = vec2(p.x*river_sign,p.z);
	if (quay>0.5) {
		vec2 wall = vec2((q.x+q.y)/3.6,height);
		float joint = smoothstep(0.0,0.023,abs(fract(wall.x+0.5)-0.5));
		float damp = smoothstep(-14.35,-13.5,height+0.24*river_noise(wall*4.0));
		vec3 stone = night ? vec3(0.16,0.17,0.20) : vec3(0.47,0.46,0.44);
		return stone*(0.6+0.4*joint)*(0.48+0.42*damp+0.24*river_noise(wall*9.0));
	}
	float t = wind_time;
	float swell = river_noise(q*vec2(0.29,0.55)+vec2(0.16,-0.23)*t);
	float wave = river_noise(q*vec2(0.71,2.4)+vec2(0.32,t*0.68)+swell*1.7);
	float ripple = river_noise(q.yx*vec2(1.7,3.8)-vec2(0.77,0.35)*t+swell);
	float crest = 0.62*wave+0.38*ripple;
	float glint = smoothstep(0.67,0.92,crest);
	float sky = 1.0-abs(normalize(eye).y);
	vec3 deep = night ? vec3(0.008,0.058,0.105) : vec3(0.028,0.26,0.34);
	vec3 light = night ? vec3(0.076,0.21,0.31) : vec3(0.28,0.60,0.72);
	vec3 sea = mix(deep,light,clamp(0.46*swell+0.6*crest+0.45*sky-0.18,0.0,1.0));
	sea += glint*(night ? vec3(0.06,0.13,0.18) : vec3(0.52,0.54,0.51));

	// The two moored freighters lie at right angles. Break up the long
	// reflections of their portholes and red hulls with the same wave field.
	vec2 broadside = abs(q-vec2(-84.5,-290.1));
	vec2 stern = abs(q.yx-vec2(-267.0,-149.45));
	vec2 hull = length(max(broadside-vec2(22.0,0.0),vec2(0.0))) <
			length(max(stern-vec2(17.0,0.0),vec2(0.0))) ? broadside : stern;
	float range = hull.y;
	float reach = (1.0-smoothstep(14.0,23.0,hull.x))*(1.0-smoothstep(0.0,14.0,range));
	float distortion = (crest-0.5)*(3.0+range);
	float lamps = abs(fract((hull.x+distortion)/7.0)-0.5);
	sea = mix(sea,vec3(0.41,0.044,0.049),reach*0.45*(1.0-smoothstep(0.0,4.0,range)));
	if (night) {
		sea += vec3(0.93,0.49,0.12)*reach*(1.0-smoothstep(0.01,0.195,lamps))*(0.18+0.95*wave);
	}
	for (int i=0; i<port_impacts; i++) {
		vec3 ring = port_rings[i];
		float r = distance(p.xz,ring.xy)+0.4*(wave-0.5);
		float edge = r-0.55-7.5*ring.z;
		float foam = 1.0-smoothstep(0.02,0.39,min(abs(edge),abs(edge+1.15)+0.08));
		sea += vec3(0.64,0.85,0.93)*foam*(0.56+0.58*ripple)*(1.0-smoothstep(0.24,0.86,ring.z));
	}
	return sea;
}

vec3 tokyo_finish(vec3 base, vec2 uv, vec3 p, vec4 slope, vec3 eye) {
	ivec2 cell = ivec2(floor(uv*16.0));
	int tile = cell.y*16+cell.x;
	p.x *= river_sign;
	if (tile==11 && slope.a<0.05) {
		vec3 n = slope.rgb*2.0-1.0;
		n.x *= river_sign;
		n.y /= max(0.01,elevation.x);
		vec3 stone = alpine_slope(vec3(0.24,0.25,0.27),p,normalize(n),0.0);
		return night ? stone*vec3(0.25,0.34,0.45) : stone;
	}
	if (tile==134 || tile==204 || tile==218 || tile==238) {
		vec2 st = p.xz*0.82;
		vec2 inset = abs(fract(st+0.5)-0.5);
		vec2 gap = smoothstep(vec2(0.005),0.02+fwidth(st)*0.55,inset);
		float grit = hd_course==6 ? track_grain(st*0.48,4) : 0.0;
		return base*(0.72+0.23*min(gap.x,gap.y)+0.09*river_noise(floor(st))+grit);
	}
	// Keep the window pattern and luminous shop lettering at their atlas
	// positions. Reflections on the dark glazing move with the camera.
	if ((tile>=24 && tile<=27) || (tile>=40 && tile<=43) || (tile>=69 && tile<=71) ||
			(tile>=101 && tile<=103) || (tile>=116 && tile<=119) || (tile>=208 && tile<=211) ||
			(tile>=224 && tile<=227) || tile==84 || tile==88 || tile==164) {
		vec3 n = normalize(cross(dFdx(world),dFdy(world)));
		vec3 reflection = reflect(-normalize(eye),n);
		float sky = smoothstep(-0.88,0.58,reflection.y+0.12*sin(12.0*reflection.x));
		vec3 tint = mix(vec3(0.06,0.13,0.21),vec3(0.55,0.74,0.88),sky);
		float glass = smoothstep(0.19,0.67,textureLod(atlas,uv,0.0).r);
		if (night) {
			return base+tint*(0.18*(1.0-glass));
		}
		return mix(base,tint,0.62*glass);
	}
	return base;
}
