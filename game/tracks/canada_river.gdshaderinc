// The original water advances four frames per tile. Keep the banks and
// stones from those frames, but move the current continuously in map space.
uniform float river_sign = 1.0;

float river_noise(vec2 p) {
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	vec4 q = floor(p).xxyy+vec4(0.0,1.0,0.0,1.0);
	q = fract(q*vec4(0.1031,0.1031,0.11369,0.11369));
	vec4 a = q.xyyx+q.zzww;
	vec4 h = fract(a*(a+33.33)*(q.xyyx*7.0+q.zzww*11.0+3.0));
	return mix(mix(h.x,h.y,f.x),mix(h.w,h.z,f.x),f.y);
}

// Board coordinates agree with the chamfers on the deck mesh.
vec3 canadian_board(vec3 base, vec2 st, vec3 point) {
	vec2 local = (st-0.03)/0.94;
	float plank = local.x*16.0;
	float u = fract(plank);
	float k = floor(plank);
	float grain = river_noise(vec2(local.y*8.0,plank*7.0));
	float fibre = sin(92.0*u+12.0*grain+3.2*sin(local.y*19.0+k));
	float fine = 1.0-smoothstep(0.03,0.17,fwidth(plank));
	float variation = river_noise(vec2(k,round(point.y)));
	vec3 wood = mix(base,vec3(0.51,0.31,0.18),0.50);
	wood *= 0.72+0.29*variation+0.24*grain+0.07*fibre*fine;
	wood *= 0.44+0.56*smoothstep(0.0,0.09,min(u,1.0-u));
	// Recessed iron fasteners with a dark rim and a glint on one side.
	vec2 delta = vec2((u-0.5)*0.65,(min(local.y,1.0-local.y)-0.055)*9.0);
	float r = length(delta);
	float edge = clamp(fwidth(r),0.006,0.05);
	float pin = 1.0-smoothstep(0.049-edge,0.049+edge,r);
	vec3 iron = vec3(0.12,0.105,0.089)+vec3(0.38,0.36,0.34)*(1.0-smoothstep(0.0,0.040,length(delta+0.012)));
	return mix(wood,iron,pin);
}

vec3 canadian_river(vec3 base, vec2 st, vec3 point, vec3 eye, float seconds) {
	vec2 tile = floor(st*16.0);
	int id = int(tile.y)*16+int(tile.x);
	vec2 local = fract(st*16.0);
	point.x *= river_sign;
	if (id==1 || (id==19 && point.y>3.0 && point.x>15.0 && point.x<75.0)) {
		return canadian_board(base,local,point);
	}
	if (id==28 || id==113) {
		// Darken only the blue-green water inside the muddy outline.
		float wet = smoothstep(0.015,0.09,base.b-base.r);
		float ripple = river_noise(point.xz*vec2(1.7,4.0)+vec2(0.0,seconds*1.6));
		return mix(base,vec3(0.099,0.20,0.22)+vec3(0.30,0.42,0.49)*pow(ripple,3.0),wet);
	}
	bool fall = id==29 || id==47 || id==60 || id==61;
	bool pool = id==30 || id==62 || id==63 || id==64;
	bool stream = id==31 || id==44 || id==45 || id==46 || id==65 || id==66 || id==67
			|| (id>=80 && id<=83) || (id>=96 && id<=99) || id==112;
	if (!fall && !pool && !stream) { return base; }
	vec2 p = point.xz;
	if (fall) {
		// The curtain narrows towards the pool. Use a single accelerating
		// phase all the way down, across the join of the two drop panels.
		float drop = max(0.0,6.6-point.y);
		float x = local.y*12.0;
		float y = sqrt(1.3+drop)*4.0-seconds*6.1;
		float band = river_noise(vec2(x*1.7,y*0.42));
		float strand = river_noise(vec2(7.7*x+0.85*band,y*1.3));
		float mist = smoothstep(7.5,11.5,drop);
		float white = smoothstep(0.14,0.88,0.43*strand+0.57*band+mist*0.18);
		vec3 curtain = mix(vec3(0.16,0.42,0.47),vec3(0.94,1.0,0.98),white);
		// Short-lived froth where each falling strand hits the pool.
		float spray = river_noise(p*3.9-vec2(-1.6,4.0)*seconds+strand);
		float churn = smoothstep(0.64,0.8,local.x)*mist;
		curtain = mix(curtain,mix(vec3(0.33,0.60,0.64),vec3(0.96,1.0,0.97),smoothstep(0.1,0.73,spray)),churn);
		return mix(base,curtain,smoothstep(0.04,0.10,min(local.y,1.0-local.y)));
	}
	// Both channels curve. Move the sampling field along the bends,
	// with a separate current heading south from the falls.
	vec2 flow = normalize(vec2(-1.0,0.9*max(0.0,smoothstep(-60.0,25.0,p.x))+2.4*smoothstep(83.0,108.0,-p.x)));
	if (p.x< -170.0) {
		flow = normalize(vec2(-1.0+0.9*smoothstep(40.0,110.0,-p.y),-0.58));
	} else if (point.y>0.0 || pool || id==31 || id==65 || id==66 || id==67) {
		flow = point.y>0.0 ? vec2(0.28,0.96) : vec2(-0.45,0.89);
	}
	// Crossfade two advected layers so distortion never stretches a bend.
	float phase = fract(seconds*0.43);
	vec2 a = p-flow*phase*4.5;
	vec2 b = p-flow*fract(phase+0.5)*4.5;
	float blend = abs(2.0*phase-1.0);
	float swell = mix(river_noise(a*0.74),river_noise(b*0.74),blend);
	float wave = mix(river_noise(a*2.35+swell*1.6),river_noise(b*2.35+swell*1.6),blend);
	float crest = mix(river_noise(a*6.2+wave),river_noise(b*6.2+wave),blend);
	float light = dot(base,vec3(0.24,0.55,0.21));
	float boil = 1.0-smoothstep(0.0,7.0,abs(p.y-160.0-0.46*(p.x+42.0)));
	float foam = smoothstep(0.58,0.82,swell*0.33+wave*0.38+crest*0.29+0.13*(light-0.5)+(pool ? 0.26*boil : 0.0));
	float sky = pow(1.0-clamp(normalize(eye).y,0.0,1.0),3.0);
	vec3 water = mix(vec3(0.050,0.23,0.27),vec3(0.33,0.63,0.64),0.7*swell+0.3*light);
	water += vec3(0.12,0.15,0.16)*wave+vec3(0.20,0.23,0.29)*sky;
	water = mix(water,vec3(0.91,0.97,0.95),foam);
	float bank = min(local.y,1.0-local.y)+0.034*(wave-0.5);
	float wet = smoothstep(0.088,0.16,bank);
	wet = max(wet,smoothstep(-0.06,0.04,base.b-base.r)*smoothstep(0.12,0.42,light));
	water += vec3(0.41,0.41,0.34)*smoothstep(0.75,0.97,crest+wave*0.10);
	return mix(base,water,0.95*wet);
}
