// Bundles of palm thatch follow each section of the conical and hip roofs.
vec3 ruins_thatch(vec2 st, int tile, vec3 n) {
	vec2 roof = st.yx*vec2(4.0,6.0);
	float bunch = river_noise(roof*vec2(0.83,6.0));
	float straw_light = max(0.0,dot(n,vec3(-0.49,0.76,-0.43)));
	vec3 reed = mix(vec3(0.45,0.273,0.104),vec3(0.87,0.686,0.37),bunch);
	return straw(reed,roof)*(0.79+0.36*straw_light)*(tile==153 ? 0.87 : 1.0);
}

// The raised lintels and beams have no atlas coordinates. Give their
// bevels a directional highlight and break up the flat tops in metres.
vec3 ruins_trim(vec3 paint, vec3 point, vec3 eye) {
	vec3 n = normalize(cross(dFdx(world),dFdy(world)));
	if (dot(n,eye)<0.0) { n = -n; }
	n.x *= river_sign;
	vec2 p = vec2(point.x*river_sign,point.z)+point.y*vec2(0.65,0.93);
	float stains = river_noise(p*1.6)-0.5;
	float grit = hd_course==3 ? track_grain(p*0.41,1) : 0.0;
	float sun = max(0.0,dot(n,vec3(-0.49,0.76,-0.43)));
	return paint*(0.78+0.29*sun+0.29*stains)+(0.09+paint)*grit;
}

// Lost Ruins. Shade in map space before the chase camera compresses heights.
// Vary weathering across adjoining faces without following the tile seams.
vec3 rainforest_slope(vec3 base, vec3 p, vec3 n, float soil) {
	vec3 axis = n*n;
	vec3 q = p*vec3(0.16,0.36,0.16);
	float grain = 0.0;
	if (hd_course==3) {
		grain = dot(axis,vec3(track_grain(q.zy,1),track_grain(q.xz,soil>0.25 ? 2 : 1),track_grain(q.xy,1)));
	}
	float wet = river_noise(p.xz*0.19+p.y*0.12);
	float height = p.y*1.65+0.12*p.x-0.085*p.z+1.6*wet;
	float layer = river_noise(vec2((p.x+p.z)*0.28,height));
	float pores = river_noise(p.xz*1.8+p.y*vec2(0.76,2.1));
	float runoff = river_noise(p.xz*0.7+vec2(0.042*p.y,0.25*wet));
	float green = smoothstep(0.0,0.075,base.g-max(base.r,base.b));
	float moss = smoothstep(0.37,0.82,0.55*green+0.51*wet+0.21*pores+0.2*n.y);
	if (soil>0.25) { moss = max(moss,0.48+0.52*green); }
	vec3 fern = mix(vec3(0.027,0.12,0.067),vec3(0.31,0.43,0.116),0.49*wet+0.38*pores+0.13*runoff);
	// The dark cracks follow the original rock image. Introduce lighter
	// sandstone on exposed ridges and dark vertical streaks on damp walls.
	vec3 rock = mix(vec3(0.22,0.196,0.154),vec3(0.61,0.53,0.414),0.77*layer+0.23*pores);
	rock *= 0.86+0.24*runoff-0.16*smoothstep(0.65,0.91,wet);
	vec3 colour = mix(rock,fern,moss);
	colour = mix(colour,base,soil>0.25 ? 0.46 : 0.38);
	colour += (0.12+colour)*(grain*1.55+0.19*(pores-0.5));
	float sun = max(0.0,dot(n,vec3(-0.49,0.76,-0.43)));
	return colour*(0.74+0.15*n.y+0.43*sun);
}

// Waterfalls keep their animated rock outlines. Faster filaments run down
// in world height, while the pool at their base spreads in the XZ plane.
vec3 ruins_water(vec3 base, vec3 p, vec3 eye, bool fall, bool splash) {
	float t = wind_time;
	if (fall) {
		float across = p.x*0.82+p.z*0.57;
		float ribbon = river_noise(vec2(across*2.7,p.y*0.34+2.7*t));
		float spray = river_noise(vec2(across*5.4+ribbon*0.72,p.y*0.94+6.6*t));
		float stream = smoothstep(0.26,0.72,min(base.r,base.g)+0.16*(ribbon-0.5));
		vec3 sheet = mix(vec3(0.13,0.445,0.46),vec3(0.96,1.0,0.94),0.34*ribbon+0.49*spray+0.23*base.r);
		return mix(base*0.92,sheet,stream);
	}
	vec2 q = p.xz*vec2(0.68,1.31);
	float pool = river_noise(p.xz*0.16);
	float wave = river_noise(q+vec2(t*0.64,pool));
	float ripple = river_noise(q.yx*2.8+vec2(-1.68*t,wave));
	float foam = smoothstep(0.68,0.95,ripple*0.73+wave*0.39);
	vec3 n = normalize(vec3(0.53*(wave-0.5),1.0,0.46*(ripple-0.5)));
	float gleam = pow(max(0.0,dot(n,normalize(normalize(eye)+vec3(-0.49,0.76,-0.43)))),94.0);
	vec3 river = mix(vec3(0.053,0.246,0.246),vec3(0.488,0.557,0.361),0.58*pool+0.37*wave);
	river += vec3(0.60,0.78,0.77)*(0.55*gleam+0.23*foam);
	float froth = splash ? 0.23+0.59*smoothstep(0.46,0.92,base.r+0.18*wave) : 0.0;
	return mix(river,vec3(0.80,0.94,0.88),froth+foam*0.13);
}

// Weathered joints of the temple terraces. Retain the painted carvings,
// including both dark apertures where boulders emerge.
vec3 ruins_stone(vec3 base, vec2 st, vec3 p, vec3 n, bool carved) {
	vec2 wall = abs(n.y)>0.68 ? p.xz : vec2(p.x+p.z,p.y*2.14);
	float pits = river_noise(wall*2.3);
	float seep = river_noise(wall*0.37+vec2(pits*0.21));
	float fleck = hd_course==3 ? track_grain(wall*0.24,1) : 0.0;
	vec3 stone = mix(base,vec3(0.58,0.455,0.32),0.13+0.15*seep);
	if (carved) {
		// Darken recesses and polish the raised parts of the old emblems.
		float light = smoothstep(0.23,0.72,base.g);
		stone *= 0.64+0.71*light;
		stone += vec3(0.108,0.068,0.018)*light;
	} else {
		vec2 block = st*vec2(4.0,6.0);
		block.x += floor(block.y)*0.5;
		vec2 edge = abs(fract(block)-0.5);
		float joint = max(edge.x,edge.y)+0.062*(pits-0.5);
		float wear = 1.0-smoothstep(0.16,0.51,max(fwidth(st.x*4.0),fwidth(st.y*6.0)));
		stone *= 1.0+wear*(0.14*smoothstep(0.32,0.43,joint)-0.54*smoothstep(0.435,0.51,joint));
	}
	float moss = smoothstep(0.69,0.94,seep+0.20*pits+0.25*(base.g-base.r));
	stone = mix(stone,vec3(0.138,0.222,0.046),0.56*moss);
	return stone+(0.10+stone)*(1.3*fleck+0.13*(pits-0.5));
}

vec3 ruins_finish(vec3 base, vec2 uv, vec3 point, vec4 slope, vec3 eye) {
	int tile = int(floor(uv.y*16.0))*16+int(floor(uv.x*16.0));
	vec2 st = fract(uv*16.0);
	vec3 n = normalize(cross(dFdx(world),dFdy(world)));
	if (dot(eye,n)<0.0) { n = -n; }
	point.x *= river_sign;
	n.x *= river_sign;
	eye.x *= river_sign;
	if (slope.a<0.75) {
		vec3 axis = slope.rgb*2.0-1.0;
		axis.y /= max(0.01,elevation.x);
		axis.x *= river_sign;
		if (dot(axis,eye)<0.0) { axis = -axis; }
		if (dot(axis,axis)>0.01) { n = normalize(axis+0.12*n); }
		return rainforest_slope(base,point,n,slope.a);
	}
	if (tile==107 || tile==151 || tile==153) {
		return ruins_thatch(st,tile,n);
	}
	bool curtain = tile==143 || (tile>=156 && tile<=159) || (tile>=168 && tile<=174)
			|| (tile>=184 && tile<=187);
	bool splash = tile==147 || (tile>=160 && tile<=163) || (tile>=176 && tile<=178);
	bool basin = (tile>=126 && tile<=131) || tile==144 || tile==145;
	if (curtain || splash || basin) {
		vec3 current = ruins_water(base,point,eye,curtain,splash);
		// Dark foliage borders the basin. Keep the original scalloped banks.
		float bank = smoothstep(0.02,0.12,base.g-base.r);
		return mix(current,base,bank);
	}
	// The horizontal fords are shallow and carry visible pebbles.
	if ((tile>=68 && tile<=71) || tile==84 || tile==114 || tile==115) {
		vec3 shallows = ruins_water(base,point,eye,true,false);
		return mix(shallows,base,0.26);
	}
	if (tile==49) {
		vec2 grain = st*vec2(4.0,12.0);
		float timber = river_noise(grain*vec2(0.74,9.0));
		float fibre = hd_course==3 ? track_grain(grain*vec2(0.5,0.28),3) : 0.0;
		return base*(0.85+0.42*timber+fibre);
	}
	bool glyph = tile==3 || (tile>=132 && tile<=135) || tile==179 || tile==204 || tile==234;
	if (glyph || tile==1 || tile==2 || (tile>=109 && tile<=111) || tile==124
			|| tile==146 || tile==150 || tile==165 || tile==175 || (tile>=188 && tile<=191)
			|| tile==194 || tile==195 || tile==206 || (tile>=232 && tile<=235) || tile==248 || tile==251) {
		return ruins_stone(base,st,point,n,glyph);
	}
	if (tile==105 || tile==106 || tile==108 || (tile>=216 && tile<=219)) {
		// The opaque inner canopy stays in place behind the animated branches.
		// Keep veins in metres even on the long triangles over the ravine.
		vec2 q = point.xz+point.y*vec2(0.43,0.82);
		float leaf = river_noise(q*2.1);
		float sun = river_noise(q*0.49+0.14*sin(wind_time+q.x*0.32));
		float grain = hd_course==3 ? track_grain(q*0.27,2) : 0.0;
		vec3 foliage = mix(vec3(0.026,0.126,0.052),vec3(0.29,0.46,0.105),leaf*sun);
		return mix(base,foliage,0.54)+(0.12+base)*grain;
	}
	if (tile<68 || (tile>=80 && tile<=83) || (tile>=96 && tile<=99) || tile==112 || tile==113 || tile==125) {
		// Leaf litter and ochre clay between the tyre tracks. Leave fire beds
		// and stepping stones readable against the low undergrowth.
		float green = smoothstep(0.018,0.10,base.g-base.r);
		float scatter = river_noise(point.xz*1.6)+0.32*river_noise(point.xz*0.39);
		vec3 turf = mix(vec3(0.09,0.20,0.073),vec3(0.35,0.414,0.122),scatter);
		float grass = hd_course==3 ? track_grain(point.xz*0.24,2) : 0.0;
		float litter = smoothstep(0.94,1.22,scatter);
		vec3 dirt = base*vec3(1.05,1.005,0.967)+vec3(0.065,0.041,0.017)*litter;
		// Follow the golden patches either side of the village paths.
		if (point.x>117.0 && point.z< -56.0 && base.r>0.38) {
			float crop = smoothstep(0.15,0.38,base.r-base.b)*smoothstep(0.06,0.26,base.g-base.b)
					*(1.0-smoothstep(0.13,0.25,base.r-base.g));
			float rows = cos(point.x*5.3+point.z*0.89+0.52*scatter);
			dirt *= 1.0+crop*(0.12*rows+0.29*(scatter-0.65)+1.2*grass);
		}
		return mix(dirt,mix(base,turf,0.52)+(base+0.11)*grass,green);
	}
	return base;
}
