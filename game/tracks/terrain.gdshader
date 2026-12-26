shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, fog_disabled;

#include "tiles.gdshaderinc"
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec2 elevation = vec2(1.0,0.0);
uniform vec3 driver;
uniform vec2 heading;
uniform bool overview;
uniform bool cutaway = true;
uniform float mist;
varying vec3 world;
varying flat float side;

void vertex() {
	VERTEX.y = projected_height(VERTEX.y, MODEL_MATRIX[3].y, elevation);
	world = VERTEX;
	side = dot(UV2, CAMERA_POSITION_WORLD.xz - world.xz);
	if (UV.x >= 0.0) {
		UV = frame_uv(UV, textureSize(atlas, 0));
	}
}

void fragment() {
	if (side < 0.0) {
		discard;
	}
	bool water = UV.x < 0.0;
	vec4 texel = texture(atlas, water ? UV + vec2(2.0,0.0) : UV);
	if (water) {
		float wave = sin(1.7*world.x + 2.4*world.z - 2.0*TIME) * 0.08;
		float detail = dot(texel.rgb, vec3(0.3,0.5,0.2));
		texel = vec4(mix(vec3(0.045,0.23,0.32),vec3(0.67,0.94,0.97),
			clamp(0.12 + detail + wave,0.0,1.0)),1.0);
	}
	if (texel.a < 0.5) {
		discard;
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
		if (mist > 0.0) {
			float band = sin(world.z * 0.3 + TIME) + sin(world.x * 0.7 - TIME * 0.6);
			float density = smoothstep(2.0, 23.0, length(rel.xz) + 1.8 * band);
			texel.rgb = mix(texel.rgb, vec3(0.73, 0.83, 0.82), density * mist * 0.68);
		}
	}
	ALBEDO = texel.rgb;
}
