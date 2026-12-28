// The top six atlas cells hold sun projections, the lower six contact
// silhouettes. The car is already rotated in world space in both views.
uniform sampler2D vehicle_masks : filter_linear, repeat_disable;
uniform vec3 shadow_projection = vec3(0.0);

float vehicle_coverage(vec2 center, vec2 offset, float radius) {
	vec2 p = offset*shadow_projection.z;
	if (max(abs(p.x),abs(p.y))>0.46) { return 0.0; }
	vec2 cell = vec2(1.0/3.0,0.25);
	vec2 uv = (center+p)*cell;
	vec2 r = cell*radius*shadow_projection.z;
	// A soft centre-weighted footprint in metres, independent of resolution.
	float cover = texture(vehicle_masks,uv).a*4.0;
	cover += texture(vehicle_masks,uv+vec2( r.x,0.0)).a*2.0;
	cover += texture(vehicle_masks,uv+vec2(-r.x,0.0)).a*2.0;
	cover += texture(vehicle_masks,uv+vec2(0.0, r.y)).a*2.0;
	cover += texture(vehicle_masks,uv+vec2(0.0,-r.y)).a*2.0;
	cover += texture(vehicle_masks,uv+r).a;
	cover += texture(vehicle_masks,uv-r).a;
	cover += texture(vehicle_masks,uv+vec2(r.x,-r.y)).a;
	cover += texture(vehicle_masks,uv+vec2(-r.x,r.y)).a;
	return cover/16.0;
}

float vehicle_shade(int i, vec2 delta, vec4 bounds, float y, float road_y) {
	float lift = max(0.0,bounds.w-road_y);
	// Most of the track lies outside even the widest projected silhouette.
	if (lift>=12.0 || any(greaterThan(abs(delta),vec2(8.0)+lift*abs(shadow_projection.xy)))) { return 0.0; }
	vec2 center = vec2(float(i%3),float(i/3))+0.5;
	// Project each receiving fragment along the same ray as its caster.
	// On a slope, the uphill and downhill sides meet at different heights.
	vec2 projected = delta-shadow_projection.xy*(bounds.w-y);
	float sun = vehicle_coverage(center,projected,min(0.48,0.074+lift*0.058));
	sun *= 0.48*(1.0-smoothstep(0.0,12.0,lift));
	float contact = 0.0;
	if (lift<1.4) {
		contact = vehicle_coverage(center+vec2(0.0,2.0),delta,0.105+0.12*lift);
		contact *= 0.39*(1.0-smoothstep(0.0,1.4,lift));
	}
	return sun+contact*(1.0-sun);
}
