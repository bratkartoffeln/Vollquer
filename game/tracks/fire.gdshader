shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, depth_test_disabled;
#include "palette.gdshaderinc"

void fragment() {
	int mask = int(round(texture(indices, UV).r * 255.0));
	if (mask == 0) {
		discard;
	}
	ALBEDO = lookup_shade(mask, SCREEN_UV);
	ALPHA = 1.0;
}
