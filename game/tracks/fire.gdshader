shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, depth_test_disabled;
#include "palette.gdshaderinc"

void fragment() {
	int mask = int(round(texture(indices, UV).r * 255.0));
	if (mask == 0) {
		discard;
	}
	ALBEDO = lookup_shade(mask, SCREEN_UV);
	// Constant SHD rows are solid fire. The smoke and flame edges vary
	// with the road colour and must also reveal earlier particles.
	ALPHA = mask >= 219 ? (mask == 219 ? 0.44 : (mask == 220 ? 0.66 : 0.85))
		: (mask < 45 ? clamp((45.0 - float(mask)) / 11.0, 0.0, 1.0) : 1.0);
}
