shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float clock;
uniform vec3 tint : source_color;
varying float opacity;

void vertex() {
	// Each emitter spans the wet part of its impact edge. Project the jet
	// velocity onto the screen so streaks shorten at the top of the arc.
	vec4 seed = INSTANCE_CUSTOM;
	vec3 span = MODELVIEW_MATRIX[0].xyz;
	vec3 up = MODELVIEW_MATRIX[1].xyz;
	vec3 flow = MODELVIEW_MATRIX[2].xyz;
	float strength = length(up);
	float speed = mix(2.0, 7.0, seed.w)*strength;
	float life = 2.0*speed/9.81;
	float age = fract((clock+MODEL_MATRIX[3].z)/life+seed.y);
	float t = age*life;
	vec3 velocity = flow*mix(1.0, 3.6, seed.z)+normalize(span)*sin(TAU*seed.y);
	vec3 p = MODELVIEW_MATRIX[3].xyz+span*(seed.x-0.5)+flow*0.8;
	p += velocity*t+normalize(up)*(speed-4.905*t)*t;
	vec2 drift = (velocity+normalize(up)*(speed-9.81*t)).xy;
	vec2 axis = drift/max(length(drift),0.001);
	float width = mix(0.016,0.046,seed.y);
	vec2 corner = UV*2.0-1.0;
	p.xy += vec2(-axis.y,axis.x)*corner.x*width+corner.y*(axis*width+0.012*drift);
	opacity = sin(PI*age);
	POSITION = PROJECTION_MATRIX*vec4(p,1.0);
}

void fragment() {
	vec2 offset = UV*2.0-1.0;
	ALBEDO = tint;
	ALPHA = opacity*(1.0-smoothstep(0.04,1.0,dot(offset,offset)));
}
