shader_type spatial;
render_mode world_vertex_coords, specular_disabled, cull_disabled;

// UV measures lateral offset and distance along the original way in metres.
// UV2.x is half the clear distance between the inner faces of the rails.
varying flat int part;
varying vec2 world;

void vertex() {
	part = int(round(255.0 * COLOR.r));
	world = VERTEX.xz;
}

float fleck(vec2 cell) {
	vec3 v = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z) - 0.5;
}

float band(float distance_m, float radius, float aa) {
	return 1.0 - smoothstep(radius - aa, radius + aa, abs(distance_m));
}

vec3 track_bed(float rail, float along, vec2 aa, float grain) {
	vec3 stone = vec3(100, 92, 83) * (1.0 + grain * 0.58);
	// Each sleeper keeps its shade as it curves around the track. Fade
	// the pattern towards its average before the spacing goes subpixel.
	float slot = floor(along / 0.62 + 0.5);
	float y = along - slot * 0.62;
	float ends = 1.0 - smoothstep(0.53 - aa.x, 0.53 + aa.x, rail);
	float detail = 1.0 - smoothstep(0.055, 0.22, aa.y);
	float sleeper = mix(0.39, band(y, 0.12, aa.y), detail) * ends;
	float shade = band(y - 0.025, 0.14, aa.y) * ends * detail;
	vec3 concrete = vec3(159, 151, 134) * (1.0 + 0.14 * fleck(vec2(slot, 3.0)) + grain * 0.11);
	concrete *= 1.0 - 0.24 * smoothstep(0.085, 0.125, y) * detail;
	vec3 bed = mix(stone * (1.0 - shade * 0.32), concrete, sleeper);
	// Darken below the web, then place a footplate and two clips per seat.
	bed *= 1.0 - 0.36 * band(rail, 0.115, aa.x);
	float fittings = 1.0 - smoothstep(0.014, 0.055, max(aa.x, aa.y));
	float plate = band(rail, 0.163, aa.x) * band(y, 0.087, aa.y);
	float clip = band(abs(rail) - 0.105, 0.026, aa.x) * band(y, 0.048, aa.y);
	bed = mix(bed, vec3(65, 53, 46), plate * fittings);
	return mix(bed, vec3(143, 102, 69), clip * fittings);
}

void fragment() {
	vec2 aa = max(fwidth(UV) * 0.5, vec2(0.001));
	float pixel = max(aa.x, aa.y);
	float rail = abs(UV.x) - (UV2.x + 0.035);
	float grain = 0.0;
	if (pixel < 0.07) {
		vec2 stones = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * world;
		grain = fleck(floor(stones * 14.0)) * (1.0 - smoothstep(0.012, 0.07, pixel));
		grain += fleck(floor(world * 32.0)) * 0.65 * (1.0 - smoothstep(0.004, 0.026, pixel));
	}
	vec3 tint;
	if (part == 1) {
		tint = track_bed(rail, UV.y, aa, grain);
	} else if (part == 2) {
		tint = vec3(98, 63, 45) * (1.0 + 0.18 * grain);
	} else if (part == 3) {
		// Polished running surface with darker shoulders and a grazing highlight.
		float detail = 1.0 - smoothstep(0.005, 0.04, aa.x);
		float crown = mix(0.80, band(rail, 0.028, aa.x), detail);
		float glint = 1.0 - abs(dot(VIEW, NORMAL));
		vec3 steel = vec3(194, 204, 211) + 32.0 * glint;
		tint = mix(vec3(78, 71, 66), steel, crown);
	} else if (part == 4) {
		tint = mix(vec3(63, 61, 58), vec3(28, 29, 32), band(rail, 0.070, aa.x));
	} else {
		tint = vec3(118, 116, 111) * (1.0 + 0.12 * grain);
	}
	vec3 rgb = tint / 255.0;
	ALBEDO = OUTPUT_IS_SRGB ? rgb : pow((rgb + 0.055) / 1.055, vec3(2.4));
	ROUGHNESS = part == 3 ? 0.32 : 1.0;
}
