shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, depth_draw_never, fog_disabled;

#include "tiles.gdshaderinc"
#include "alpine_wind.gdshaderinc"
uniform vec2 elevation = vec2(1.0,0.0);
uniform float wind_time;
uniform bool night;
uniform bool cutaway;
uniform vec3 driver;
varying float strength;

void vertex() {
	VERTEX.y = projected_height(VERTEX.y,MODEL_MATRIX,elevation);
	if (UV2.y<0.0) {
		float flip = MODEL_MATRIX[0].x;
		vec2 rest = vec2(VERTEX.x*flip,VERTEX.z);
		vec3 offset = alpine_wind(rest,-UV2.y-1.0,COLOR.a,1.0,wind_time);
		VERTEX += offset*vec3(flip,1.0,1.0);
	}
	strength = 0.92+0.08*sin(wind_time*2.7+dot(VERTEX.xz,vec2(1.6,2.1)));
	if (cutaway && covers_driver(VERTEX-driver,CAMERA_POSITION_WORLD-driver)) {
		strength = 0.0;
	}
	vec3 centre = (VIEW_MATRIX*vec4(VERTEX,1.0)).xyz;
	centre.z += 0.065;
	// Face the eye but retain normal depth testing against walls and trees.
	POSITION = PROJECTION_MATRIX*vec4(centre+vec3(UV*UV2.x,0.0),1.0);
}

void fragment() {
	float d = length(UV);
	float aa = clamp(fwidth(d)*0.55,0.01,0.14);
	float core = 1.0-smoothstep(0.16-aa,0.16+aa,d);
	float halo = exp(-4.9*d*d)*(1.0-smoothstep(0.7,1.0,d));
	float glint = exp(-115.0*d*d);
	ALBEDO = mix(COLOR.rgb,vec3(1.0,0.98,0.86),glint);
	ALPHA = strength*mix(halo*(night ? 0.54 : 0.14),1.0,core);
}
