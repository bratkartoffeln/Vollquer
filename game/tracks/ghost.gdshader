shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
#include "palette.gdshaderinc"

uniform int body_mask = 49;
uniform int wheel_mask = 49;
uniform sampler2D remap : filter_nearest, repeat_disable;
uniform sampler2D faces : filter_nearest, repeat_disable;
uniform int face_count = 0;
instance uniform bool wheel = false;
instance uniform vec3 mount = vec3(0.0);
varying vec3 point;
varying flat vec3 eye;

void vertex() {
	point = VERTEX + mount;
	eye = inverse(MODELVIEW_MATRIX)[3].xyz + mount;
}

void fragment() {
	// The nearest front face applies its mask after all faces behind it.
	// Only pixels already covered by the ghost need an overlap test.
	vec3 ray = point - eye;
	int base = background_index(SCREEN_UV);
	for (int i = 0; i < face_count; ++i) {
		vec4 a = texelFetch(faces, ivec2(0,i), 0);
		vec3 ab = texelFetch(faces, ivec2(1,i), 0).xyz;
		vec3 ac = texelFetch(faces, ivec2(2,i), 0).xyz;
		vec3 p = cross(ray, ac);
		float det = dot(ab, p);
		if (det <= 0.00001) { continue; }
		vec3 offset = point - a.xyz;
		float u = dot(offset, p);
		if (u < 0.0 || u > det) { continue; }
		vec3 q = cross(offset, ab);
		float v = dot(ray, q);
		if (v < 0.0 || u + v > det) { continue; }
		float depth = dot(ac, q);
		if (depth < -0.0001 * det) { discard; }
		if (depth > 0.0001 * det) {
			int mask = a.w > 0.5 ? wheel_mask : body_mask;
			base = int(round(texelFetch(remap, ivec2(base, mask), 0).r * 255.0));
		}
	}
	ALBEDO = texelFetch(shades, ivec2(base, wheel ? wheel_mask : body_mask), 0).rgb;
	ALPHA = 1.0;
}
