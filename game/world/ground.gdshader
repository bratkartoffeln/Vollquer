shader_type spatial;
render_mode world_vertex_coords, specular_disabled;

uniform sampler2D map : source_color, filter_linear_mipmap, repeat_disable;
varying vec2 world;

void vertex() {
	world = VERTEX.xz;
}

float noise_at(vec2 cell) {
	vec3 v = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

void fragment() {
	vec3 base = texture(map, UV).rgb;
	vec2 p = world;
	float amount = 1.0;
	float detail = 1.0 - smoothstep(0.10, 0.65, length(fwidth(p)));
	if (detail > 0.0) {
		ivec2 dims = textureSize(map, 0);
		int layer = int(round(255.0 * texelFetch(map, clamp(ivec2(UV * vec2(dims)), ivec2(0), dims - 1), 0).a));
		float grain = noise_at(floor(p * 8.0)) - 0.5;
		if (layer == 1) {
			amount += grain * 0.12 + (noise_at(floor(p * 1.5)) - 0.5) * 0.045;
		} else if (layer == 2 || layer == 3) {
			vec2 uv = p * (layer == 2 ? vec2(2.6, 4.5) : vec2(1.25, 1.4));
			uv.x += 0.5 * mod(floor(uv.y), 2.0);
			vec2 edge = abs(fract(uv) - 0.5);
			float joint = smoothstep(0.39, 0.5, max(edge.x, edge.y));
			amount += (noise_at(floor(uv)) - 0.5) * 0.15 - joint * 0.17 + grain * 0.06;
		} else if (layer == 4 || layer == 5) {
			amount += grain * 0.19 + (noise_at(floor(p * 2.0)) - 0.5) * 0.13;
		} else if (layer == 6) {
			// Break up the reflections in world space so the ripples
			// continue across tile edges and underneath bridge decks.
			vec2 cell = floor(p * 6.0) / 6.0;
			float swell = sin(cell.x * 1.6 + cell.y * 0.9 + TIME * 0.7);
			float wave = sin(cell.y * 5.2 + cell.x * 1.1 + swell * 2.7 + TIME * 1.3);
			float glint = wave * sin(cell.x * 2.8 - cell.y + TIME * 0.8) + grain * 0.4;
			amount = 0.85 + 0.08 * swell + 0.07 * wave + 0.3 * smoothstep(0.77, 1.0, glint);
		}
	}
	ALBEDO = base * mix(1.0, amount, detail);
	ROUGHNESS = 1.0;
}
