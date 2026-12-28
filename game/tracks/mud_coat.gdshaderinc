// Left and right tyre loads, bottom and inverse height of the shell.
instance uniform vec4 mud_cover = vec4(0.0);

vec3 muddy_finish(vec3 paint, vec2 st, vec2 surface, vec3 normal, bool wheel, float pane, bool dusty, inout float gloss) {
	if (!wheel && surface.x>4.5) {
		return paint;
	}
	vec3 p = coat_position;
	float amount = mix(mud_cover.x,mud_cover.y,smoothstep(-0.74,0.74,p.x));
	float height = clamp((p.y-mud_cover.z)*mud_cover.w,0.0,1.0);
	// Wheel spray trails towards the rear. Large streaks break into flecks
	// higher on the doors and a scattering of drops across the roof.
	vec3 q = vec3(p.x,p.y-0.29*p.z,p.z)*vec3(0.31,0.56,0.21);
	float smear = textureLod(coat_grain,q+vec3(0.37,0.18,0.62),0.0).r;
	float flecks = textureLod(coat_grain,p.zxy*1.52,0.0).r;
	float detail = 1.0-smoothstep(0.02,0.08,length(fwidth(p)));
	float grit = mix(0.5,textureLod(coat_grain,p.yzx*4.6,0.0).r,detail);
	float low = wheel ? 0.88 : 1.0-smoothstep(0.04,0.78,height);
	float dirt = mix(flecks,smear,0.30+0.38*low)+0.23*(grit-0.5);
	float edge = dirt+0.32*amount+0.22*low-0.895;
	float aa = clamp(0.52*fwidth(edge),0.016,0.115);
	float cover;
	if (dusty) {
		// Fine powder settles across the roof. More distinct streaks
		// collect along the sills and behind the wheels.
		float spread = aa+0.17*(1.0-low);
		float film = amount*(0.16+0.30*dirt+0.16*low);
		cover = film+(0.16+0.18*low)*smoothstep(-spread,spread,edge)*smoothstep(0.0,0.22,amount);
	} else {
		cover = smoothstep(-aa,aa,edge)*smoothstep(0.0,0.18,amount);
	}
	if (!wheel) {
		if (pane<0.0 && !dusty) {
			// Droplets on glass merge into a thin film between wipes.
			float drops = smoothstep(0.57-aa,0.63+aa,dirt+0.27*amount);
			cover = (0.23+0.58*drops)*smoothstep(0.0,0.6,amount);
		}
		if (surface.x<1.5 && surface.y>1.5) {
			cover *= smoothstep(0.98,1.15,headlamp_coords(st).z);
		}
	} else {
		cover *= 0.69;
	}
	vec3 clay = mix(vec3(0.18,0.084,0.038),vec3(0.55,0.34,0.17),0.6*smear+0.4*grit);
	if (dusty) {
		clay = mix(vec3(0.45,0.26,0.11),vec3(0.86,0.66,0.37),0.55*flecks+0.45*grit);
	}
	clay *= (0.72+0.28*max(normal.y,0.0))*(0.78+0.22*smoothstep(-0.015,0.055,edge));
	// Retain the recessed tread and the gaps between spokes under the mud.
	if (wheel) { clay *= 0.48+0.52*smoothstep(0.01,0.14,paint.r); }
	gloss = mix(gloss,0.14,cover);
	return mix(paint,clay,cover);
}
