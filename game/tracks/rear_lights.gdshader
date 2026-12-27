shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform vec4 brake_lens;
uniform vec4 reverse_lens;
uniform float centre;
uniform float rear;
uniform float tail = 0.46;
uniform bool braking;
uniform bool reversing;
varying vec3 shell;
varying float facing;

void vertex() {
	shell = VERTEX;
	facing = dot(normalize(MODELVIEW_MATRIX[2].xyz), normalize(-MODELVIEW_MATRIX[3].xyz));
}

float lens(vec2 p, vec4 rect) {
	vec2 d = abs(p - rect.xy) / rect.zw;
	float r = length(max(d - vec2(0.55), vec2(0.0))) + 0.55;
	float aa = clamp(fwidth(r), 0.06, 0.8);
	float core = 1.0 - smoothstep(0.98 - aa * 0.5, 0.98 + aa * 0.5, r);
	return core + 0.38 * (1.0 - smoothstep(0.55, 2.4, r));
}

void fragment() {
	vec2 p = vec2(abs(shell.x * 80.0 - centre), shell.y * 80.0);
	float red = lens(p, brake_lens) * (braking ? 1.0 : tail);
	float white = reversing ? lens(p, reverse_lens) : 0.0;
	float power = max(red, white);
	if (facing < -0.15 || shell.z < rear || power < 0.01) {
		discard;
	}
	vec3 colour = white > red ? vec3(0.86, 0.94, 1.0) : vec3(1.0, 0.015, 0.005);
	ALBEDO = mix(colour, vec3(1.0), max(0.0, power - 1.0) * (white > red ? 1.0 : 0.39));
	ALPHA = min(1.0, power);
}
