shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

// LIGHT stores palette operations 129..143. Use their strength without
// copying the opaque screen colour over the transparent fog pass.
uniform sampler2D masks : filter_nearest, repeat_disable;

uniform bool radar = false;
uniform bool high_beam = false;

void fragment() {
	float strength = clamp((texture(masks,UV).r*255.0-128.0)/15.0,0.0,1.0);
	float core = smoothstep(0.90,1.0,strength);
	ALBEDO = mix(vec3(1.0,0.55,0.10),vec3(1.0,0.94,0.70),core);
	if (radar) { ALBEDO = vec3(1.0,0.015,0.01)+core*vec3(1.0,0.16,0.12); }
	if (high_beam) { ALBEDO = vec3(0.90,0.96,1.0)+core*0.52; }
	ALPHA = strength*strength*(0.43+0.55*core);
}
