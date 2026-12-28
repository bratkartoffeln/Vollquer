shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, world_vertex_coords;

uniform int wake_count = 0;
uniform vec4 wake_hulls[4]; // skirt centre and stern direction in map XZ
uniform float wake_time;
uniform bool wake_night = false;
uniform bool tyre_waves = false;
uniform sampler2D tyre_mask : filter_linear, repeat_disable;
uniform vec4 ford;
varying vec2 map_position;

float foam_noise(vec2 p) {
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	vec2 c = floor(p);
	vec4 h = dot(c,vec2(1.0,137.0))+vec4(0.0,1.0,137.0,138.0);
	h = fract(h*0.1031);
	h = fract(h*h*(h+33.33)*41.19);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}

void vertex() {
	map_position = VERTEX.xz;
}

void fragment() {
	vec2 point = map_position;
	float wash = 0.0;
	float foam = 0.0;
	for (int i=0; i<wake_count; i++) {
		vec4 hull = wake_hulls[i];
		vec2 delta = point-hull.xy;
		float aft = dot(delta,hull.zw);
		float side = abs(dot(delta,vec2(hull.w,-hull.z)));
		if (aft < -5.7 || aft > 24.0 || side > 10.0) {
			continue;
		}
		// World-anchored eddies stay behind as the hull advances.
		vec2 flow = point-hull.zw*wake_time*0.86;
		float swell = foam_noise(flow*0.67);
		float eddy = foam_noise(flow*1.85+1.6*swell);
		float bubbles = foam_noise(flow*8.0+eddy);
		float froth = 0.47*eddy+0.33*bubbles+0.20*swell;
		float tail = max(0.0,aft-2.7);
		float fade = 1.0-smoothstep(2.0,21.0,tail);
		float width = 2.45+tail*0.20;
		// Rounded bow, churning cushion and a widening pair of breakers.
		float edge = length(max(vec2(side-1.42,-aft-3.1),vec2(0.0)))-1.04;
		if (aft>2.7) { edge = side-width; }
		edge += (swell+0.38*eddy-0.69)*(0.84+0.11*tail);
		float crest = 1.0-smoothstep(0.06,0.90+tail*0.06,abs(edge));
		float inside = (1.0-smoothstep(-0.15,0.76,edge))*smoothstep(-5.4,-3.9,aft);
		float churn = inside*(0.73-0.44*smoothstep(2.0,12.0,tail));
		wash = max(wash,inside*fade*(0.45+0.40*eddy));
		foam = max(foam,fade*smoothstep(0.34,0.83,froth*(churn+0.88*crest)));
	}
	vec3 churned = wake_night ? vec3(0.08,0.32,0.48) : vec3(0.18,0.78,0.89);
	vec3 white = wake_night ? vec3(0.54,0.76,0.90) : vec3(0.91,1.0,1.0);
	if (tyre_waves) {
		vec2 uv = (point-ford.xy)/ford.zw;
		if (all(greaterThan(uv,vec2(0.0))) && all(lessThan(uv,vec2(1.0)))) {
			float eddy = foam_noise(point*2.7+vec2(wake_time,-wake_time));
			vec3 wave = texture(tyre_mask,uv+vec2(0.003,0.002)*(eddy-0.5)).rgb;
			float grain = foam_noise(point*9.0+eddy);
			float crest = max(0.0,wave.g-0.39*wave.b);
			float froth = (1.45*crest+0.74*wave.r)*(0.12+0.95*grain+0.78*eddy);
			foam = max(foam,0.92*smoothstep(0.08,0.62,froth));
			wash = max(wash,min(0.72,wave.r*0.70+wave.g*0.65+wave.b*0.29));
			churned *= 1.0-0.78*wave.b;
		}
	}
	float opacity = mix(wash,1.0,foam);
	ALBEDO = mix(churned,white,foam/max(0.001,opacity));
	ALPHA = opacity;
}
