uniform sampler2D sun_map : filter_nearest, repeat_disable;
uniform vec3 sun_projection = vec3(0.0);

float occluded(ivec2 cell, float h) {
	vec2 depth = texelFetch(sun_map,cell,0).rg;
	return smoothstep(0.42,1.35,dot(depth,vec2(255.0,1.0))-h);
}

// Interpolate the four binary comparisons rather than the stored heights.
// In particular, two roads at a crossing must never share a shadow height.
float canyon_shade(vec3 p) {
	float h = (p.y-elevation.y)/max(elevation.x,0.01);
	vec2 uv = (p.xz+sun_projection.xy*h)*sun_projection.z+0.5;
	if (max(abs(uv.x-0.5),abs(uv.y-0.5))>0.499) { return 0.0; }
	vec2 pixel = uv*vec2(textureSize(sun_map,0))-0.5;
	ivec2 k = ivec2(floor(pixel));
	vec2 f = fract(pixel);
	h = h*3.0+72.0;
	return mix(mix(occluded(k,h),occluded(k+ivec2(1,0),h),f.x),
			mix(occluded(k+ivec2(0,1),h),occluded(k+ivec2(1,1),h),f.x),f.y);
}

// Gold Rush. Sample the sediment in metres at the original elevation.
// Neither a camera pitch nor an atlas seam should move the bedding planes.
vec3 sandstone(vec3 base, vec3 point, vec3 normal, vec4 slope) {
	vec3 axis = 2.0*slope.rgb-1.0;
	axis.y /= max(0.01,elevation.x);
	if (dot(axis,normal)<0.0) { normal = -normal; }
	vec3 n = normalize(axis+0.27*normal);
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
	float dust = slope.a>0.25 ? 0.72+0.28*shelf : 0.52*shelf;
	vec3 ground = mix(rock,sand,dust);
	// Retain the original pockets of scrub and iron staining, but suppress
	// stretched texels on the faces of the gorge.
	ground = mix(ground,base,0.37);
	ground += (0.13+ground)*grit*1.58;
	return clamp(ground*(0.62+0.10*n.y+0.43*sun),0.0,1.0);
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
		return mix(base,clay,0.20*sand);
	}
	if (slope.a<0.75) { return sandstone(base,p,n,slope); }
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
