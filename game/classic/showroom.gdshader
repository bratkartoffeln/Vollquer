shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

#include "res://tracks/eigen_finish.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_disable;
uniform float shift;
instance uniform vec4 metal : source_color = vec4(0.0);
instance uniform bool tyre = false;

void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	p.x += shift * p.w;
	POSITION = p;
}

void fragment() {
	vec3 n = normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
	vec3 eye = normalize(mat3(INV_VIEW_MATRIX)*VIEW);
	if (dot(n,eye)<0.0) { n = -n; }
	vec3 paint = texture(skin,UV,-0.55).rgb;
	vec2 surface = metal.a>0.0 ? vec2(2.0,0.0) : UV2;
	vec4 ink = metal.a>0.0 ? vec4(metal.rgb,metal.r<0.15 ? 0.25 : 0.5) : COLOR;
	vec2 edges;
	ALBEDO = vehicle_finish(paint,UV,surface,ink,n,eye,tyre,false,false,edges);
}
