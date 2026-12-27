shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, fog_disabled;

#include "tiles.gdshaderinc"
uniform sampler2D atlas : source_color, filter_nearest_mipmap, repeat_disable;
uniform bool mipmaps = false;
// The hovercraft's solid faces (21) use palette index zero as black.
// The fan and its supports (23) still use the separate shade pass.
instance uniform bool opaque_skirt = false;
varying flat float solid_black;
uniform bool affine = false;
varying vec3 linear_uv;
uniform vec2 elevation = vec2(1.0,0.0);
uniform vec3 driver;
uniform vec2 heading;
uniform bool overview;
uniform bool cutaway = false;
varying vec3 world;
varying flat float side;

void vertex() {
	VERTEX.y = projected_height(VERTEX.y, MODEL_MATRIX, elevation);
	world = VERTEX;
	solid_black = UV2.x > 1.5 ? 1.0 : 0.0;
	side = solid_black > 0.5 ? 0.0 : dot(UV2, CAMERA_POSITION_WORLD.xz - world.xz);
	if (UV.x >= 0.0) {
		UV = frame_uv(UV, textureSize(atlas, 0));
	}
	linear_uv = vec3(UV, 1.0) * (PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0)).w;
}

void fragment() {
	if (side < 0.0) {
		discard;
	}
	bool water = UV.x < 0.0;
	vec2 uv = affine ? linear_uv.xy / linear_uv.z : UV;
	if (water) {
		uv.x += 2.0;
	}
	// The atlas uses 64-pixel tiles. Limit sampling to the current tile.
	float lod = 0.0;
	if (mipmaps) {
		vec2 pixel = uv * vec2(textureSize(atlas, 0));
		float span = max(length(dFdx(pixel)), length(dFdy(pixel)));
		lod = clamp(floor(log2(max(1.0,span))+0.5), 0.0, 5.0);
	}
	vec4 texel = textureLod(atlas, uv, lod);
	if (water) {
		float wave = sin(1.7*world.x + 2.4*world.z - 2.0*TIME) * 0.08;
		float detail = dot(texel.rgb, vec3(0.3,0.5,0.2));
		texel = vec4(mix(vec3(0.045,0.23,0.32),vec3(0.67,0.94,0.97),
			clamp(0.12 + detail + wave,0.0,1.0)),1.0);
	}
	if (texel.a < 0.5 && !opaque_skirt) {
		if (solid_black < 0.5) {
			discard;
		}
		texel.rgb = vec3(0.0);
	}
	if (!overview) {
		// Cut a sight line through roofs and upper road decks.
		vec3 rel = world - driver;
		if (cutaway && covers_driver(rel, CAMERA_POSITION_WORLD - driver)) {
			discard;
		}
		vec2 local = vec2(dot(rel.xz, heading), dot(rel.xz, vec2(-heading.y, heading.x)));
		float shadow = 1.0 - smoothstep(0.82, 1.16, length(local / vec2(2.5, 1.4)));
		texel.rgb *= 1.0 - shadow * 0.46 * (1.0 - smoothstep(0.8, 2.4, abs(rel.y)));
	}
	ALBEDO = texel.rgb;
}
