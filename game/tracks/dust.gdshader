shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
uniform sampler2D indices : filter_nearest, repeat_disable;

void fragment() {
	float mask = round(texture(indices, UV).r * 255.0);
	if (mask == 0.0) {
		discard;
	}
	bool pale = mask >= 155.0;
	float density = mask - (pale ? 154.0 : 45.0);
	ALBEDO = pale ? vec3(0.85, 0.83, 0.79) : vec3(0.74, 0.69, 0.65);
	ALPHA = density * (pale ? 0.055 : 0.085) * COLOR.a;
}
