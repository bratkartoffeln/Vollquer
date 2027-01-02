// The signed UV scales account for reversed original atlas cells.
instance uniform vec4 front_sweep = vec4(0.0);
instance uniform vec4 rear_sweep = vec4(0.0);
instance uniform vec4 wiper_arc = vec4(0.0);
instance uniform vec4 wiper_trace = vec4(0.0);

float wiped_sector(vec2 q, vec2 arc) {
	float radius = length(q);
	if (radius<0.1 || radius>1.08) { return 0.0; }
	float angle = atan(q.y,q.x);
	float limit = mix(arc.x,arc.y,wiper_trace.x);
	float aa = clamp(0.55*fwidth(radius),0.009,0.068);
	float crumbs = textureLod(coat_grain,coat_position*3.2,0.0).r-0.5;
	float edge = min(min(radius-0.18,1.0-radius),radius*min(angle-arc.x,limit-angle));
	edge += crumbs*0.055;
	// Fine concentric streaks trail the rubber, leaving a little moisture.
	float stripe = (sin(radius*93.0)+0.6*sin(radius*52.0+1.3))*(1.0-smoothstep(0.012,0.056,aa));
	float fresh = 1.0-smoothstep(0.0,0.23,abs(angle-mix(arc.x,arc.y,wiper_trace.y)));
	return smoothstep(-aa,aa,edge)*(0.92+0.016*stripe-0.045*crumbs+0.03*fresh);
}

float wiped_glass(vec2 st, vec2 surface) {
	// Bug's front, rear and side have separate panels with overlapping UVs.
	bool bug = surface.x>3.5;
	if (bug && surface.y>0.5 && surface.y<1.5) { return 0.0; }
	vec2 front = (st-front_sweep.xy)*front_sweep.zw;
	bool outside = abs(front.y)>1.1 || front.x>1.1 || front.x< -wiper_trace.z-1.1;
	bool rear = bug ? surface.y>1.5 : outside;
	vec4 screen_fit = rear ? rear_sweep : front_sweep;
	if (screen_fit.z==0.0) { return 0.0; }
	vec2 p = (st-screen_fit.xy)*screen_fit.zw;
	vec2 arc = rear ? wiper_arc.zw : wiper_arc.xy;
	float stride = rear ? wiper_trace.w : wiper_trace.z;
	float clear = wiped_sector(p,arc);
	if (stride>0.0) {
		vec2 second = p+vec2(stride,0.0);
		if (rear) { second.x = -second.x; }
		clear = max(clear,wiped_sector(second,arc));
	}
	return clear;
}
