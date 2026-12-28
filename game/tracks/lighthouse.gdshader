shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, fog_disabled;

uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float lens_spacing = 0.0;
uniform bool street = false;
#include "air_beam.gdshaderinc"
varying flat mat3 local_axes;
varying flat vec3 centre;

void vertex() {
	local_axes = lens_spacing>0.0 ? inverse(mat3(MODELVIEW_MATRIX)) : transpose(mat3(MODELVIEW_MATRIX));
	centre = MODELVIEW_MATRIX[3].xyz;
}

void fragment() {
	// Integrate only the part of the box between the eye and the first
	// visible surface. The chase camera can be inside either beam.
	bool ortho = PROJECTION_MATRIX[3].w>0.5;
	vec3 ray = ortho ? vec3(0.0,0.0,-1.0) : normalize(VERTEX);
	vec3 origin = ortho ? vec3(VERTEX.xy,0.0) : vec3(0.0);
	vec3 p = local_axes*(origin-centre);
	vec3 dir = local_axes*ray;
	vec3 inv = 1.0/mix(dir,vec3(0.00001),lessThan(abs(dir),vec3(0.00001)));
	vec3 extent = street ? vec3(7.0) : vec3(850.0,45.0,45.0);
	bool stunt = lens_spacing>0.0;
	if (stunt) { extent = vec3(8.0,6.0,9.5); }
	vec3 entry = min((-extent-p)*inv,(extent-p)*inv);
	float start = max(0.0,max(entry.x,max(entry.y,entry.z)));
	float depth = textureLod(scene_depth,SCREEN_UV,0.0).r;
	vec4 scene = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,mix(CLIP_SPACE_FAR,1.0,depth),1.0);
	float end = min(scene.z/(scene.w*ray.z),VERTEX.z/ray.z);
	// Near the optic the beam occupies only a fraction of the box.
	// Narrow the interval using the widest radius along this view ray.
	if (!street && !stunt) {
		float reach = max(abs(p.x+start*dir.x),abs(p.x+end*dir.x));
		float r = 0.9+0.14*min(reach,65.0)+0.035*reach;
		vec2 lo = (-r-p.yz)*inv.yz;
		vec2 hi = (r-p.yz)*inv.yz;
		start = max(start,max(min(lo.x,hi.x),min(lo.y,hi.y)));
		end = min(end,min(max(lo.x,hi.x),max(lo.y,hi.y)));
	}
	if (end<=start) { discard; }
	int steps = street ? 12 : 24;
	float step_length = (end-start)/float(steps);
	p += dir*(start+0.5*step_length)-vec3(0.0,street ? 7.0 : 0.0,0.0);
	float sum = 0.0;
	for (int i=0; i<steps; i++) {
		if (stunt) {
			float ahead = 9.5-p.z;
			float side = (abs(p.x)-lens_spacing-0.045*ahead)/(0.46+0.29*ahead);
			vec2 uv = vec2(side,air_beam_y(ahead,p.y));
			sum += exp(-3.0*dot(uv,uv))*(1.0-smoothstep(2.0,19.0,ahead))/(1.0+0.3*ahead);
			p += dir*step_length;
			continue;
		}
		float d = street ? -p.y : abs(p.x);
		float near_d = min(d,65.0);
		float width = street ? 0.25+0.47*d : 0.9+0.14*near_d+0.035*d;
		vec2 offset = street ? p.xz : p.zy;
		float beam = 1.0-smoothstep(0.01,1.0,dot(offset,offset)/(width*width));
		if (street) {
			sum += beam*(1.0-smoothstep(6.0,14.0,d))/(1.0+0.24*d);
		} else {
			sum += beam*smoothstep(1.3,2.1,d)/(width*(1.0+0.0016*d));
		}
		p += dir*step_length;
	}
	ALBEDO = street ? vec3(1.0,0.78,0.44) : vec3(1.0,0.91,0.65);
	ALPHA = stunt ? 0.35*(1.0-exp(-0.65*sum*step_length)) : 0.81*(1.0-exp(-(street ? 0.095 : 0.31)*sum*step_length));
}
