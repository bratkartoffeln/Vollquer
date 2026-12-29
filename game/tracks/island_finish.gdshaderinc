// One-based indices into the compact sheet drawn by IslandFacades.
uniform int island_slots[176];
uniform sampler2D island_walls : source_color, filter_linear_mipmap, repeat_disable;

vec3 island_wall(int slot, vec2 uv, vec3 point, vec3 eye) {
	vec2 local = fract(uv*16.0);
	vec2 sheet = vec2(textureSize(island_walls,0))/256.0;
	vec2 cell = vec2(float(slot%8),float(slot/8));
	vec2 pixel = uv*4096.0;
	float lod = clamp(log2(max(1.0,max(length(dFdx(pixel)),length(dFdy(pixel)))))-0.35,0.0,5.0);
	float pad = exp2(ceil(lod))*0.5/256.0;
	vec2 st = (cell+clamp(local,vec2(pad),vec2(1.0-pad)))/sheet;
	vec3 paint = textureLod(island_walls,st,lod).rgb;
	vec3 normal = normalize(cross(dFdx(point),dFdy(point)));
	// Keep the grain on the building when elevation changes over a crest.
	vec2 metres = vec2(dot(point.xz,vec2(0.82*river_sign,0.57)),map_y*2.14+0.41*point.z);
	float patina = river_noise(metres*2.7)-0.5;
	float grain = hd_course==2 ? track_grain(metres*0.49,4) : 0.0;
	paint *= 0.97+0.17*patina+grain;
	if (!night) {
		// The same glazing that transmits light at night reflects the sky
		// as the car passes. Sashes, shutters and brick stay matte.
		float glass = textureLod(window_mask,uv,max(0.0,lod-1.0)).r;
		vec3 ray = reflect(-normalize(eye),normal);
		float sun = pow(max(dot(ray,normalize(vec3(-0.49,0.76,-0.43))),0.0),48.0);
		float sky = smoothstep(-0.87,-0.08,ray.y);
		float shimmer = river_noise(ray.xz*4.0+point.xz*0.026);
		paint += glass*(vec3(0.17,0.37,0.43)*(0.20+0.40*sky+0.38*shimmer)+vec3(0.6*sun));
	}
	return paint;
}

// The rib travels with the frond, including at the split ends. Filter
// the finer parallel veins before they turn into alternating bright pixels.
vec3 palm_leaf(vec3 base, vec2 st, vec2 tag) {
	if (tag.y>=0.0 || st.x<1.0) { return base; }
	float rib = 1.0-smoothstep(0.0,0.12+fwidth(st.y),abs(st.y));
	float vein = st.x-0.18*abs(st.y);
	float light = sin(vein*132.0)*0.13*(1.0-smoothstep(0.006,0.034,fwidth(vein)));
	return base*(0.96+light+0.07*st.y)+vec3(0.17,0.15,0.035)*rib;
}

// The original sea uses a flat deep bed and a sloping shelf, rising
// 6.22 units to the beach. Use it as a depth field, not a tiled normal map.
vec3 island_sea(vec2 p, float depth, vec3 eye) {
	float t = wind_time;
	vec2 wind = vec2(0.82,0.57);
	vec2 q = vec2(dot(p,wind),dot(p,vec2(-wind.y,wind.x)));
	float reef = river_noise(p*0.094);
	float swell = river_noise(q*vec2(0.51,0.23)-vec2(t*0.55,0.0));
	float chop = river_noise(q*vec2(1.94,0.79)+vec2(-t*1.17,swell));
	float ripple = river_noise(q.yx*vec2(1.65,4.2)+vec2(t*0.72,t*0.63+chop));
	float shoal = 1.0-smoothstep(0.03,1.08,depth+0.19*(reef-0.5));
	vec3 deep = mix(vec3(0.016,0.237,0.341),vec3(0.018,0.435,0.52),reef);
	vec3 water = mix(deep,vec3(0.095,0.737,0.716),shoal);
	float surf = depth+0.058*(chop-0.5)+0.089*(swell-0.5);
	float sand = 1.0-smoothstep(0.012,0.185,surf);
	water = mix(water,vec3(0.84,0.773,0.614),sand);
	water *= 0.81+0.21*swell+0.16*chop+0.09*ripple;
	// Broken bands of surf advance towards the shore. Only the finest
	// capillary waves catch a sharp, view-dependent reflection.
	float crest = abs(surf-0.116-0.039*sin(1.81*t+reef*8.0));
	float foam = (1.0-smoothstep(0.004,0.051,crest))*smoothstep(0.22,0.92,ripple+chop*0.45);
	foam += 0.5*smoothstep(0.63,0.89,0.61*chop+0.39*ripple)*(1.0-smoothstep(0.17,0.37,surf));
	vec3 n = normalize(vec3(0.61*(chop-0.5),1.0,0.54*(ripple-0.5)));
	vec3 half_ray = normalize(normalize(eye)+vec3(-0.49,0.76,-0.43));
	float gleam = pow(max(0.0,dot(n,half_ray)),106.0);
	water += vec3(0.66,0.76,0.77)*(0.47*gleam+0.31*smoothstep(0.74,0.94,0.62*ripple+0.38*chop));
	return mix(water,vec3(0.92,0.98,0.96),clamp(foam,0.0,0.92));
}

vec3 island_finish(vec3 base, vec2 uv, vec2 surface, vec3 p, vec4 slope, vec3 eye) {
	ivec2 cell = ivec2(floor(uv*16.0));
	int tile = cell.y*16+cell.x;
	vec3 face = normalize(cross(dFdx(world),dFdy(world)));
	p.x *= river_sign;
	eye.x *= river_sign;
	// The extra sea under the shore and at the horizon has no depth data.
	bool seabed = (tile>=88 && tile<=91) || (tile>=104 && tile<=107);
	if ((slope.a>0.95 && slope.a<0.98) || seabed) {
		// Horizon vertices already carry deep water. Interpolate through
		// their joins with the beach instead of cutting the surf at a height.
		float depth = slope.a>0.98 ? 1.0 : slope.b;
		return island_sea(p.xz,depth,eye);
	}
	// The ford and the rocks beside it contain shallow pools painted
	// into a larger tile. Preserve their outlines and the road markings.
	if (tile==6 || tile==7 || tile==20 || tile==21 || (tile>=208 && tile<=211) || (tile>=224 && tile<=227)) {
		float wet = smoothstep(0.027,0.16,min(base.b,base.g)-base.r);
		vec3 pool = island_sea(p.xz,0.37,eye);
		vec3 rock = mix(base,vec3(0.39,0.323,0.24),0.38);
		rock = mix(rock,vec3(0.21,0.35,0.085),smoothstep(0.014,0.14,base.g-base.r));
		return mix(rock,pool*(0.65+0.52*base.g),wet);
	}
	if ((tile>=45 && tile<=47) || tile==60) {
		float grass = smoothstep(0.012,0.095,base.g-max(base.r,base.b));
		float grain = hd_course==2 ? track_grain(p.xz*0.33,2) : 0.0;
		float soil = river_noise(p.xz*0.72);
		vec3 turf = vec3(0.208,0.35,0.075)*(0.72+soil*0.48+grain*1.5);
		return mix(base,turf,0.83*grass);
	}
	if (surface.x>2.1) {
		float paint = smoothstep(0.42,0.74,base.g);
		vec3 tar = base*0.6+vec3(0.145,0.149,0.153);
		return mix(tar,base,paint);
	}
	if (tile==65 || tile==117 || tile==140 || tile==141 || tile==190 || tile==191) {
		float dust = river_noise(p.xz*0.62);
		float grain = hd_course==2 ? track_grain(p.xz*0.24,4) : 0.0;
		vec3 sand = vec3(0.892,0.796,0.625)*(0.94+0.12*dust+grain);
		float wet = 1.0-smoothstep(-39.45,-38.81,p.y+dust*0.21);
		return mix(base,sand*(1.0-0.18*wet),0.84*smoothstep(0.35,0.64,base.g));
	}
	if (slope.a>0.76 && slope.a<0.95) {
		vec3 axis = 2.0*slope.rgb-1.0;
		axis.y /= max(0.01,elevation.x);
		if (dot(axis,face)<0.0) { face = -face; }
		vec3 n = normalize(axis+0.21*face);
		n.x *= river_sign;
		float sun = max(0.0,dot(n,vec3(-0.49,0.76,-0.43)));
		float scrub = river_noise(p.xz*0.36+p.y*0.21);
		// The back of the headland has no painted UV layout. Continue
		// the rock strata across its triangles in island coordinates.
		bool headland = slope.a>0.82 && slope.a<0.86;
		if (headland) {
			float outcrop = river_noise(p.xz*0.14+scrub*0.43);
			float lichen = smoothstep(0.54,0.74,0.58*outcrop+0.42*scrub)*smoothstep(-39.0,-37.4,p.y);
			base = mix(vec3(0.43,0.37,0.29)*(0.65+0.68*outcrop),vec3(0.21,0.35,0.09),lichen);
		}
		float grain = 0.0;
		float grass = smoothstep(0.014,0.11,base.g-max(base.r,base.b));
		if (hd_course==2) {
			vec3 q = p*vec3(0.24,0.43,0.24);
			grain = dot(n*n,vec3(track_grain(q.zy,1),track_grain(q.xz,grass>0.5 ? 2 : 0),track_grain(q.xy,1)));
		}
		float luma = dot(base,vec3(0.3,0.5,0.2));
		vec3 coast;
		if (slope.a>0.86) {
			coast = mix(base,vec3(0.89,0.799,0.642),0.52*smoothstep(0.32,0.72,luma));
		} else {
			float layer = river_noise(vec2(dot(p.xz,vec2(0.47,0.38)),p.y*2.9+scrub));
			vec3 stone = vec3(0.554,0.478,0.376)*(0.57+0.67*layer+0.31*scrub);
			coast = mix(base,stone,0.45);
		}
		coast = mix(coast,vec3(0.24,0.435,0.121)*(0.52+scrub),0.82*grass);
		float wet = 1.0-smoothstep(-39.52,-38.81,p.y+scrub*0.21);
		coast *= (0.76+0.36*sun)*(1.0-0.20*wet);
		return clamp(coast+(coast+0.15)*grain,0.0,1.0);
	}
	return base;
}
