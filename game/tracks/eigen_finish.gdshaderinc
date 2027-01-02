#include "res://tracks/eigen_glass.gdshaderinc"

// World-space sky, a dark horizon and two narrow bands of reflected light.
// Shared by the rotating showroom and every racing viewport, with no extra
// camera or screen readback. The course applies its local lights afterwards.
vec3 reflected_sky(vec3 r, bool dark) {
	float h = r.y + 0.045*sin(r.x*14.0) + 0.025*sin(r.z*23.0);
	vec3 sky = mix(vec3(0.98,0.96,0.86),vec3(0.24,0.53,0.91),smoothstep(0.04,0.90,h));
	vec3 ground = mix(vec3(0.32,0.28,0.25),vec3(0.045,0.065,0.11),smoothstep(-0.74,0.0,h));
	// Low light also catches nearly vertical glass facing the road.
	ground += vec3(0.27,0.32,0.38)*(1.0-smoothstep(0.025,0.16,abs(h+0.38+0.13*r.x)));
	vec3 env = mix(ground,sky,smoothstep(0.015,0.095,h));
	float band = abs(dot(r,vec3(0.48,0.73,-0.48))-0.46);
	float streak = 1.0-smoothstep(0.035,0.09,band);
	streak += 0.48*(1.0-smoothstep(0.006,0.024,abs(band-0.125)));
	return env*(dark ? vec3(0.42,0.58,0.80) : vec3(1.0)) + vec3(0.75,0.86,1.0)*streak;
}

// Treat the atlas as livery. Replace large airbrushed highlights on sheet
// metal with flat pigment, retaining coloured markings, seams and badges.
vec3 body_pigment(vec3 rgb, vec2 st) {
	vec2 cell = st*vec2(16.0,8.0);
	int id = int(floor(cell.x))+16*int(floor(cell.y));
	vec2 p = fract(cell);
	if (id==17 || id==62) { return vec3(0.82,0.83,0.84); }
	if (id==26 || id==24 || id==25) { return vec3(0.95,0.61,0.022); }
	if (id==53) {
		// School Bus emergency door, rub strip and paired rear lamps.
		// Same projection as the panes and the dynamic brake overlay.
		vec2 q = vec2(abs(p.x-0.5),p.y)*64.0;
		float aa = clamp(0.5*fwidth(q.x),0.06,0.7);
		float seam = abs(max(q.x-9.4,abs(q.y-33.0)-23.5));
		float strip = max(abs(q.y-40.76)-3.4,10.0-q.x);
		vec3 yellow = vec3(0.95,0.61,0.022);
		vec3 trim = vec3(0.052,0.044,0.034);
		vec3 panel = mix(trim,yellow,smoothstep(0.20-aa,0.20+aa,min(seam,strip)));
		float handle = max(abs(q.x-6.0)-1.9,abs(q.y-33.0)-0.58);
		panel = mix(trim,panel,smoothstep(-aa,aa,handle));
		bool top = q.y<10.0;
		float x = top ? 19.8 : (q.x>19.75 ? 23.28 : 16.23);
		vec2 lens = q-vec2(x,top ? 6.8 : 40.76);
		float r = length(lens);
		vec3 glass = top ? vec3(0.97,0.58,0.07) : (x>20.0 ? vec3(0.76,0.018,0.01) : vec3(0.82,0.86,0.89));
		glass *= 0.84-0.11*lens.y;
		glass += vec3(0.48)*max(0.0,1.0-length(lens+vec2(0.55,0.9)));
		vec3 lamp = mix(glass,trim,smoothstep(2.42-aa,2.42+aa,r));
		return mix(lamp,panel,smoothstep(2.99-aa,2.99+aa,r));
	}
	if (id==36) { return vec3(0.048,0.36,0.056); }
	if (id==34 || id==48) { return vec3(0.98,0.82,0.015); }
	if (id==0 || id==20) { return vec3(0.035,0.43,0.67); }
	if (id==46 || id==81) { return vec3(0.055,0.063,0.082); }
	if (id==3) {
		// Coop's two white racing stripes, following the taper of the bonnet.
		float x = abs(p.x-0.5);
		float stripe = abs(x-(0.22+0.12*p.y));
		float aa = clamp(fwidth(x)*0.5,0.003,0.035);
		return mix(vec3(0.60,0.065,0.03),vec3(0.92),1.0-smoothstep(0.041-aa,0.041+aa,stripe));
	}
	if (id==14 || id==59) {
		// Black paint underneath the gold stripes and the rear window.
		return mix(vec3(0.05,0.052,0.065),vec3(0.87,0.61,0.10),smoothstep(0.08,0.26,rgb.r-rgb.b));
	}
	// Use hue to retain boundaries on painted panels spanning several colours.
	if (id==5 || id==6 || id==7 || id==49 || id==50 || id==51 || id==43 || id==57) {
		return mix(rgb,vec3(0.035,0.43,0.67),smoothstep(0.13,0.26,rgb.b-rgb.r));
	}
	if (id==84 || id==85 || id==86 || id==87 || id==16 || id==2 || id==64) {
		return mix(rgb,vec3(0.55,0.058,0.031),smoothstep(0.13,0.25,rgb.r-rgb.g));
	}
	return rgb;
}

// Bug's continuous curved panels have their own UVs. Distances are in
// model units, so the seals stay the same width around each opening.
float bug_window(vec2 st, float panel) {
	if (panel<0.5) {
		return pane_distance(st*vec2(26.,12.),vec4(1.0,3.65,25.,11.25),1.25);
	}
	if (panel<1.5) {
		vec2 p = st*vec2(35.,12.);
		float door = pane_distance(p,vec4(1.05,3.15,16.3,11.38),1.38);
		float quarter = pane_distance(p,vec4(17.65,3.15,31.25,11.18),2.7);
		return min(quarter,max(door,0.12-abs(p.x-5.0+1.55*st.y)));
	}
	return pane_distance(st*vec2(26.,16.),vec4(2.6,6.1,23.4,14.4),3.1);
}

// The geometry stores surface IDs in UV2, and material IDs in vertex alpha.
// Never write ALPHA: the windows, frames and recessed hubs all occlude.
vec3 vehicle_finish(vec3 base, vec2 st, vec2 surface, vec4 ink, vec3 n, vec3 eye, bool wheel, bool dark, bool sprayed,
		out vec2 glass_edges) {
	// Signed window distance and lamp radius are also the masks used by
	// snow, dirt, ash and wipers. Evaluate each atlas outline only once.
	glass_edges = vec2(100.0);
	vec3 r = reflect(-eye,n);
	vec3 sun = normalize(vec3(-0.47,0.81,-0.35));
	float diffuse = 0.65+0.14*n.y+0.26*max(0.0,dot(n,sun));
	float rim = pow(1.0-clamp(dot(n,eye),0.0,1.0),4.0);
	if (surface.x>3.5) {
		vec3 env = reflected_sky(r,dark);
		if (surface.x>4.5) {
			return dark ? vec3(1.78,1.67,1.28) : ink.rgb*(0.62+0.46*env)+0.13*rim;
		}
		float d = bug_window(st,surface.y);
		glass_edges.x = d;
		float aa = clamp(0.5*fwidth(d),0.03,0.38);
		vec3 paint = ink.rgb*diffuse+env*(0.105+0.34*rim);
		vec3 glass = vec3(0.018,0.05,0.089)+env*vec3(0.38,0.49,0.59)*(0.86+0.45*rim);
		paint = mix(paint,vec3(0.027,0.034,0.045),1.0-smoothstep(0.34-aa,0.34+aa,d));
		return mix(paint,glass,1.0-smoothstep(-aa,aa,d));
	}
	if (wheel || surface.x>1.5) {
		if (ink.a<0.375) { return ink.rgb*diffuse; }
		if (ink.a>0.875 && !wheel) {
			return ink.rgb*diffuse+reflected_sky(r,dark)*(0.105+0.34*rim);
		}
		if (ink.a>0.875) {
			// Sipes turn with the tread. Fade them before they alias at race distances.
			float path = st.x*48.0 + abs(st.y-0.5)*2.1;
			float cut = (1.0-smoothstep(0.025,0.12,abs(fract(path)-0.5)))
					*(1.0-smoothstep(0.20,0.56,fwidth(path)))*step(abs(st.y-0.5),0.42);
			return ink.rgb*diffuse*(1.0-0.54*cut)+vec3(0.055*rim);
		}
		vec3 env = reflected_sky(r,dark);
		if (ink.a<0.625) { return ink.rgb*(0.26+0.96*env)+vec3(0.16*rim); }
		return ink.rgb*(diffuse+0.36*env)+vec3(0.08*rim);
	}
	vec3 env = reflected_sky(r,dark);
	float alignment = clamp(dot(r,sun),0.0,1.0);
	float glint = 0.34*pow(alignment,95.0)+0.10*pow(alignment,12.0);
	vec3 pigment = sprayed ? base : body_pigment(base,st);
	vec3 paint = pigment*diffuse+env*(0.105+0.34*rim)+vec3(glint);
	if (surface.y>1.5) {
		vec3 lens = headlamp_coords(st);
		glass_edges.y = lens.z;
		paint = headlamp(paint,lens,env,dark);
	} else if (surface.y>0.5) {
		glass_edges.x = glass_distance(st);
		vec2 pane = glass_mask(st,glass_edges.x);
		vec3 glass = vec3(0.018,0.050,0.089)+env*vec3(0.38,0.49,0.59)*(0.86+0.45*rim);
		paint = mix(paint,vec3(0.035,0.041,0.055),pane.y);
		paint = mix(paint,glass+vec3(glint),pane.x);
	}
	return paint;
}
