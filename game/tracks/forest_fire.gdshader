shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, fog_disabled;

uniform float clock;
instance uniform float phase;
varying vec3 local;
varying flat mat3 axes;

void vertex() {
	local = VERTEX;
	axes = transpose(mat3(MODELVIEW_MATRIX));
}

// Integrate rising tongues inside the box. The racing camera often sees
// the fire almost straight from above, where flat flame cards disappear.
void fragment() {
	vec3 ray = normalize(axes*(PROJECTION_MATRIX[3].w>0.5 ? vec3(0.0,0.0,-1.0) : VERTEX));
	float t = clock+phase;
	vec3 p = local+vec3(0.0,1.5,0.0)+ray*0.08;
	float heat = 0.0;
	for (int i=0; i<26; i++) {
		if (p.y<0.0 || p.y>3.0 || max(abs(p.x),abs(p.z))>1.5) { break; }
		float h = p.y;
		float rise = h*4.1-t*8.0;
		vec2 q = p.xz+0.12*h*sin(vec2(1.7,2.1)*h-vec2(4.2,3.8)*t);
		float noise = sin(6.2*q.x+rise)*sin(5.5*q.y-rise*0.72)
				+0.42*sin(11.0*q.x+9.0*q.y+rise*1.6);
		float fuel = 1.0-length(q)*1.12-h*0.42+0.31*noise+0.08*sin(t*9.3);
		heat += smoothstep(-0.15,0.62,fuel)*(1.0-smoothstep(2.2,3.0,h));
		p += ray*0.16;
	}
	float core = smoothstep(0.5,7.5,heat);
	ALBEDO = vec3(1.0,0.19+0.69*core,0.025+0.34*core*core);
	ALPHA = 1.0-exp(-0.47*heat);
}
