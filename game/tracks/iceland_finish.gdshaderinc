// Cape Thor. Work in metres on the unmirrored island. The glacier and
// the harbour share the same cold light, but only the pass is snowy.
// The three tidal basins are at different map heights. Include the
// matching bottom edges of the quay and cliffs so no daylight shows.
float iceland_swell(vec3 p, vec2 offset, bool floe) {
	vec2 xz = p.xz*vec2(river_sign,1.0)-offset;
	float level;
	if (xz.x> -20.0 && xz.x<95.0 && xz.y>93.0 && xz.y<255.0) {
		level = -15.66;
	} else if (xz.x< -133.0 && xz.y>146.0) {
		level = -19.58;
	} else if (xz.x< -95.0 && xz.y<2.0) {
		level = -29.23;
	} else {
		return 0.0;
	}
	float depth = abs(p.y-level);
	if (!floe && depth>0.21) { return 0.0; }
	vec2 k = vec2(0.19,0.16);
	vec2 l = vec2(0.08,-0.095);
	float a = dot(xz,k)-1.42*wind_time;
	float b = dot(xz,l)-0.85*wind_time;
	float wave = 0.058*sin(a)+0.029*sin(b);
	if (floe) {
		// Tangent at the slab centre. All its vertices tilt as one plane.
		wave += dot(offset,0.058*cos(a)*k+0.029*cos(b)*l);
	} else {
		wave *= 1.0-smoothstep(0.055,0.21,depth);
	}
	float exposure = level< -18.0 ? 1.4 : 1.0;
	return wave*(21.0/45.0)*exposure;
}

vec3 iceland_sea(vec3 p, vec2 part, vec2 uv) {
	if (part.x>3.5) {
		int vessel = int(round(fract(part.x)*8.0))-1;
		if (vessel<0 || vessel>2) { return p; }
		vec3 offset = vessel_motion(p,vessel);
		// Blend the lowest strake into the actual water surface.
		float weight = smoothstep(-15.62,-15.28,p.y);
		if (weight<1.0) {
			offset = mix(vec3(0.0,iceland_swell(p,vec2(0.0),false),0.0),offset,weight);
		}
		return p+offset;
	}
	if (part.x<2.1) {
		p.y += iceland_swell(p,vec2(0.0),false);
	} else if (part.x==3.0 && part.y==1.25) {
		p.y += iceland_swell(p,uv,true);
	}
	return p;
}

vec3 iceland_turf(vec3 p, float sun, float slope) {
	vec2 q = p.xz+vec2(0.71,0.93)*p.y;
	float patch = river_noise(q*0.19);
	float tuft = river_noise(q*1.52);
	float blade = hd_course==5 ? track_grain(q*0.21,2) : 0.0;
	float damp = smoothstep(0.18,0.88,0.67*patch+0.33*tuft);
	vec3 moss = mix(vec3(0.39,0.405,0.175),vec3(0.085,0.235,0.107),damp);
	return moss*(0.62+0.15*slope+0.41*sun+0.31*tuft)+(moss+0.10)*blade*1.16;
}

vec3 iceland_basalt(vec3 base, vec3 p, vec3 n, float sun, bool flow) {
	// Weathered bands follow the cliff horizontally. Break the shelves
	// with vertical joints and a little lichen on the wet side.
	vec2 q = p.xz+vec2(0.18,-0.23)*p.y;
	float ledge = river_noise(q*0.127);
	float split = river_noise(q*0.68+0.13*ledge);
	float strata = river_noise(vec2((p.x+p.z)*0.18,p.y*1.84+ledge*1.51+0.083*p.x));
	float crack = 1.0-smoothstep(0.012,0.095,abs(split-0.5));
	float value = dot(base,vec3(0.26,0.58,0.16));
	float grit = 0.0;
	if (hd_course==5) {
		vec3 tex = p*vec3(0.17,0.37,0.17);
		grit = dot(n*n,vec3(track_grain(tex.zy,1),track_grain(tex.xz,1),track_grain(tex.xy,1)));
	}
	float layer = smoothstep(0.12,0.94,0.63*strata+0.37*ledge);
	vec3 stone = mix(vec3(0.115,0.12,0.145),vec3(0.43,0.40,0.36),layer);
	stone = mix(stone,base,0.34)*(0.58+0.45*sun+0.16*n.y+value*0.59);
	stone *= 1.0-0.27*crack*(1.0-layer);
	stone += (stone+0.095)*grit*1.72;
	// Scorch the entire volcano, including rock between the lava tiles.
	float volcanic = smoothstep(-16.0,12.0,p.x)*(1.0-smoothstep(-54.0,-5.0,p.z));
	stone *= 1.0-0.18*volcanic;
	if (flow) {
		// Keep the glowing fissures in the exact positions sampled by Lava.
		float heat = smoothstep(0.055,0.22,base.r-base.b);
		return mix(stone,base,heat);
	}
	float green = smoothstep(0.0,0.095,base.g-max(base.r,base.b));
	float damp = smoothstep(0.6,1.05,0.32*n.y+0.26*split+0.54*ledge);
	float growth = max(0.74*green,damp*(1.0-smoothstep(1.0,11.0,p.y)));
	vec3 moss = mix(vec3(0.09,0.15,0.056),vec3(0.39,0.41,0.18),strata);
	vec3 rock = mix(stone,moss*(0.75+0.42*sun+1.3*grit),growth);
	// Drifts on the flatter ledges around the firs below the glacier.
	float frost = 1.0-smoothstep(0.72,1.10,length((p.xz+vec2(105.0,175.0))/vec2(75.0,63.0)));
	float drift = smoothstep(0.60,0.82,0.38*ledge+0.20*split+0.33*max(n.y,0.0)+0.10*strata);
	return mix(rock,vec3(0.78,0.865,0.96)*(0.72+0.31*sun+0.22*grit),frost*drift);
}

// The old waterfall frames paint both the water and its banks. Shade a
// continuous wet rock bed beneath the new, free-standing water curtain.
vec3 cascade_bed(vec3 p, vec3 n, float sun, float across) {
	float wet = 1.0-smoothstep(0.06,0.32,abs(across));
	float growth = smoothstep(0.21,0.49,abs(across))*smoothstep(-18.0,-6.0,p.y);
	growth *= smoothstep(0.21,0.61,river_noise(p.xz*0.22+0.07*p.y));
	vec3 base = mix(vec3(0.19,0.18,0.17),vec3(0.17,0.29,0.09),growth);
	vec3 rock = iceland_basalt(base,p,n,sun,false);
	float joint = river_noise(vec2(across*36.0,p.y*0.68));
	rock *= 1.0-wet*(0.39+0.19*joint);
	float film = river_noise(vec2(across*107.0+joint,p.y*0.18+wind_time*1.52));
	float trickle = smoothstep(0.52,0.92,0.74*film+0.26*joint);
	return mix(rock,vec3(0.48,0.7,0.76),wet*trickle*0.61);
}

vec3 cascade_pool(vec3 water, vec2 p) {
	// Axes of the two lower lips in unmirrored map coordinates.
	bool west = p.x< -250.0;
	vec2 at = west ? vec2(-357.165,-92.9025) : vec2(-135.4725,-2.9475);
	vec2 delta = p-at;
	if (dot(delta,delta)>121.0) { return water; }
	vec2 axis = west ? vec2(-0.337,0.942) : vec2(0.955,-0.298);
	vec2 q = vec2(dot(delta,axis),dot(delta,vec2(axis.y,-axis.x)));
	q.x *= west ? 1.2 : 0.71;
	float r = length(q);
	float drift = river_noise(q*1.15+vec2(0.0,-1.7*wind_time));
	float eddy = river_noise(q*3.1+drift+vec2(0.4,-1.2)*wind_time);
	float surge = sin(4.5*r-5.0*wind_time+drift*4.0);
	float boil = 1.0-smoothstep(0.9,6.2,r+1.6*(drift-0.5));
	float froth = smoothstep(0.53,1.08,0.56*drift+0.44*eddy+0.61*boil+0.07*surge);
	vec3 pool = mix(vec3(0.045,0.22,0.27),vec3(0.32,0.62,0.67),drift);
	return mix(water,mix(pool,vec3(0.92,0.97,1.0),froth),1.0-smoothstep(2.0,6.7,r));
}

vec3 iceland_finish(vec3 base, vec2 uv, vec2 tag, vec3 p, vec4 slope, vec3 eye, bool wall) {
	vec3 n = normalize(cross(dFdx(world),dFdy(world)));
	if (dot(n,eye)<0.0) { n = -n; }
	n.x *= river_sign;
	p.x *= river_sign;
	eye.x *= river_sign;
	vec2 cells = uv*vec2(16.0,20.0);
	int tile = int(floor(cells.y))*16+int(floor(cells.x));
	bool relief = slope.a<0.75 && tag.x<2.1;
	if (relief) {
		vec3 axis = slope.rgb*2.0-1.0;
		axis.y /= max(0.01,elevation.x);
		axis.x *= river_sign;
		if (dot(axis,eye)<0.0) { axis = -axis; }
		if (dot(axis,axis)>0.01) { n = normalize(axis+0.09*n); }
	}
	float sun = max(0.0,dot(n,vec3(-0.49,0.76,-0.43)));
	if (wall) { return base*(0.88+0.27*sun); }
	if ((tile>=76 && tile<=79) || (tile>=92 && tile<=94) || tile==107 || (tile>=120 && tile<=123)) {
		return cascade_bed(p,n,sun,fract(cells.x)-0.5);
	}
	// Salt and fractured ice darken the seams between floating sheets.
	bool floe = tile==114 || tile==115 || tile==130 || tile==131
			|| (tile>=141 && tile<=147) || (tile>=160 && tile<=163) || (tile>=176 && tile<=178);
	if (floe) {
		float rim = river_noise(p.xz*1.6+p.y*0.48);
		float value = dot(base,vec3(0.24,0.56,0.2));
		float crust = smoothstep(0.31,0.82,value+0.12*(rim-0.5));
		float ripple = river_noise(p.xz*vec2(1.15,3.8)+wind_time*vec2(0.13,-0.31));
		vec3 water = mix(vec3(0.025,0.115,0.16),vec3(0.195,0.42,0.48),0.38*ripple+0.62*value);
		// Catch the sky on the rising water between the sheets of ice.
		float lift = world.y-(p.y*elevation.x+elevation.y);
		water += vec3(0.045,0.089,0.105)*smoothstep(0.0,0.1,lift)*ripple;
		float grain = hd_course==5 ? track_grain(p.xz*0.18,5) : 0.0;
		vec3 ice = mix(vec3(0.34,0.63,0.73),vec3(0.925,0.964,1.0),smoothstep(0.48,1.0,value));
		ice *= 0.69+0.29*sun+0.105*rim+0.36*grain;
		vec3 surface = mix(water,ice,crust);
		if (p.y< -28.0) { surface = cascade_pool(surface,p.xz); }
		return surface;
	}
	if (tile==156 || tile==157 || tile==174) {
		return mix(base,iceland_turf(p,sun,n.y),0.71)*vec3(1.09,1.01,0.86);
	}
	if (tile==193 || tile==194) {
		vec2 local = fract(cells);
		float metal = hd_course==5 ? track_grain(p.xz*0.34,4) : 0.0;
		float seam = abs(fract((local.x*64.0-2.0)/5.0+0.5)-0.5);
		float foil = 1.0-smoothstep(0.016,0.09,seam);
		float shine = pow(max(dot(n,normalize(normalize(eye)+vec3(-0.49,0.76,-0.43))),0.0),24.0);
		vec3 zinc = tile==193 ? vec3(0.48,0.53,0.56) : vec3(0.12,0.19,0.25);
		return mix(base,zinc,0.74)*(0.67+0.41*sun+0.72*metal)+0.085*foil+0.19*shine;
	}
	if (tile==1 || tile==241) {
		// Cobbles on the working quay. Alternate the joints and fade the
		// bevel into a continuous stone surface in the distance.
		vec2 st = p.xz*vec2(1.64,2.52);
		float fade = 1.0-smoothstep(0.14,0.85,fwidth(st.y));
		st.x += floor(st.y)*0.5;
		vec2 edge = abs(fract(st)-0.5);
		float bevel = max(edge.x,edge.y)+0.078*(river_noise(p.xz*7.0)-0.5);
		float tone = 0.24+0.18*river_noise(floor(st));
		tone *= 1.0+fade*(0.17*smoothstep(0.30,0.41,bevel)-0.56*smoothstep(0.42,0.52,bevel));
		return mix(base,vec3(tone)*vec3(0.965,0.99,1.03),0.73);
	}
	// Both snow palette entries have a green bias. Neutralise it before
	// the meadow pass mistakes snow for moss. Keep dirt at the edges.
	if (tile==23 || (tile>=28 && tile<=31) || tile==44
			|| tile==53 || tile==54 || tile==56 || tile==57) {
		float snow = tile==28 ? 1.0 : smoothstep(0.42,0.70,min(base.r,min(base.g,base.b)));
		base = mix(base,vec3(dot(base,vec3(0.26,0.58,0.16))),snow);
	}
	if (tile==200 || tile==208 || (tile<=67 && base.g>max(base.r,base.b))
			|| tile==80 || tile==81 || tile==82 || (relief && slope.a>0.38)) {
		// Preserve the winding dirt path across the meadow and its puddles.
		float green = smoothstep(0.0,0.10,base.g-max(base.r,base.b));
		float turf = tile==200 ? 0.72 : tile==208 ? 0.56 : 0.9*green;
		return mix(base,iceland_turf(p,sun,n.y),turf);
	}
	if (relief && slope.a>0.12) {
		return alpine_slope(base,p,n,0.5);
	}
	bool flow = tile==70 || tile==71 || tile==84 || tile==85 || tile==226;
	if (relief || flow || tile==201 || tile==167) {
		return iceland_basalt(base,p,n,sun,flow);
	}
	// The dark cinder track meets the orange rim of the crater here.
	if (tile==106 || tile==111) {
		float crust = river_noise(p.xz*0.92+0.23*river_noise(p.xz*3.2));
		return base*(0.78+0.51*crust)+vec3(0.135,0.052,0.01)*smoothstep(0.22,0.66,crust);
	}
	return base;
}
