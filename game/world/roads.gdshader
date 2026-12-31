shader_type spatial;
render_mode world_vertex_coords, specular_disabled, cull_disabled;

// One code per triangle, packed in the red byte. Detail follows the world
// position even when a junction or a strip spans several streamed meshes.
varying flat int surface;
varying vec2 world;

void vertex() {
	surface = int(round(255.0 * COLOR.r));
	world = VERTEX.xz;
}

float fleck(vec2 cell) {
	vec3 v = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z) - 0.5;
}

// Soft aggregate at two scales. Interpolate between samples to avoid a
// screen of twinkling hard-edged pixels when driving towards the horizon.
float aggregate(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(fleck(cell), fleck(cell + vec2(1.0, 0.0)), f.x),
		mix(fleck(cell + vec2(0.0, 1.0)), fleck(cell + vec2(1.0)), f.x), f.y);
}

float pavers(vec2 p, vec2 span, vec2 footprint, bool stagger) {
	vec2 uv = p / span;
	if (stagger) {
		uv.x += 0.5 * mod(floor(uv.y), 2.0);
	}
	vec2 edge = abs(fract(uv) - 0.5);
	vec2 distance_m = (0.5 - edge) * span;
	float nearest = min(distance_m.x, distance_m.y);
	// Screen-space coverage of thin mortar lines. Fade the entire pattern
	// when a pixel spans a block rather than aliasing neighbouring rows.
	float aa = max(0.001, 0.5 * max(footprint.x, footprint.y));
	float joint = 1.0 - smoothstep(0.009 - aa, 0.009 + aa, nearest);
	float relief = 0.14 * fleck(floor(uv)) - 0.22 * joint;
	return relief * (1.0 - smoothstep(0.26, 0.8, max(footprint.x / span.x, footprint.y / span.y)));
}

void fragment() {
	vec2 footprint = fwidth(world);
	float pixel = max(footprint.x, footprint.y);
	float grain = 0.0;
	if (pixel < 0.14) {
		grain = aggregate(world * 17.0) * (1.0 - smoothstep(0.03, 0.14, pixel));
	}
	float mottling = aggregate(world * 0.58);
	vec3 tint = vec3(91, 95, 105);
	float tone = 1.0 + 0.16 * grain + 0.05 * mottling;
	if (surface == 2 || surface == 3 || surface == 7) {
		// Staggered setts, concrete plates and a finer sidewalk pattern.
		bool setts = surface == 2;
		tint = setts ? vec3(135, 121, 110) : (surface == 3 ? vec3(194, 180, 154) : vec3(178, 170, 153));
		vec2 span = setts ? vec2(0.38, 0.22) : (surface == 3 ? vec2(0.8, 0.72) : vec2(0.52, 0.36));
		tone += pavers(world, span, footprint, setts);
	} else if (surface == 4 || surface == 5) {
		tint = surface == 4 ? vec3(145, 171, 95) : vec3(190, 157, 112);
		tone += 0.10 * aggregate(world * 3.2) + 0.07 * grain;
	} else if (surface == 8 || surface == 9) {
		tint = surface == 8 ? vec3(208, 198, 178) : vec3(124, 117, 106);
	} else if (surface == 10) {
		tint = vec3(240, 235, 215);
	} else if (surface == 11) {
		tint = vec3(74, 75, 79);
	}
	vec3 rgb = tint / 255.0;
	ALBEDO = (OUTPUT_IS_SRGB ? rgb : pow((rgb + 0.055) / 1.055, vec3(2.4))) * tone;
	ROUGHNESS = 1.0;
}
