// Negative on all ordinary meshes. Zero leaves only the frost on the panes.
instance uniform float snow_cover = -1.0;

vec3 packed_powder(vec3 normal, float rim) {
	float light = clamp(0.58+0.42*dot(normal,vec3(-0.49,0.76,-0.43)),0.0,1.0);
	float grain = textureLod(coat_grain,coat_position*1.6,0.0).r;
	vec3 snow = mix(vec3(0.52,0.66,0.82),vec3(1.0,0.99,0.98),light);
	return snow*(0.78+0.17*smoothstep(0.0,0.65,rim)+0.10*grain);
}

vec3 winter_finish(vec3 paint, vec2 surface, vec4 ink, vec3 axis, float pane, inout float gloss) {
	// Leave lights, rubber, bumpers and brightwork clear.
	if (surface.x>4.5 || (surface.x<1.5 && surface.y>1.5 && axis.y<0.7)
			|| (surface.x>1.5 && surface.x<2.5 && ink.a<0.875)) {
		return paint;
	}
	// Reuse the noise volume of the airborne powder. Local
	// coordinates keep drifts continuous across UV seams and during stunts.
	vec3 p = coat_position*vec3(0.27,0.35,0.22)+vec3(0.14,0.73,0.31);
	float drift = textureLod(coat_grain,p,0.0).r;
	float grain = textureLod(coat_grain,p.zxy*4.3,0.0).r;
	float detail = 1.0-smoothstep(0.003,0.018,length(fwidth(p)));
	float crystal = (textureLod(coat_grain,p.yzx*14.1,0.0).r-0.5)*detail;
	float ridges = mix(drift,grain,0.28)+0.16*crystal;
	if (pane<0.0) {
		// Thin ice persists after the slipstream has lifted the loose snow.
		float edge = 1.0-smoothstep(0.0,1.7+1.6*snow_cover,-pane);
		float frost = smoothstep(0.52,0.84,ridges+edge*0.35+0.23*snow_cover);
		gloss *= 1.0-0.64*frost;
		return mix(paint,vec3(0.67,0.86,0.99)+0.13*grain,0.10+0.74*frost);
	}
	float up = smoothstep(0.02,0.93,axis.y);
	float depth = ridges+0.32*snow_cover+0.29*up-0.91;
	float aa = clamp(0.45*fwidth(depth),0.018,0.095);
	float cover = smoothstep(-aa,aa,depth)*smoothstep(0.0,0.16,snow_cover);
	cover *= smoothstep(0.05,0.72,pane);
	vec3 powder = mix(vec3(0.55,0.69,0.82),vec3(0.95,0.98,1.0),smoothstep(-0.02,0.08,depth));
	powder *= (0.78+0.21*up)*(0.91+0.17*grain+0.14*crystal);
	gloss = mix(gloss,0.055,cover);
	return mix(paint,powder,cover);
}
