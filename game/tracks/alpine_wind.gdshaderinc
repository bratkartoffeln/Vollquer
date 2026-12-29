// Heavy snow damps the swaying branches. Ornaments follow the same displacement.
vec3 alpine_wind(vec2 rest, float phase, float bend, float vein, float clock) {
	vec2 direction = vec2(0.8, 0.6);
	float wave = 0.68*clock - dot(rest, direction)*0.043;
	float sway = sin(clock*(1.02+0.12*sin(phase))+phase);
	float tip = max(vein-1.0, 0.0);
	vec2 motion = direction*(0.09+0.115*sway+0.048*sin(wave));
	motion += vec2(-direction.y,direction.x)*0.045*sin(wave+phase);
	float lift = 0.014*tip*tip*sin(wave*2.1+phase);
	return vec3(bend*motion.x,lift,bend*motion.y);
}
