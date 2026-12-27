shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform vec3 colour;
uniform bool night = false;
uniform bool omni = false;
uniform float diameter;
uniform float intensity;
varying float facing;

void vertex() {
	vec3 centre = MODELVIEW_MATRIX[3].xyz;
	vec3 back = normalize(MODELVIEW_MATRIX[2].xyz);
	float cosine = omni ? 1.0 : dot(back, normalize(-centre));
	facing = smoothstep(-0.15, 0.16, cosine);
	if (night) {
		float tilt = 1.0 - smoothstep(0.65,0.9,normalize(MODEL_MATRIX[1].xyz).y);
		facing = max(facing,0.65*tilt);
	}
	// A high chase camera sees the lens almost edge-on.
	float overhead = 1.0 - smoothstep(0.15, 0.72, cosine);
	centre += back * (0.12 * overhead);
	centre.z += 0.14;
	// Face the eye, retaining depth testing against other vehicles and scenery.
	vec3 view = centre + vec3(VERTEX.xy * diameter * (1.0 + 0.45 * overhead), 0.0);
	POSITION = PROJECTION_MATRIX * vec4(view, 1.0);
}

void fragment() {
	vec2 offset = UV * 2.0 - 1.0;
	float r2 = dot(offset, offset);
	float halo = exp(-5.0*r2) * (1.0 - smoothstep(0.55, 1.0, r2));
	ALBEDO = colour;
	ALPHA = facing * intensity * (halo + 0.45 * exp(-28.0*r2));
}
