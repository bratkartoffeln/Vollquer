shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, fog_disabled;

uniform sampler3D density_field : filter_linear, repeat_enable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float sky_light = 0.0;
uniform bool alpine_fog = false;
uniform vec3 wind;
#include "beam_frame.gdshaderinc"
uniform int car_count = 0;
uniform vec4 headlights[8];
uniform vec4 rear_lamps[8];
uniform vec4 rear_axes[8];
uniform int flash_count = 0;
uniform vec4 blast_lights[8];
varying flat vec3 centre;
varying flat float radius;
varying flat mat3 to_local;
varying flat vec2 phase;
varying flat vec4 tint;

vec3 illumination(vec3 p) {
	vec3 light = vec3(0.0);
	for (int i=0; i<car_count; i++) {
		vec3 rel = p-headlights[i].xyz;
		vec2 axis = vec2(0.0,-1.0);
		bool airborne = stunt_back[i].w>0.5;
		if (airborne) {
			rel = beam_local(i,rel);
		} else {
			axis = -normalize(rear_axes[i].xy);
		}
		float ahead = dot(rel.xz,axis);
		if (ahead>0.0 && ahead<19.0) {
			float side = abs(dot(rel.xz,vec2(axis.y,-axis.x)));
			float spread = 0.9+ahead*0.30;
			float beam = 1.0-smoothstep(0.0,spread,abs(side-headlights[i].w));
			beam *= airborne ? air_beam_height(ahead,rel.y) : 1.0-smoothstep(1.0,3.0+0.38*ahead,abs(rel.y));
			light += vec3(0.52,0.46,0.34)*beam*(1.0-smoothstep(2.0,19.0,ahead));
		}
		if (airborne) {
			float red = air_rear_light(i,p-rear_lamps[i].xyz,rear_lamps[i].w,3.2);
			float white = air_rear_light(i,p-reverse_lamps[i].xyz,reverse_lamps[i].w,4.7);
			light += vec3(0.43,0.025,0.008)*rear_axes[i].z*red+vec3(0.24,0.28,0.32)*rear_axes[i].w*white;
			continue;
		}
		float rear = 1.0-smoothstep(0.3,4.0,length(p-rear_lamps[i].xyz));
		light += rear*(vec3(0.43,0.025,0.008)*rear_axes[i].z+vec3(0.24,0.28,0.32)*rear_axes[i].w);
	}
	for (int i=0; i<flash_count; i++) {
		vec4 fire = blast_lights[i];
		float glow = (1.0-smoothstep(0.05,1.6,fire.w))*(1.0-smoothstep(0.0,12.0,length(p-fire.xyz)));
		light += glow*vec3(0.92,0.31,0.045);
	}
	return light;
}

void vertex() {
	centre = MODELVIEW_MATRIX[3].xyz;
	radius = length(MODEL_MATRIX[0].xyz);
	to_local = inverse(mat3(MODELVIEW_MATRIX));
	phase = COLOR.rg;
	tint = INSTANCE_CUSTOM;
	tint.rgb += sky_light*vec3(0.38,0.43,0.48);
	tint.rgb += illumination(MODEL_MATRIX[3].xyz);
}

void fragment() {
	// Intersect the view ray with the ellipsoid, then stop at opaque
	// geometry. This also handles a camera inside the cloud.
	bool ortho = PROJECTION_MATRIX[3].w>0.5;
	vec3 ray = ortho ? vec3(0.0,0.0,-1.0) : normalize(VERTEX);
	vec3 origin = ortho ? vec3(VERTEX.xy,0.0) : vec3(0.0);
	vec3 start = to_local*(origin-centre);
	vec3 dir = to_local*ray;
	float a = dot(dir,dir);
	float b = dot(start,dir);
	float disc = b*b-a*(dot(start,start)-1.0);
	if (disc<=0.0) { discard; }
	float z = textureLod(scene_depth,SCREEN_UV,0.0).r;
	vec4 scene = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,mix(CLIP_SPACE_FAR,1.0,z),1.0);
	float limit = scene.z/(scene.w*ray.z);
	float first = max(0.0,(-b-sqrt(disc))/a);
	float last = min(limit,(-b+sqrt(disc))/a);
	if (last<=first) { discard; }
	int steps = alpine_fog ? 16 : 8;
	float step_length = (last-first)/float(steps);
	vec3 p = start+dir*(first+0.5*step_length);
	vec3 motion = vec3(phase.y,-0.42*phase.x,0.31*phase.y);
	float density = 0.0;
	float lit = 0.0;
	vec3 sample_pos = p*0.53+motion;
	vec3 increment = dir*step_length*0.53;
	if (alpine_fog) {
		// Adjacent volumes share a continuous field in world coordinates.
		vec3 eye_pos = origin+ray*(first+0.5*step_length);
		sample_pos = ((INV_VIEW_MATRIX*vec4(eye_pos,1.0)).xyz+wind)/26.0;
		increment = mat3(INV_VIEW_MATRIX)*ray*step_length/26.0;
	}
	for (int i=0; i<steps; i++) {
		float n = textureLod(density_field,sample_pos,0.0).r;
		sample_pos += increment;
		float sample_density = smoothstep(0.25,0.72,n)*(1.0-smoothstep(0.12,1.0,dot(p,p)));
		density += sample_density;
		lit += sample_density*(0.75+0.4*n+0.18*p.y);
		p += dir*step_length;
	}
	ALBEDO = tint.rgb*lit/max(0.001,density);
	ALPHA = 1.0-exp(-tint.a*density*step_length/(alpine_fog ? 1.0 : radius));
}
