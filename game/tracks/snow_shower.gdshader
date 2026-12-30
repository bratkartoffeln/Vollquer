shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform vec2 centres[3];
uniform float clock;
uniform float mirror;
uniform bool night;
uniform bool december;
uniform float regional_density = -1.0;
varying float opacity;

void vertex() {
	// Recycle a box around the eye, keeping the flakes anchored in the world.
	vec3 point = MODEL_MATRIX[3].xyz;
	float phase = point.z * 1.53 + point.y;
	float weight = fract(float(INSTANCE_ID) * 0.618034);
	point.x += 2.4 * clock + 1.25 * sin(clock * 1.37) + 0.6 * sin(phase + clock * 2.2);
	point.x *= mirror;
	point.z += 0.6 * clock + 0.45 * cos(phase + clock * 1.6);
	point.y -= clock * mix(3.2, 6.4, weight);
	vec3 box = vec3(45.0, 36.0, 45.0);
	vec3 corner = CAMERA_POSITION_WORLD - box * vec3(0.5, 1.0, 0.5);
	point = corner + mod(point - corner, box);

	float radius = min(distance(point.xz, centres[0]), distance(point.xz, centres[1]));
	radius = min(radius, distance(point.xz, centres[2]));
	float density = regional_density >= 0.0 ? regional_density : 1.0 - smoothstep(25.0, 65.0, radius);
	if (december) {
		// Thin the background snow by instance, keeping individual flakes bright.
		float seed = fract(float(INSTANCE_ID)*0.75487766);
		density = max(density, 1.0 - smoothstep(0.11,0.19,seed));
	}
	vec3 view = (VIEW_MATRIX * vec4(point, 1.0)).xyz;
	float depth = -view.z;
	float range_fade = 1.0 - smoothstep(16.0, 22.5, length(point.xz - CAMERA_POSITION_WORLD.xz));
	opacity = density * range_fade * smoothstep(2.0, 6.0, depth) * mix(0.55, 0.92, weight);
	float size = mix(0.09, 0.23, weight) * clamp(depth / 10.0, 0.0, 1.0);
	view.xy += VERTEX.xy * size * vec2(1.0, 1.18);
	POSITION = PROJECTION_MATRIX * vec4(view, 1.0);
}

void fragment() {
	ALBEDO = night ? vec3(0.69, 0.81, 1.0) : vec3(1.0);
	ALPHA = opacity * (1.0 - smoothstep(0.1, 0.5, length(UV - vec2(0.5))));
}
