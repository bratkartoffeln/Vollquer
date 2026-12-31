shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler3D field : filter_linear, repeat_enable;
uniform float clock;
uniform bool night;

void fragment() {
	// Flight time from the lip under gravity. Stretch the foam as the
	// water accelerates, without restarting its phase at the panel seams.
	float drop = max(UV.y,0.0)*UV2.y;
	float flight = (sqrt(4.0+19.62*drop)-2.0)/9.81 + min(0.0,UV2.x)*0.63;
	float t = flight-clock;
	float x = UV.x;
	float band = texture(field,vec3(x*0.74,t*0.38,0.13+0.22*flight)).r;
	float u = x+0.21*(band-0.5)+0.045*sin(5.2*flight+6.0*x);
	float breaks = texture(field,vec3(u*1.84,t*0.81,flight*0.51)).r;
	float fibre = texture(field,vec3(u*3.47+0.32*breaks,t*1.32,0.32+0.17*flight)).r;
	float fleck = texture(field,vec3(u*9.0+0.47*fibre,t*3.3,0.65+0.29*flight)).r;
	// Distinct runnels split over the rock, widening into spray below.
	float lip = 1.0-smoothstep(0.0,0.29,abs(fract(UV2.x+0.5)-0.5));
	float churn = lip*smoothstep(0.06,0.22,UV.y)*(1.0-smoothstep(0.91,1.0,UV.y));
	float width = 0.56+0.16*UV.y+0.28*(band-0.5)+0.19*churn*breaks;
	float edge = 1.0-smoothstep(width-0.23,width+0.18,abs(u)+0.27*(0.5-fibre));
	float split = smoothstep(0.015,0.21,abs(u-0.14+0.14*sin(4.0*flight)+0.19*(breaks-0.5)));
	float gap = 1.0-0.89*(1.0-split)*smoothstep(0.03,0.23,UV.y)*(1.0-smoothstep(0.69,0.95,UV.y));
	gap = mix(gap,1.0,churn*fleck);
	float aeration = smoothstep(0.0,0.24,UV.y);
	float impact = smoothstep(0.82,1.0,UV.y);
	float streak = 0.27*band+0.39*fibre+0.21*fleck+0.13*breaks;
	float foam = smoothstep(0.32,0.82,streak+0.09*aeration+0.12*impact+0.18*lip*fleck);
	vec3 deep = mix(vec3(0.10,0.3,0.35),vec3(0.30,0.52,0.58),aeration);
	vec3 colour = mix(deep,vec3(0.94,0.98,1.0),foam);
	float veil = smoothstep(0.18,0.58,streak+0.10*breaks);
	ALBEDO = colour*(night ? vec3(0.22,0.34,0.51) : vec3(1.0));
	ALPHA = edge*gap*mix(0.27,0.98,veil);
}
