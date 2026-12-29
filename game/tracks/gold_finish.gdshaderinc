uniform sampler2D sun_map : filter_nearest, repeat_disable;
uniform vec3 sun_projection = vec3(0.0);
uniform int stone_count = 0;
uniform vec4 stone_shadows[13];

float stone_shade(vec3 p) {
	float shadow = 0.0;
	for (int i=0; i<stone_count; i++) {
		vec4 stone = stone_shadows[i];
		float y = stone.y-p.y;
		if (y < -0.3 || y > stone.w*1.65) { continue; }
		vec2 delta = (p.xz-stone.xz)/stone.w;
		vec2 ray = delta-sun_projection.xy*max(0.0,y)/stone.w;
		float contact = 1.0-smoothstep(0.22,1.35,dot(delta,delta));
		float cast = 1.0-smoothstep(0.55,1.35,dot(ray,ray));
		shadow = max(shadow,(0.65*cast+0.65*contact)*(1.0-smoothstep(0.48,1.65,y/stone.w)));
	}
	return shadow;
}

float occluded(ivec2 cell, float h) {
	vec2 depth = texelFetch(sun_map,cell,0).rg;
	return smoothstep(0.42,1.35,dot(depth,vec2(255.0,1.0))-h);
}

// Filter visibility after the depth comparison. Blending the packed heights
// would give the two roads at a bridge crossing a fictitious intermediate height.
// Combine a 1:2:1 soft edge with bilinear interpolation along each axis.
vec4 island_weights(float t) {
	return vec4(1.0-t,2.0-t,1.0+t,t)*0.25;
}

float island_row(ivec2 k, float h, vec4 weights) {
	return dot(weights,vec4(occluded(k-ivec2(1,0),h),occluded(k,h),
			occluded(k+ivec2(1,0),h),occluded(k+ivec2(2,0),h)));
}

float canyon_shade(vec3 p) {
	float h = (p.y-elevation.y)/max(elevation.x,0.01);
	vec2 uv = (p.xz+sun_projection.xy*h)*sun_projection.z+0.5;
	if (max(abs(uv.x-0.5),abs(uv.y-0.5))>0.499) { return 0.0; }
	vec2 pixel = uv*vec2(textureSize(sun_map,0))-0.5;
	ivec2 k = ivec2(floor(pixel));
	vec2 f = fract(pixel);
	// Match the wider height range for summits and tall buildings.
	h = (rainforest || iceland || tokyo) ? h*1.8+128.0 : h*3.0+(island_wind || alpine ? 144.0 : 72.0);
	if (island_wind || rainforest || alpine || iceland || tokyo) {
		vec4 wx = island_weights(f.x);
		return dot(island_weights(f.y),vec4(island_row(k-ivec2(0,1),h,wx),island_row(k,h,wx),
				island_row(k+ivec2(0,1),h,wx),island_row(k+ivec2(0,2),h,wx)));
	}
	return mix(mix(occluded(k,h),occluded(k+ivec2(1,0),h),f.x),
			mix(occluded(k+ivec2(0,1),h),occluded(k+ivec2(1,1),h),f.x),f.y);
}

// Gold Rush. Sample the sediment in metres at the original elevation.
// Neither a camera pitch nor an atlas seam should move the bedding planes.
vec3 sandstone(vec3 base, vec3 point, vec3 n, float soil) {
	float sun = max(0.0,dot(n,vec3(-0.46,0.82,-0.33)));
	float deposit = river_noise(point.xz*0.16+point.y*0.056);
	// A shallow dip and wind erosion break up the horizontal bands.
	float h = 2.13*point.y+0.058*point.x-0.032*point.z+0.83*deposit;
	float layer = river_noise(vec2(h*1.35,0.041*(point.x+point.z)));
	float fine = river_noise(vec2(h*6.6,0.26*(point.x-point.z)));
	float crust = smoothstep(0.49,0.80,0.80*layer+0.20*fine);
	float grit = 0.0;
	if (hd_course==1) {
		vec3 q = point*vec3(0.165,0.35,0.165);
		vec3 w = n*n;
		grit = dot(w,vec3(track_grain(q.zy,1),track_grain(q.xz,0),track_grain(q.xy,1)));
	}
	vec3 rock = mix(vec3(0.40,0.191,0.116),vec3(0.83,0.556,0.328),crust);
	rock *= 0.72+0.28*deposit+0.23*fine;
	// Sand gathers on shelves and in the wide washes between the bluffs.
	float shelf = smoothstep(0.61,0.96,n.y+0.27*(deposit-0.5));
	vec3 sand = mix(vec3(0.48,0.297,0.168),vec3(0.82,0.618,0.374),deposit);
	float dust = soil>0.25 ? 0.72+0.28*shelf : 0.52*shelf;
	vec3 ground = mix(rock,sand,dust);
	// Retain the original pockets of scrub and iron staining, but suppress
	// stretched texels on the faces of the gorge.
	ground = mix(ground,base,0.37);
	ground += (0.13+ground)*grit*1.58;
	return clamp(ground*(0.62+0.10*n.y+0.43*sun),0.0,1.0);
}

// One continuous strip of grit on either side of the road / rock seam.
vec3 foot_sand(vec2 p) {
	float earth = 0.60*river_noise(p*0.68)+0.40*river_noise(p*2.7);
	vec3 sand = mix(vec3(0.47,0.22,0.06),vec3(0.91,0.64,0.33),earth);
	if (hd_course==1) {
		float grit = track_grain(p*0.215,0)+0.43*track_grain(vec2(-p.y,p.x)*0.084+0.3,4);
		sand += (0.13+sand)*grit;
	}
	return sand;
}

// Tile 255 contains the original rust-coloured rock. Mirror within the
// tile and sample in local space so the grain turns with a loose stone.
vec3 gold_boulder(vec3 p, vec3 normal, float edge) {
	vec3 k = abs(fract(0.13*p)*2.0-1.0);
	vec3 st = (15.02+0.96*k)/16.0;
	vec3 base = 0.5*textureLod(atlas,st.xy,0.0).rgb+0.5*textureLod(atlas,st.zy,0.0).rgb;
	vec3 stone = sandstone(base,p*vec3(1.0,0.47,1.0),normal,0.0);
	if (edge>=1.0) { return stone; }
	float cleft = river_noise(world.xz*1.72);
	return mix(foot_sand(world.xz),stone,smoothstep(0.02,0.46+0.47*cleft,edge));
}

vec3 gold_finish(vec3 base, vec2 st, vec2 surface, vec3 p, vec4 slope) {
	vec3 n = normalize(cross(dFdx(world),dFdy(world)));
	int tile = int(floor(st.y*16.0))*16+int(floor(st.x*16.0));
	if (surface.x>2.1) {
		// The town paving, railway and painted lane markings share the
		// dirt contact type. Only tint the warm pixels of the sandy track.
		float sand = smoothstep(0.04,0.24,base.r-base.b);
		float dust = river_noise(p.xz*0.34);
		vec3 clay = mix(vec3(0.54,0.31,0.17),vec3(0.82,0.603,0.37),dust);
		vec3 road = mix(base,clay,0.20*sand);
		if (slope.r<0.24) {
			road = mix(foot_sand(p.xz),road,smoothstep(0.0,0.24,slope.r));
		}
		return road*(1.0-vec3(0.41,0.35,0.24)*stone_shade(p));
	}
	if (slope.a<0.75) {
		vec3 axis = 2.0*slope.rgb-1.0;
		axis.y /= max(0.01,elevation.x);
		if (dot(axis,n)<0.0) { n = -n; }
		return sandstone(base,p,normalize(axis+0.27*n),slope.a);
	}
	if (tile==178 || tile==179) {
		vec2 k = p.xz*vec2(0.64,2.1);
		float w = river_noise(k+vec2(0.36,0.88)*wind_time);
		float ripple = river_noise(k*2.7+vec2(w,-0.8*wind_time));
		return mix(base,vec3(0.08,0.39,0.41),0.18+0.32*w)+vec3(0.40,0.50,0.51)*smoothstep(0.83,1.0,ripple);
	}
	// Narrow wood grain follows the wall. The roof sheet has overlapping
	// weathered courses, shaded by the lip of each preceding course.
	float sun = max(0.0,dot(n,vec3(-0.46,0.82,-0.33)));
	if (n.y>0.58 && (tile==77 || tile==78 || tile==91 || tile==93 || tile==106 || tile==121)) {
		vec2 row = fract(st*16.0)*vec2(18.0,22.0);
		row.x += 0.5*mod(floor(row.y),2.0);
		float wear = river_noise(floor(row));
		vec2 seam = smoothstep(vec2(0.0),vec2(0.10,0.21),fract(row));
		float fade = 1.0-smoothstep(0.14,0.67,fwidth(row.y));
		return base*(0.89+0.19*sun+fade*(0.22*wear-0.20*(1.0-seam.x)-0.25*(1.0-seam.y)));
	}
	if ((tile>=68 && tile<=95) || (tile>=98 && tile<=107) || (tile>=112 && tile<=123) || tile==161) {
		float grain = 0.0;
		if (hd_course==1) {
			vec2 plank = vec2(dot(p.xz,normalize(n.zx*vec2(-1.0,1.0)+vec2(0.001))),2.1*p.y);
			grain = track_grain(plank*vec2(0.21,0.40),3);
		}
		return clamp((base+grain*(base+0.08))*(0.81+0.33*sun),0.0,1.0);
	}
	return base;
}
