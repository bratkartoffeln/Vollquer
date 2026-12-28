// Dry grey ash settles on upward-facing panels and dulls the reflections.
instance uniform float ash_cover = 0.0;

vec3 ashen_finish(vec3 paint, vec2 st, vec2 surface, vec3 axis, bool wheel, float pane, inout float gloss) {
	if (!wheel && surface.x>4.5) { return paint; }
	vec3 p = coat_position*vec3(0.35,0.42,0.27)+vec3(0.23,0.7,0.14);
	float cloud = textureLod(coat_grain,p,0.0).r;
	float dust = textureLod(coat_grain,p.zxy*4.8,0.0).r;
	float detail = 1.0-smoothstep(0.03,0.14,length(fwidth(p)));
	float cinder = (textureLod(coat_grain,p.yzx*18.0,0.0).r-0.5)*detail;
	float up = wheel ? 0.24 : smoothstep(0.0,0.94,axis.y);
	float load = ash_cover*(0.6+0.52*up);
	float specks = mix(cloud,dust,0.48)+0.23*cinder;
	float cover = smoothstep(0.56,0.83,specks+load*0.49)*0.57+0.36*load;
	cover *= smoothstep(0.0,0.15,ash_cover);
	if (wheel) {
		cover *= 0.36+0.34*smoothstep(0.01,0.13,paint.r);
	} else if (pane<0.0) {
		cover *= 0.78;
	} else if (surface.x<1.5 && surface.y>1.5) {
		cover *= smoothstep(0.95,1.16,headlamp_coords(st).z);
	}
	vec3 ash = mix(vec3(0.22,0.205,0.20),vec3(0.61,0.59,0.56),dust+0.33*cinder);
	ash *= (0.73+0.25*up)*(0.86+0.26*cloud);
	gloss = mix(gloss,0.055,cover);
	return mix(paint,ash,cover);
}
