shader_type canvas_item;
render_mode unshaded, blend_add;

uniform int stage;
uniform float strength;
uniform bool duel;

// The same logical positions as the three lenses in Panel.start_lights.
// Use the local viewport so neither split-screen player tints the other.
float spill(vec2 delta) {
	float r2 = dot(delta,delta);
	return 0.18 + 0.38*exp(-2.2*r2) + 1.15*exp(-65.0*r2);
}

void fragment() {
	vec2 size = vec2(duel ? 640.0 : 1280.0,720.0);
	vec2 offset = (UV*size-vec2(0.5*size.x,duel ? 72.0 : 92.0))/720.0;
	vec2 step_x = vec2(34.0*(duel ? 0.9 : 1.2)/720.0,0.0);
	vec3 red = vec3(1.0,0.055,0.025)*spill(offset+step_x);
	vec3 amber = vec3(1.0,0.78,0.035)*spill(offset);
	vec3 green = vec3(0.065,1.0,0.16)*spill(offset-step_x);
	vec3 light = stage==3 ? green : (stage==2 ? mix(red,amber,0.68) : red);
	COLOR = vec4(light*strength,1.0);
}
