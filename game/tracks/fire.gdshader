shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, depth_test_disabled;
#include "palette.gdshaderinc"

uniform sampler2D layers : filter_nearest, repeat_disable;
uniform sampler2D warnings : filter_nearest, repeat_disable;
uniform sampler2D sparks : filter_nearest, repeat_disable;
uniform sampler2D remap : filter_nearest, repeat_disable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
// Set to zero for the unmodified Windows SHD result.
uniform float light_background : hint_range(0.0, 1.0) = 0.18;

vec4 entry(int id) {
	return texelFetch(layers, ivec2(id % 256, id / 256), 0);
}

int sample_mask(int tile, vec2 uv) {
	if (tile >= 66) {
		int side = textureSize(warnings,0).x/3;
		ivec2 pos = ivec2((tile-66)*side,0) + ivec2(uv * float(side));
		return int(round(texelFetch(warnings, pos, 0).r * 255.0));
	}
	if (tile < 56) {
		int side = textureSize(indices,0).x/4;
		ivec2 pos = ivec2(tile % 4, tile / 4) * side + ivec2(uv * float(side));
		return int(round(texelFetch(indices, pos, 0).r * 255.0));
	}
	// DIVSPR uses two 33x33 stars and two rows of four 42x42 lights.
	ivec2 origin = tile == 56 ? ivec2(0,148) : ivec2(33,84);
	int width = 33;
	if (tile >= 58) {
		int frame = tile - 58;
		origin = ivec2(frame % 4, frame / 4) * 42;
		width = 42;
	}
	int scale = textureSize(sparks,0).x/256;
	return int(round(texelFetch(sparks, origin*scale + ivec2(uv * float(width*scale)), 0).r * 255.0));
}

void fragment() {
	float z = textureLod(scene_depth, SCREEN_UV, 0.0).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.0-1.0, mix(CLIP_SPACE_FAR,1.0,z), 1.0);
	float limit = -view.z / view.w;
	int base = -1;
	ivec2 key = ivec2(0);
	ivec2 previous = ivec2(0);
	int front = -1;
	ivec2 span = ivec2(round(UV2));
	vec4 ids = vec4(0.0);
	for (int i = 0; i < span.y; i++) {
		if (i % 4 == 0) {
			ids = entry(span.x + i / 4);
		}
		int offset = int(ids[i % 4]) * 2;
		vec4 shape = entry(offset);
		vec2 info = entry(offset + 1).xy;
		if (info.y > limit) {
			continue;
		}
		vec2 local = (UV - shape.xy) * shape.zw + 0.5;
		if (any(lessThan(local, vec2(0.0))) || any(greaterThanEqual(local, vec2(1.0)))) {
			continue;
		}
		int mask = sample_mask(int(info.x), local);
		if (mask == 0) {
			continue;
		}
		if (base < 0) {
			base = background_index(SCREEN_UV);
		}
		// 0x4559b2 reads the previous destination index as the low byte.
		previous = key;
		front = int(info.x);
		key = ivec2(base, mask);
		base = int(round(texelFetch(remap, key, 0).r * 255.0));
	}
	if (base < 0) {
		discard;
	}
	ALBEDO = texelFetch(shades, key, 0).rgb;
	ALPHA = 1.0;
	// Stars and LIGHT sprites only. Tiles 58..65 are the police beacons.
	// If another particle is behind the light, reveal that layer instead
	// of punching a hole through it to the opaque scene.
	if (front == 56 || front == 57 || front >= 66) {
		if (previous.y != 0) {
			ALBEDO = mix(ALBEDO, texelFetch(shades, previous, 0).rgb, light_background);
		} else {
			ALPHA = 1.0 - light_background;
		}
	}
}
