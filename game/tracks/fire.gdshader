shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, depth_test_disabled;
#include "palette.gdshaderinc"

// Each entry contains top left, inverse width and the 64x64 atlas tile.
// UV is measured in viewport pixels with the vertical stretch removed.
uniform vec4 sprites[200];
uniform int count;
uniform sampler2D remap : filter_nearest, repeat_disable;

void fragment() {
	int base = -1;
	vec3 result = vec3(0.0);
	for (int i = 0; i < count; i++) {
		vec4 sprite = sprites[i];
		vec2 local = (UV - sprite.xy) * sprite.z;
		if (any(lessThan(local, vec2(0.0))) || any(greaterThanEqual(local, vec2(1.0)))) {
			continue;
		}
		int tile = int(sprite.w);
		ivec2 pos = ivec2(tile % 4, tile / 4) * 64 + ivec2(local * 64.0);
		int mask = int(round(texelFetch(indices, pos, 0).r * 255.0));
		if (mask == 0) {
			continue;
		}
		if (base < 0) {
			base = background_index(SCREEN_UV);
		}
		// 0x4559b2 reads the last destination index as the low byte.
		ivec2 key = ivec2(base, mask);
		result = texelFetch(shades, key, 0).rgb;
		base = int(round(texelFetch(remap, key, 0).r * 255.0));
	}
	if (base < 0) {
		discard;
	}
	ALBEDO = result;
	ALPHA = 1.0;
}
