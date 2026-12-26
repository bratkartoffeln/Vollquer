shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D indices : filter_nearest, repeat_disable;

// DIVSPR stores brightness levels, not RGB colours. Let overlapping stars
// build up on top of the car and road instead of sampling an earlier frame.
void fragment() {
	float mask = round(texture(indices, UV).r * 255.0);
	if (mask == 0.0) {
		discard;
	}
	bool blue = UV.y < 0.5;
	float energy = blue ? (mask >= 158.0 ? 1.0 : (mask - 70.0) / 8.0) : pow(mask / 31.0, 0.70);
	vec3 tint = blue ? vec3(0.14, 0.65, 1.0) : vec3(1.0, 0.69, 0.18);
	ALBEDO = mix(tint, vec3(1.0), smoothstep(0.60, 1.0, energy));
	ALPHA = clamp(energy, 0.0, 1.0) * COLOR.a * (blue ? 1.0 : 0.64);
}
