shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
#include "tiles.gdshaderinc"

uniform sampler2D background : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D indices : filter_nearest, repeat_disable;
uniform sampler2D cube : filter_nearest, repeat_disable;
uniform sampler2D shades : source_color, filter_nearest, repeat_disable;
uniform vec3 driver;
uniform bool overview;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 uv = UV.x < 0.0 ? UV + vec2(2.0,0.0) : UV;
	UV = frame_uv(uv, textureSize(indices, 0));
}

void fragment() {
	int mask = int(round(texture(indices, UV).r * 255.0));
	if (mask == 0) {
		discard;
	}
	if (!overview && world.y > driver.y + 1.3) {
		vec3 rel = world - driver;
		vec3 ray = normalize(CAMERA_POSITION_WORLD - driver);
		vec3 offset = rel - ray * dot(rel, ray);
		if (dot(offset, offset) < 20.25) {
			discard;
		}
	}
	// The compatibility renderer already supplies display-space RGB.
	vec3 rgb = textureLod(background, SCREEN_UV, 0.0).rgb;
	if (!OUTPUT_IS_SRGB) {
		rgb = mix(1.055 * pow(max(rgb, vec3(0.0)), vec3(1.0/2.4)) - 0.055,
			rgb * 12.92, lessThanEqual(rgb, vec3(0.0031308)));
	}
	ivec3 cell = min(ivec3(63), (ivec3(round(clamp(rgb,0.0,1.0) * 255.0)) + 2) / 4);
	int key = (cell.r * 64 + cell.g) * 64 + cell.b;
	int base = int(round(texelFetch(cube, ivec2(key % 512, key / 512), 0).r * 255.0));
	ALBEDO = texelFetch(shades, ivec2(base, mask), 0).rgb;
	ALPHA = 1.0;
}
