uniform sampler2D background : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D indices : filter_nearest, repeat_disable;
uniform sampler2D cube : filter_nearest, repeat_disable;
uniform sampler2D shades : source_color, filter_nearest, repeat_disable;

int background_index(vec2 screen_uv) {
	// The compatibility renderer already supplies display-space RGB.
	vec3 rgb = textureLod(background, screen_uv, 0.0).rgb;
	if (!OUTPUT_IS_SRGB) {
		rgb = mix(1.055 * pow(max(rgb, vec3(0.0)), vec3(1.0/2.4)) - 0.055,
			rgb * 12.92, lessThanEqual(rgb, vec3(0.0031308)));
	}
	ivec3 cell = min(ivec3(63), (ivec3(round(clamp(rgb,0.0,1.0) * 255.0)) + 2) / 4);
	int key = (cell.r * 64 + cell.g) * 64 + cell.b;
	return int(round(texelFetch(cube, ivec2(key % 512, key / 512), 0).r * 255.0));
}

vec3 lookup_shade(int mask, vec2 screen_uv) {
	return texelFetch(shades, ivec2(background_index(screen_uv), mask), 0).rgb;
}
