#ifdef USA
uniform bool gold_rush = false;
uniform vec4 ore_hooks[4];
uniform vec4 ore_targets[4];
uniform vec4 ore_lights[7];

// Move the original bucket, load and hanger as one unit before projecting
// terrain height. The pylons use the same metal tile as the hangers.
vec3 lift_vertex(vec3 point, vec2 uv, inout vec3 normal) {
	float tile = floor(uv.y*16.0)*16.0+floor(uv.x*16.0);
	if (tile==139.0 || tile==162.0 || tile==163.0) {
		for (int i=0; i<4; i++) {
			vec3 p = point-ore_hooks[i].xyz;
			if (dot(p,p)<6.25) {
				vec4 target = ore_targets[i];
				float c = cos(target.w);
				float s = sin(target.w);
				mat2 turn = mat2(vec2(c,s),vec2(-s,c));
				p.xz = turn*p.xz;
				normal.xz = turn*normal.xz;
				return target.xyz+p;
			}
		}
	}
	return point;
}

vec3 gold_light(vec3 point, vec3 road, vec3 face, vec2 uv) {
	float tile = floor(uv.y*16.0)*16.0+floor(uv.x*16.0);
	vec3 light = vec3(0.0);
	if (!vehicle && (tile==152.0 || tile==162.0)) {
		return road*vec3(0.94,0.72,0.24)+vec3(0.16,0.055,0.0);
	}
	for (int i=0; i<7; i++) {
		vec3 ray = point-ore_lights[i].xyz;
		float fade = max(0.0,1.0-dot(ray,ray)/36.0);
		light += vec3(1.0,0.56,0.045)*fade*fade*ore_lights[i].w
				*incidence(face,ray)*(0.13+0.29*road);
	}
	return light;
}

#else
const bool gold_rush = false;
#endif

#ifdef BRAZIL
uniform vec4 rock_mouths[2];

vec3 ruin_light(vec3 point, vec3 road, vec3 face) {
	vec3 light = vec3(0.0);
	for (int i=0; i<2; i++) {
		vec4 source = rock_mouths[i];
		vec3 ray = point-source.xyz;
		vec2 forward = vec2(sin(source.w),cos(source.w));
		float ahead = dot(ray.xz,forward);
		if (ahead< -10.0 || ahead>22.0) { continue; }
		float lateral = dot(ray.xz,vec2(forward.y,-forward.x));
		float width = 8.0+max(0.0,ahead)*0.32;
		float spread = 1.0-smoothstep(0.0,width,abs(lateral));
		float falloff = smoothstep(-10.0,-5.0,ahead)*(1.0-smoothstep(0.0,22.0,ahead));
		float height = 1.0-smoothstep(2.0,10.0,abs(ray.y+0.27*ahead));
		float t = wind_time+float(i)*3.71;
		float pulse = 0.94+0.09*sin(5.4*t)+0.06*sin(12.3*t)+0.055*sin(18.9*t+lateral);
		float power = spread*height*falloff*pulse;
		light += vec3(1.0,0.16+0.22*power,0.032)*power*incidence(face,ray)*(0.44+0.95*road);
	}
	return light;
}
#endif
