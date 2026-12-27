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
uniform int shadow_count = 0;
uniform vec4 shadow_axes[6];
uniform vec4 shadow_bounds[6];
uniform sampler2D mark_masks : filter_nearest, repeat_disable;
uniform int mark_count = 0;
uniform vec4 marks[9];
varying float map_y;
uniform bool overview;
uniform bool cutaway = false;
varying vec3 world;
varying flat float side;

void vertex() {
	map_y = VERTEX.y;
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
		// Moving meshes have a scaled up axis. Project onto static scenery only.
		vec3 up = MODEL_MATRIX[1].xyz;
		if (dot(up,up)<2.0) {
			for (int i=0; i<shadow_count; i++) {
				vec4 pose = shadow_axes[i];
				vec2 delta = world.xz - pose.xy;
				vec4 bounds = shadow_bounds[i];
				if (dot(delta,delta)>dot(bounds.xy,bounds.xy) || abs(map_y-bounds.z)>1.25) {
					continue;
				}
				vec2 local = vec2(dot(delta,pose.zw),dot(delta,vec2(pose.w,-pose.z)));
				if (all(lessThanEqual(abs(local),bounds.xy))) {
					texel.rgb *= 0.60;
					break;
				}
			}
			for (int i=0; i<mark_count; i++) {
				vec4 mark = marks[i];
				vec2 offset = world.xz-mark.xz;
				if (abs(map_y-mark.y)>0.8 || any(greaterThanEqual(abs(offset),vec2(1.8)))) {
					continue;
				}
				// Dark smoke, page 768. Keep one impression fixed on the road
				// while the clouds rise. The last two cells dissolve the edges.
				int tile = int(mark.w*153.0) >> 10;
				ivec2 cell = ivec2(tile%4,12+tile/4);
				ivec2 pixel = ivec2((offset/3.6+0.5)*64.0);
				float mask = round(texelFetch(mark_masks,cell*64+pixel,0).r*255.0);
				if (mask>0.0) {
					texel.rgb *= 1.0-clamp((45.0-mask)*0.13,0.0,0.65)*(1.0-smoothstep(26.0,50.0,mark.w));
				}
			}
		}
	}
	ALBEDO = texel.rgb;
}
