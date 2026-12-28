// The rear axis loses its horizontal projection halfway through each
// half-turn. Use the full interpolated shell frame for airborne beams.
uniform vec4 stunt_back[8];
uniform vec4 stunt_right[8];

vec3 beam_local(int i, vec3 delta) {
	vec3 back = stunt_back[i].xyz;
	vec3 right = stunt_right[i].xyz;
	return vec3(dot(delta,right),dot(delta,cross(back,right)),dot(delta,back));
}
