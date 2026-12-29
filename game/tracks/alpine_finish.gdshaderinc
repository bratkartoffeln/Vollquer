// Yodel Peaks. Snow bridges the joins between rock tiles. Sample in
// original mountain coordinates, independent of the camera's height scale.
vec3 alpine_trim(vec3 paint, vec3 point, vec3 eye) {
	vec3 n = normalize(cross(dFdx(world),dFdy(world)));
	if (dot(n,eye)<0.0) { n = -n; }
	n.x *= river_sign;
	vec2 p = vec2(point.x*river_sign,point.z)+point.y*vec2(0.65,0.93);
	float light = max(0.0,dot(n,vec3(-0.49,0.76,-0.43)));
	float grain = hd_course>=4 ? track_grain(p*0.53,4) : 0.0;
	float frost = smoothstep(0.52,0.81,min(paint.r,paint.b));
	vec3 cold = mix(vec3(0.78,0.86,0.95),vec3(1.0,0.99,0.98),light);
	return paint*mix(vec3(0.79+0.32*light),cold,frost)+(paint+0.12)*grain*mix(0.96,0.25,frost);
}

vec3 alpine_slope(vec3 base, vec3 p, vec3 n, float field) {
	vec3 weights = n*n;
	float sun = max(0.0,dot(n,vec3(-0.49,0.76,-0.43)));
	float altitude = p.y*2.14;
	float roll = river_noise(p.xz*0.127+altitude*0.054);
	float shelf = altitude*0.69+p.x*0.15-p.z*0.08+roll*1.62;
	float layer = river_noise(vec2((p.x+p.z)*0.28,shelf));
	float crag = river_noise(p.xz*1.7+vec2(shelf,altitude*1.1));
	float grain = 0.0;
	if (hd_course>=4) {
		vec3 q = p*vec3(0.177,0.38,0.177);
		grain = dot(weights,vec3(track_grain(q.zy,1),track_grain(q.xz,1),track_grain(q.xy,1)));
	}
	// Respect the dark exposed faces, icicles and ridges in the original.
	float value = dot(base,vec3(0.26,0.56,0.18));
	float ledge = layer*0.43+crag*0.19+roll*0.38;
	vec3 rock = mix(vec3(0.14,0.16,0.19),vec3(0.51,0.46,0.415),ledge);
	rock = mix(rock,base,0.41)*(0.65+0.27*ledge+0.35*sun);
	rock += (0.12+rock)*(grain*1.55+0.18*(crag-0.5));
	float ice = smoothstep(0.33,0.74,value+0.12*(roll-0.5));
	vec3 glaze = mix(vec3(0.22,0.37,0.48),vec3(0.70,0.84,0.91),0.64*ice+0.36*crag);
	rock = mix(rock,glaze,ice*0.75);
	// Deep drifts gather on shelves while steep drops retain bare stone.
	float buildup = value+0.21*(ledge-0.5)+0.085*n.y+0.11*field;
	float snow = smoothstep(0.55,0.78,buildup);
	vec3 powder = mix(vec3(0.54,0.66,0.80),vec3(0.998,0.983,0.95),0.24+0.65*sun+0.16*n.y);
	powder *= 0.91+0.12*roll+0.07*crag+grain*0.25;
	return mix(rock,powder,snow);
}

vec3 alpine_finish(vec3 base, vec2 uv, vec2 tag, vec3 point, vec4 slope, vec3 eye, bool wall) {
	vec3 n = normalize(cross(dFdx(world),dFdy(world)));
	if (dot(n,eye)<0.0) { n = -n; }
	point.x *= river_sign;
	n.x *= river_sign;
	eye.x *= river_sign;
	float sun = max(0.0,dot(n,vec3(-0.49,0.76,-0.43)));
	if (wall) { return base*(0.89+0.26*sun); }
	int tile = int(floor(uv.y*16.0))*16+int(floor(uv.x*16.0));
	if (slope.a<0.75 && tag.x<2.1) {
		vec3 axis = slope.rgb*2.0-1.0;
		axis.y /= max(0.01,elevation.x);
		axis.x *= river_sign;
		if (dot(axis,eye)<0.0) { axis = -axis; }
		if (dot(axis,axis)>0.01) { n = normalize(axis+0.08*n); }
		return alpine_slope(base,point,n,slope.a);
	}
	// Buried roofs above the timber chalets. Keep a little shingle colour
	// underneath the powder on the sun-facing side.
	if (tile==90 || tile==124 || tile==125 || tile==161 || tile==62 || tile==176) {
		float drift = river_noise(point.xz*0.67+point.y*0.3);
		vec3 frost = mix(vec3(0.67,0.77,0.89),vec3(0.99,0.99,0.97),sun);
		return mix(base,frost*(0.94+0.09*drift),0.66);
	}
	// The village uses both a plain and a snowy patch of the same
	// stone pavement. Align their joints across the original triangles.
	if (tile==127 || tile==223) {
		vec2 stones = point.xz*vec2(1.75,2.4);
		stones.x += floor(stones.y)*0.5;
		float hue = river_noise(floor(stones));
		float chips = river_noise(point.xz*6.4);
		vec2 rim = abs(fract(stones)-0.5);
		float edge = max(rim.x,rim.y)+0.085*(chips-0.5);
		float far = smoothstep(0.17,0.65,fwidth(stones.y));
		vec3 rock = mix(vec3(0.29,0.31,0.34),vec3(0.61,0.52,0.45),0.66*hue+0.34*chips);
		rock *= 1.0+(0.19*smoothstep(0.33,0.42,edge)-0.55*smoothstep(0.41,0.52,edge))*(1.0-far);
		float crust = smoothstep(0.56,0.86,base.b+0.20*chips+0.16*river_noise(point.xz*0.63));
		return mix(rock,vec3(0.80,0.875,0.95),crust)*(0.84+0.21*sun);
	}
	bool piste = tile<=7 || (tile>=16 && tile<=23) || (tile>=32 && tile<=39)
			|| (tile>=48 && tile<=52) || tile==58 || tile==63 || tile==166 || tile==197 || tile==236;
	bool paving = tile==12 || tile==29 || tile==59;
	if (!piste && !paving) { return base; }
	// The dark centre of the road has polished ice. Leave the start stripe
	// and the stones on the shoulder visible, even against fresh snow.
	float value = dot(base,vec3(0.28,0.57,0.15));
	vec2 q = point.xz;
	float wind = river_noise(vec2(q.x*0.31+q.y*0.11,q.y*1.9-q.x*0.87));
	float fines = river_noise(q*4.3);
	float grain = hd_course==4 ? track_grain(q*0.26,5) : 0.0;
	float snow = smoothstep(0.39,0.94,value);
	vec3 powder = mix(vec3(0.47,0.585,0.71),vec3(0.96,0.972,0.988),snow);
	vec3 bed = mix(base,powder,0.56*smoothstep(0.35,0.78,value));
	bed *= 0.88+0.116*sun+0.045*wind+0.055*(fines-0.5)+0.44*grain;
	if (tile==22 || tile==23) {
		float thawed = 1.0-smoothstep(0.62,0.91,value);
		float grit = hd_course==4 ? track_grain(q*0.27,0) : 0.0;
		bed = mix(bed,vec3(0.37,0.39,0.41)+(value-0.46)*0.49+grit+0.09*(fines-0.5),0.68*thawed);
	}
	if (tag.x>2.1 && tile!=51) {
		float sheen = pow(max(0.0,dot(n,normalize(normalize(eye)+vec3(-0.49,0.76,-0.43)))),30.0);
		float hard = smoothstep(0.26,0.68,value)*(1.0-smoothstep(0.73,0.94,value));
		bed += vec3(0.085,0.128,0.19)*hard*(0.24+sheen*(0.7+wind));
	}
	return bed;
}

// A soft footprint tied to the prop, including its sunward silhouette.
// No extra shadow map or permanently baked shade after the collision.
uniform vec4 snowman_ground = vec4(0.0);

float snowman_shade(vec3 p) {
	if (snowman_ground.w<=0.0 || abs(snowman_ground.y-p.y)>0.21) { return 0.0; }
	vec2 d = p.xz-snowman_ground.xz;
	if (dot(d,d)>49.0) { return 0.0; }
	float base = 1.0-smoothstep(0.82,2.24,length(d));
	vec2 sun = vec2(0.56*river_sign,0.40);
	float cast = min(length(d-1.6*sun)-1.48,length(d-3.54*sun)-1.21);
	cast = min(cast,length(d-5.86*sun)-1.01);
	float umbra = night ? 0.0 : 0.37*(1.0-smoothstep(-0.2,0.37,cast));
	return snowman_ground.w*max(0.48*base,umbra);
}

// Sunlit crust, blue reflected light under the head and hat, and a
// subtle sparkle in the snow. The normal turns with each loose piece.
vec3 alpine_powder(vec3 tint, vec3 n, vec3 point) {
	vec3 sun = vec3(-0.49*river_sign,0.76,-0.43);
	float brightness = clamp(0.48+0.52*dot(n,sun),0.0,1.0);
	vec3 sky = mix(vec3(0.49,0.61,0.77),vec3(1.06,1.045,1.0),brightness);
	float grain = hd_course>=4 ? track_grain(point.xz+point.y*0.43,4) : 0.0;
	return tint*(sky+0.42*grain);
}
