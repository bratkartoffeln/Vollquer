shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform bool rain;

void fragment() {
	if (rain) {
		ALBEDO = vec3(0.71,0.72,1.0);
		ALPHA = mix(0.22,0.82,UV.y);
	} else {
		ALBEDO = vec3(1.0);
		ALPHA = 0.88 * (1.0 - smoothstep(0.18,0.5,length(UV - vec2(0.5))));
	}
}
