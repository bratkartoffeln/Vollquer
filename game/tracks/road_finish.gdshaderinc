// Sample real-world distances, independent of the stretched 64 px UV cells.
// Mirror alternate repeats inside one cell of the material sheet. The explicit
// LOD preserves the small stones up close and filters them at the next bend.
float track_grain(vec2 pos, int kind) {
	vec2 cell = vec2(float(kind%3),float(kind/3));
	vec2 local = abs(fract(pos*0.5)*2.0-1.0);
	float footprint = 240.0*max(length(dFdx(pos)),length(dFdy(pos)));
	float lod = clamp(log2(max(footprint,1.0))-0.4,0.0,4.0);
	vec2 uv = (cell+0.04+0.92*local)/3.0;
	return textureLod(materials,uv,lod).r-textureLod(materials,uv,4.0).r;
}

// The same strata run through adjacent rock and soil tiles. Use the
// unprojected height to keep the surface fixed when the camera pitches.
vec3 hillside(vec3 rgb, vec3 p, vec3 face, vec4 slope) {
	vec3 axis = slope.rgb*2.0-1.0;
	axis.y /= max(0.01,elevation.x);
	if (dot(axis,face)<0.0) { face = -face; }
	vec3 n = normalize(axis+0.16*face);
	p.x *= river_sign;
	n.x *= river_sign;
	vec3 w = n*n;
	float sun = max(0.0,dot(n,vec3(-0.49,0.76,-0.43)));
	float broad = river_noise(p.xz*0.205+p.y*0.087);
	float strata = p.y*1.65+0.085*p.x+0.11*p.z+1.15*broad;
	float bed = river_noise(vec2((p.x+p.z)*0.20,strata));
	float speckle = river_noise(p.xz*0.76+vec2(p.y*0.7,bed));
	float moss = smoothstep(0.012,0.117,rgb.g-max(rgb.r,rgb.b));
	float green = smoothstep(0.79,1.17,0.62*broad+0.25*speckle+0.50*n.y);
	green = max(0.70*moss,green);
	float turf = 0.0;
	float grain = 0.0;
	if (hd_course==0) {
		vec3 q = p*vec3(0.158,0.36,0.158);
		grain = dot(w,vec3(track_grain(q.zy,1),track_grain(q.xz,1),track_grain(q.xy,1)));
		turf = track_grain(p.xz*0.165+vec2(0.19,-0.13)*p.y,2);
		turf = mix(grain,turf,smoothstep(0.3,0.8,abs(n.y)));
	}
	vec3 grass = mix(vec3(0.081,0.148,0.042),vec3(0.29,0.35,0.125),0.66*broad+0.34*speckle);
	if (slope.a>0.25) {
		return clamp(mix(rgb,grass,0.34)*(0.77+0.34*sun)+(0.10+rgb)*turf,0.0,1.0);
	}
	float light = dot(rgb,vec3(0.32,0.55,0.13));
	vec3 granite = mix(vec3(0.22,0.215,0.21),vec3(0.59,0.56,0.47),bed);
	granite *= 0.75+0.35*speckle+0.25*broad;
	vec3 rock = mix(mix(rgb,vec3(light),0.33),granite,0.52);
	rock *= 0.74+0.26*smoothstep(0.035,0.34,bed);
	rock += (0.07+rock)*grain*1.60;
	vec3 ground = mix(rock,grass+(0.10+grass)*turf,green);
	return clamp(ground*(0.74+0.17*n.y+0.30*sun),0.0,1.0);
}

vec3 road_finish(vec3 rgb, vec2 st, vec2 surface, vec3 point, vec4 slope) {
	vec3 n = normalize(cross(dFdx(world),dFdy(world)));
	// A continuous metric grain keeps the asphalt together across seams.
	int tile = int(floor(st.y*16.0))*16+int(floor(st.x*16.0));
	if (surface.x>2.1) {
		int kind = int(round((surface.x-2.2)/0.03));
		if (kind==6 || (canada && (tile==1 || tile==19))) { return rgb; }
		float green = smoothstep(0.0,0.15,rgb.g-max(rgb.r,rgb.b));
		bool ice = kind==4 || kind==9;
		bool soil = kind==1 || kind==2 || kind==7;
		vec2 p = point.xz;
		float broad = river_noise(p*0.47);
		float loose = river_noise(p*2.7+vec2(broad));
		float grit = 0.0;
		if (hd_course>=0) {
			float span = ice ? 0.11 : (soil ? 0.215 : 0.31);
			grit = track_grain(p*span,ice ? 5 : 0);
			grit += 0.43*track_grain(vec2(-p.y,p.x)*0.084+0.3,ice ? 5 : 4);
		}
		float lateral = abs(surface.y)+0.23*(broad-0.5);
		float wear = 1.0-smoothstep(0.05,0.58,abs(lateral-0.77));
		wear += 0.52*(1.0-smoothstep(0.2,0.93,abs(lateral-2.85)));
		float fine = 1.0-smoothstep(0.17,0.65,fwidth(lateral));
		float tracks = fine*wear*(0.6+0.4*loose);
		float scattered = (0.32*loose+0.68*broad)-0.5;
		// The shallow islands inside the Canadian ford are drivable.
		// Blend wet earth into the moss without moving the landing area.
		if (canada && tile>=57 && tile<=59) {
			vec3 bank = mix(vec3(0.30,0.235,0.175),vec3(0.15,0.24,0.065),
					smoothstep(0.34,0.64,broad+0.23*green));
			return clamp(mix(rgb,bank,0.56)*(0.88+0.16*loose)+(0.09+bank)*grit,0.0,1.0);
		}
		vec3 finish = rgb;
		if (soil) {
			finish *= vec3(1.03,1.0,0.96);
			finish *= 1.0+0.25*scattered-(kind==2 ? 0.19 : 0.105)*tracks;
		} else if (ice) {
			finish *= 1.0+0.1*scattered;
			finish = mix(finish,vec3(0.37,0.53,0.67),0.19*tracks);
		} else if (kind==0) {
			// Leave paint, lane markings and railway crossings legible.
			float dark = 1.0-smoothstep(0.52,0.80,max(rgb.r,max(rgb.g,rgb.b)));
			vec3 asphalt = rgb*vec3(0.90,0.94,1.02);
			if (canada && tile!=36) {
				// Bring adjacent faded asphalt tiles towards the same grey.
				float mid = smoothstep(0.13,0.30,rgb.g);
				asphalt = mix(asphalt,vec3(0.38,0.36,0.33),0.50*mid);
			}
			finish = mix(rgb,asphalt,dark);
			finish *= 1.0+dark*(0.15*scattered-0.08*tracks);
		}
		finish += (0.13+finish)*grit*(ice ? 0.41 : 0.94);
		return clamp(mix(finish,rgb,green),0.0,1.0);
	}
	if (canada && slope.a<0.75) { return hillside(rgb,point,n,slope); }
	if (hd_course!=0) { return rgb; }
	// Canada. Match the meadow, cut corn, stone and timber to the actual
	// surface. Only relief detail is layered on the original building art.
	bool wheat = (tile>=213 && tile<=215) || tile==217 || tile==230 || tile==231 || tile==254;
	bool meadow = tile==216 || tile==218 || tile==219 || tile==233 || tile==244 || tile==245;
	bool rock = (tile>=140 && tile<=143) || (tile>=156 && tile<=159)
			|| (tile>=172 && tile<=175) || (tile>=187 && tile<=195)
			|| (tile>=208 && tile<=211) || (tile>=224 && tile<=228)
			|| tile==236 || (tile>=240 && tile<=242) || tile==247;
	bool siding = (tile>=93 && tile<=95) || (tile>=108 && tile<=111)
			|| tile==125 || tile==126 || tile==128 || tile==130 || tile==131
			|| (tile>=147 && tile<=151) || (tile>=153 && tile<=155)
			|| (tile>=160 && tile<=163) || tile==168 || tile==169 || (tile>=177 && tile<=179);
	float light = max(0.0,dot(n,vec3(-0.49,0.76,-0.43)));
	if (rock) {
		// Blend projections at ledges to avoid streaks on vertical faces.
		vec3 q = point*vec3(0.138,0.38,0.138);
		vec3 w = n*n;
		float grain = dot(w,vec3(track_grain(q.zy,1),track_grain(q.xz,1),track_grain(q.xy,1)));
		float moss = smoothstep(0.0,0.11,rgb.g-rgb.r);
		vec3 stone = mix(rgb,vec3(dot(rgb,vec3(0.32,0.55,0.13))),0.22*(1.0-moss));
		stone *= 0.78+0.30*light;
		return clamp(stone+(0.10+stone)*grain*1.48,0.0,1.0);
	}
	if (wheat || meadow) {
		vec2 p = point.xz;
		float g = track_grain(p*0.15,2);
		float tint = river_noise(p*0.24)-0.5;
		vec3 stem = wheat ? mix(rgb,vec3(0.80,0.56,0.17),0.24) : rgb*vec3(1.1,1.08,1.1);
		return clamp(stem*(0.85+0.18*light+tint*0.22)+(0.13+stem)*g*1.26,0.0,1.0);
	}
	if (siding) {
		vec2 plank = vec2(point.x+point.z,point.y*2.1);
		float fibre = track_grain(plank*0.29,3);
		float trim = 1.0-smoothstep(0.47,0.91,min(rgb.r,rgb.g));
		return clamp(rgb*(0.92+0.15*light)+(0.09+rgb)*fibre*trim,0.0,1.0);
	}
	return rgb;
}
