shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, depth_test_disabled;
#include "palette.gdshaderinc"

uniform bool beacon = false;
uniform float light_background = 0.0;
instance uniform float beacon_frame = 0.0;

void vertex() {
	if (beacon) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
			INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		vec2 tile = vec2(mod(beacon_frame, 4.0), floor(beacon_frame / 4.0));
		UV = (tile * 42.0 + 0.5 + UV * 41.0) / 256.0;
	}
}

void fragment() {
	int mask = int(round(texture(indices, UV).r * 255.0));
	if (mask == 0) {
		discard;
	}
	ALBEDO = lookup_shade(mask, SCREEN_UV);
	ALPHA = beacon ? 1.0 : 1.0 - light_background;
}
