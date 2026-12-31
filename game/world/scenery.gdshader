shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 driver;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// One UV cell per window bay and floor. Material details disappear before
// individual panes would start sparkling at long distances.
vec3 facade(vec3 wall, float style, vec2 uv) {
	if (uv.y < 0.0) { return wall * 0.65; }
	vec2 p = fract(uv);
	vec2 d = abs(p - 0.5);
	bool timber = style == 2.0;
	vec3 trim = timber ? vec3(0.35,0.20,0.14) : wall * 0.76;
	if (p.y > 0.93 || (timber && (d.x > 0.46 || abs(d.x - d.y) < 0.024))) {
		return trim;
	}
	bool door = floor(uv.y) == 0.0 && floor(uv.x) == 0.0;
	vec3 paint = wall;
	if (door && d.x < 0.24 && p.y < 0.80) {
		paint = p.y < 0.60 ? trim * 0.68 : vec3(0.21,0.29,0.32);
	} else if (d.x < 0.22 && d.y < 0.27) {
		paint = wall * 1.08;
		if (d.x < 0.19 && d.y < 0.24 && d.x > 0.014 && abs(p.y-0.58) > 0.018) {
			paint = mix(vec3(0.13,0.19,0.22),vec3(0.36,0.48,0.53),p.y);
		}
	} else if (d.x < 0.26 && p.y > 0.19 && p.y < 0.25) {
		paint = trim;
	}
	return paint;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - driver;
	vec3 rel = world - driver;
	float t = dot(rel,eye) / max(dot(eye,eye),0.01);
	vec3 offset = rel - t * eye;
	// Always leave a clear line of sight to the player in narrow alleys.
	float radius = 1.8 * (1.0 - t) + 0.3;
	if (t > 0.0 && t < 1.0 && dot(offset,offset) < radius*radius) {
		discard;
	}
	float style = round(UV2.y);
	vec3 paint = COLOR.rgb;
	float detail = 1.0 - smoothstep(75.0,145.0,length(world - CAMERA_POSITION_WORLD));
	if (detail > 0.0 && (style == 1.0 || style == 2.0)) {
		paint = mix(paint,facade(paint,style,UV),detail);
	} else if (style == 5.0) {
		float tile = step(0.83,fract((world.x+world.z)*1.6));
		paint *= 1.0 - 0.08 * tile * detail;
	}
	ALBEDO = paint;
}
