shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform float deck_slope = 0.0;

void vertex() {
	VERTEX.y += UV2.x * deck_slope;
}

void fragment() {
	// Metres along the road keep the arrows still while the camera moves.
	float x = abs(UV.x);
	float arrow = abs(mod(UV.y + x * 0.56, 5.0) - 2.5);
	vec3 lane = mix(vec3(0.06, 1.0, 0.30), vec3(1.0, 0.72, 0.025), min(COLOR.r * 2.0, 1.0));
	lane = mix(lane, vec3(1.0, 0.055, 0.055), max(0.0, COLOR.r * 2.0 - 1.0));
	lane = mix(lane, vec3(0.025, 0.065, 0.09), smoothstep(0.76, 0.86, x));
	float stripe = (1.0 - smoothstep(0.12, 0.19, arrow)) * (1.0 - smoothstep(0.68, 0.76, x));
	ALBEDO = mix(lane, vec3(1.0), stripe);
}
