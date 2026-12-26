shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, fog_disabled, depth_draw_never;
#include "tiles.gdshaderinc"

#include "palette.gdshaderinc"
uniform vec2 elevation = vec2(1.0,0.0);
uniform vec3 driver;
uniform bool overview;
uniform bool cutaway = true;
varying vec3 world;
varying flat float side;

void vertex() {
	VERTEX.y = projected_height(VERTEX.y, MODEL_MATRIX[3].y, elevation);
	world = VERTEX;
	side = dot(UV2, CAMERA_POSITION_WORLD.xz - world.xz);
	vec2 uv = UV.x < 0.0 ? UV + vec2(2.0,0.0) : UV;
	if (uv.y >= 0.0) {
		UV = frame_uv(uv, textureSize(indices, 0));
	}
}

void fragment() {
	if (side < 0.0) {
		discard;
	}
	// The untextured footprint should darken the rails under the train.
	int mask = UV.y < 0.0 ? 42 : int(round(texture(indices, UV).r * 255.0));
	if (mask == 0) {
		discard;
	}
	if (cutaway && !overview && covers_driver(world-driver, CAMERA_POSITION_WORLD-driver)) {
		discard;
	}
	ALBEDO = lookup_shade(mask, SCREEN_UV);
	ALPHA = 1.0;
}
