// Pane outlines in original 64-pixel atlas cells. Keep the same contours
// regardless of the resolution and mip level of the colour atlas.
float pane_distance(vec2 p, vec4 bounds, float radius) {
	vec2 d = abs(p - (bounds.xy + bounds.zw)*0.5) - (bounds.zw - bounds.xy)*0.5 + radius;
	return length(max(d, vec2(0.0))) + min(max(d.x,d.y),0.0) - radius;
}

float glass_distance(vec2 uv) {
	vec2 pixel = uv * vec2(1024.0,512.0);
	ivec2 cell = ivec2(floor(pixel / 64.0));
	int tile = cell.y * 16 + cell.x;
	vec2 p = mod(pixel,64.0);
	float d = 100.0;
	if (tile == 8 || tile == 70) {
		// Divided windscreen on the bus and Smoke.
		d = pane_distance(p,vec4(3.5,tile==8 ? 11.5 : 4.5,60.5,31.0),2.0);
		d = max(d,1.3-abs(p.x-32.0));
	} else if (tile == 10 || tile == 11 || tile == 53) {
		// School Bus side panels, folding door and rear emergency exit.
		if (tile == 10) {
			p.x -= p.x<17.0 ? 9.0 : (p.x<32.0 ? 25.0 : (p.x<47.0 ? 40.0 : 55.0));
		} else if (tile == 11) {
			p.x -= p.x<13.0 ? 6.5 : (p.x<28.0 ? 21.0 : (p.x<44.0 ? 36.0 : 52.5));
		} else {
			p.x = abs(p.x-32.0);
			p.x -= p.x<9.0 ? 0.0 : 16.5;
		}
		bool divided = (tile==11 && pixel.x>748.0) || (tile==53 && abs(pixel.x-352.0)<9.0);
		d = pane_distance(p,vec4(-5.0,11.0,5.0,28.5),1.0);
		if (divided) { d = max(d,1.35-abs(p.x)); }
	} else if (tile == 16 || tile == 6) {
		// Coop and Bug have a wide body-coloured centre pillar.
		if (tile == 16) {
			d = pane_distance(p,vec4(9.0,2.0,44.0,10.0),1.2);
			d = max(d,max(13.3-0.46*p.y-p.x,p.x-36.5-0.8*p.y));
			d = max(d,1.35-abs(p.x-25.5));
		} else {
			d = pane_distance(p,vec4(14.0,3.2,43.0,22.0),2.0);
			d = max(d,max(25.3-0.82*p.y-p.x,p.x-37.0-0.32*p.y));
			d = max(d,1.8-abs(p.x-27.0));
		}
	} else if (tile == 35 || tile == 60 || tile == 15 || tile == 80 || tile == 56) {
		// The coupe side windows occupy as few as five original texels.
		if (tile == 35) {
			d = max(pane_distance(p,vec4(24,1.5,44,7),0.7),30.7-p.y-p.x);
			d = max(d,0.75-abs(p.x-38.8));
		} else if (tile == 80) {
			d = max(pane_distance(p,vec4(23,1.6,45,8),0.7),31.0-p.y-p.x);
			d = max(d,0.75-abs(p.x-28.0));
		} else if (tile == 56) {
			d = max(pane_distance(p,vec4(27,0.9,53,6.6),0.65),34.2-1.1*p.y-p.x);
			d = max(d,1.0-abs(p.x-43.0));
		} else {
			d = pane_distance(p,vec4(14,0.8,39,6.1),0.65);
			d = max(d,max(19.2-p.y-p.x,p.x-33.2-0.85*p.y));
			d = max(d,0.85-abs(p.x-21.0));
		}
	} else if (tile == 38) {
		d = min(pane_distance(p,vec4(4.5,2,19,12.5),1.3),pane_distance(p,vec4(23,1.6,35,12.5),1.1));
	} else if (tile == 98) {
		d = max(pane_distance(p,vec4(10,1,21,8.5),0.9),13.3-0.55*p.y-p.x);
	} else if (tile == 82) {
		p.x = abs(p.x-32.0);
		d = pane_distance(p,vec4(5,5,18,21),1.0);
	} else if (tile == 86) {
		d = pane_distance(p,vec4(34,4,53,24),1.0);
	} else if (tile == 40) {
		d = pane_distance(p,vec4(10,9,54,42),2.0);
	} else if (tile == 42) {
		d = max(pane_distance(p,vec4(4,3,60,34),2.5),3.0+0.005*pow(abs(p.x-32.0),2.0)-p.y);
	} else if (tile == 49) {
		d = pane_distance(p,vec4(11,6,53,19),5.0);
	} else if (tile == 4 || tile == 19 || tile == 64 || tile == 83 || tile == 23) {
		vec4 pane_rect = vec4(5,2,59,22);
		if (tile==19) { pane_rect = vec4(7,4,57,26); }
		if (tile==64) { pane_rect = vec4(7,3,57,22); }
		if (tile==83) { pane_rect = vec4(4,4,60,22); }
		if (tile==23) { pane_rect = vec4(2,4,62,25); }
		d = pane_distance(p,pane_rect,4.0);
	} else if (tile==2 || tile==33 || tile==51 || tile==13 || tile==45 || tile==31 || tile==59 || tile==66) {
		d = pane_distance(p,vec4(3,3,61,29),2.0);
		if (tile==2 || tile==33 || tile==51 || tile==31) {
			float roof = tile==33 ? 7.0 : 5.0;
			d = max(d,roof-0.003*pow(abs(p.x-32.0),2.0)-p.y);
		}
	}
	return d;
}

vec2 glass_mask(vec2 uv) {
	// Glass and the slightly wider rubber seal, in atlas pixels.
	float d = glass_distance(uv);
	float aa = clamp(0.45*length(fwidth(uv*vec2(1024.0,512.0))),0.13,0.75);
	return vec2(1.0)-smoothstep(vec2(-aa),vec2(aa),vec2(d,d-0.60));
}

// Lens coordinates and distance to the rim in the original atlas cells.
// The light and the dirt mask share the same outline on a painted panel.
vec3 headlamp_coords(vec2 st) {
	vec2 pixel = st*vec2(1024.0,512.0);
	ivec2 cell = ivec2(floor(pixel/64.0));
	int tile = cell.y*16+cell.x;
	vec2 p = mod(pixel,64.0);
	p.x = abs(p.x-32.0);
	// Centre and radii of the paired lamps. The truck has one tile per side.
	vec4 lens;
	if (tile==1) { lens = vec4(23,9.5,8,8); }
	else if (tile==32) { lens = vec4(25,7,6,6); }
	else if (tile==22) { lens = vec4(19,10,6.6,6.6); p.x = abs(pixel.x-411.0); }
	else if (tile==44) { lens = vec4(21,8,7.6,4); }
	else if (tile==65) { lens = vec4(24,9,6.1,6.1); }
	else if (tile==55) { lens = vec4(21,20,6.4,6.4); }
	else if (tile==83) { lens = vec4(26,40,5,4.2); }
	else if (tile==7) { lens = vec4(0,45,19,8.4); }
	else if (tile==71 || tile==103) { lens = vec4(17,17,15,8.6); p.x = mod(pixel.x,64.0); }
	else if (tile==12) { lens = vec4(22.5,27,4,2); }
	else if (tile==41) { lens = vec4(22,8,8,4); }
	else { return vec3(0.0,0.0,100.0); }
	vec2 q = (p-lens.xy)/lens.zw;
	bool twin = tile==44 || tile==71 || tile==103;
	float d = twin ? max(abs(q.x),abs(q.y)) : length(q);
	if (twin) { q.x = abs(q.x)*2.0-1.0; }
	return vec3(q,d);
}

// Replace blurry lamp prints with a chrome rim, fluted glass and a reflector.
vec3 headlamp(vec3 paint, vec2 st, vec3 env, bool dark) {
	vec3 lens = headlamp_coords(st);
	vec2 q = lens.xy;
	float d = lens.z;
	float aa = clamp(0.45*fwidth(d),0.025,0.38);
	float ring = length(q);
	vec3 bezel = 0.23+0.84*env;
	float prism = 0.075*cos(q.x*29.0)*(1.0-smoothstep(0.04,0.22,fwidth(q.x)));
	float bulb = 1.0-smoothstep(0.04,0.47,ring);
	vec3 light = vec3(0.80,0.90,1.0)*(0.51+0.26*q.y+prism)+env*0.25+bulb*0.5;
	if (dark) { light += vec3(0.91,0.77,0.50); }
	vec3 unit = mix(light,vec3(0.045),smoothstep(0.66-aa,0.66+aa,ring));
	unit = mix(unit,bezel,smoothstep(0.79-aa,0.79+aa,d));
	return mix(unit,paint,smoothstep(1.0-aa,1.0+aa,d));
}
