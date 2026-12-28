// The rear axis loses its horizontal projection halfway through each
// half-turn. Use the full interpolated shell frame for airborne beams.
uniform vec4 stunt_back[8];
uniform vec4 stunt_right[8];
uniform vec4 reverse_lamps[8];
#include "air_beam.gdshaderinc"

vec3 beam_local(int i, vec3 delta) {
	vec3 back = stunt_back[i].xyz;
	vec3 right = stunt_right[i].xyz;
	return vec3(dot(delta,right),dot(delta,cross(back,right)),dot(delta,back));
}

// Two soft rear lobes. As the lamps lift, the footprint spreads and
// loses energy with the actual distance to the closer lens.
float air_rear_light(int i, vec3 delta, float spacing, float reach) {
	vec3 local = beam_local(i, delta);
	float along = local.z;
	float lateral = abs(local.x) - spacing;
	float d2 = dot(vec3(lateral, local.yz), vec3(lateral, local.yz));
	float spread = 0.85 + max(0.0, along) * 0.55;
	float edge = length(vec2(lateral, local.y + along * 0.24)) / spread;
	float lobe = smoothstep(-0.25, 0.35, along) * (1.0 - smoothstep(0.2, 1.55, edge));
	return lobe * (1.0 - smoothstep(0.0, reach * reach, d2)) / (1.0 + 0.38 * d2);
}
