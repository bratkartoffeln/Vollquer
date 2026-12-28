varying vec3 rock_position;
uniform vec3 crater;
uniform bool volcano = false;
uniform float lava_time;
uniform vec4 lava_balls[2];

vec3 lava_light(vec3 point, vec3 road, vec3 face, vec2 uv, bool moving) {
	float t = lava_time;
	float wave = sin(dot(point,vec3(0.7,1.3,0.43))+t*2.7);
	float pulse = 0.94+0.07*wave+0.04*sin(5.2*t+point.z);
	vec3 light = vec3(0.0);
	if (!vehicle) {
		// Cape Thor has twenty rows of atlas tiles. Only the hot
		// threads on the flanks emit light, leaving black crust intact.
		int tile = int(floor(uv.x*16.0))+16*int(floor(uv.y*20.0));
		bool flow = tile==8 || tile==36 || tile==37 || tile==70 || tile==71
				|| tile==84 || tile==85 || tile==226;
		if (flow || tile==106 || tile==111) {
			float heat = flow ? smoothstep(0.075,0.46,road.r-road.b) : 1.0;
			float hot = smoothstep(0.12,0.8,road.g+0.16*wave);
			if (moving && tile==106) {
				// Cracks stay fixed to the tumbling rock. Keep a cooler crust
				// so the silhouette remains readable over the molten crater.
				vec3 p = rock_position;
				float seams = sin(3.2*p.x+sin(4.0*p.z))+sin(3.3*p.y-1.6*p.z)
						+0.38*sin(dot(p,vec3(5.2,6.1,7.4)));
				float melt = 1.0-smoothstep(0.06,0.64,abs(seams));
				return pulse*mix(vec3(0.27,0.012,0.002),vec3(1.48,0.79,0.16),melt);
			}
			light = mix(vec3(0.86,0.055,0.003),vec3(1.48,0.65,0.085),hot)*heat*pulse;
		}
	}
	vec3 offset = point-crater;
	float spill = (1.0-smoothstep(7.0,34.0,length(offset)))*incidence(face,offset);
	for (int i=0; i<2; i++) {
		vec3 ray = point-lava_balls[i].xyz;
		float fade = max(0.0,1.0-dot(ray,ray)/196.0);
		spill += lava_balls[i].w*fade*fade*incidence(face,ray)*1.5;
	}
	return light+vec3(1.0,0.215,0.025)*pulse*spill*(0.25+0.56*road);
}
