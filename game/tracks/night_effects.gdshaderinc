uniform bool follow_road = false;
uniform vec4 beam_profiles[16];
uniform int flash_count = 0;
uniform vec4 blast_lights[8];
uniform int spark_count = 0;
uniform vec4 spark_lights[32];

float beam_height(int i, float y, float lateral, float ahead) {
	vec4 near_road = beam_profiles[2*i];
	vec4 far_road = beam_profiles[2*i+1];
	float t = max(0.0,ahead)*0.25;
	int k = int(t);
	vec4 sections = vec4(near_road.zw,far_road.xy);
	float start = k<4 ? sections[min(k,3)] : far_road.z;
	float end = k==0 ? near_road.w : far_road[max(0,k-1)];
	float deck = mix(start,end,fract(t));
	// Start at each lens, then angle down to meet the road. Retain the
	// lower edge of the cone on the pavement directly below the lamp.
	float lens = lateral>0.0 ? near_road.x : near_road.y;
	float rise = clamp(lens-near_road.z,0.0,3.5)*(1.0-smoothstep(0.0,7.0,ahead));
	float outside = max(deck-y,y-deck-rise);
	return 1.0-smoothstep(0.65+0.07*ahead,1.9+0.11*ahead,outside);
}

vec3 burst_light(vec3 point, vec3 road) {
	vec3 light = vec3(0.0);
	for (int i=0; i<flash_count; i++) {
		vec4 source = blast_lights[i];
		float age = source.w;
		float distance_to_fire = length(point-source.xyz);
		float radius = 8.0+9.0*smoothstep(0.0,0.24,age);
		if (distance_to_fire>=radius) {
			continue;
		}
		float flash = 1.0-smoothstep(0.02,0.23,age);
		float fire = (1.0-smoothstep(0.12,1.60,age))*(0.92+0.08*sin(41.0*age));
		float falloff = 1.0-smoothstep(0.0,radius,distance_to_fire);
		float wave = 1.0-smoothstep(0.0,2.6,abs(distance_to_fire-29.0*age));
		vec3 hot = vec3(1.0,0.84,0.55)*flash*1.6;
		vec3 ember = mix(vec3(1.0,0.39,0.055),vec3(0.94,0.085,0.009),smoothstep(0.12,1.25,age));
		light += (hot+ember*fire*(1.55*falloff+0.52*wave))*falloff;
	}
	return light*(0.48+0.72*road);
}

vec3 star_light(vec3 point, vec3 road) {
	vec2 glow = vec2(0.0);
	for (int i=0; i<spark_count; i++) {
		vec4 star = spark_lights[i];
		vec3 delta = point-star.xyz;
		bool recovery = star.w<0.0;
		// Blue stars orbit well above the roof during the first turn.
		delta.y *= recovery ? 0.23 : 0.75;
		float fade = max(0.0,1.0-dot(delta,delta)/(recovery ? 15.0 : 9.0));
		float intensity = min(2.4,abs(star.w))*fade*fade;
		glow += recovery ? vec2(0.0,intensity) : vec2(intensity,0.0);
	}
	glow = glow/(vec2(1.65)+glow);
	return (vec3(1.0,0.58,0.055)*glow.x+vec3(0.075,0.43,1.0)*glow.y)*(0.66+0.54*road);
}
