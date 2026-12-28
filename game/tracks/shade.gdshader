shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, fog_disabled, depth_draw_never;
#include "tiles.gdshaderinc"

#include "palette.gdshaderinc"
uniform bool alpine_fog = false;
uniform bool tokyo_day = false;
uniform vec2 elevation = vec2(1.0,0.0);
varying flat float side;

void vertex() {
	VERTEX.y = projected_height(VERTEX.y, MODEL_MATRIX, elevation);
	side = sign_side(UV2,CUSTOM0.x,CAMERA_POSITION_WORLD,
			INV_VIEW_MATRIX[2].xyz,PROJECTION_MATRIX[3].w>0.5);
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
	if (mask == 0 || (alpine_fog && mask>=144 && mask<=153)) {
		discard;
	}
	ALBEDO = lookup_shade(mask, SCREEN_UV);
	ALPHA = 1.0;
	if (tokyo_day && UV.y>=0.0 && UV.y<1.0/16.0) {
		// In JAPAN the lamp halo and the cutout fence use adjacent tiles.
		int tile = int(floor(UV.x*16.0));
		if (tile==8) {
			discard;
		}
		if (tile==9) {
			ALPHA = 0.56;
		}
	}
}
