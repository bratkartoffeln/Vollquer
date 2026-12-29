// The generated route shares vehicle lights, cutaways and shadows with
// terrain.gdshader. Its vertex colours tint repeating 64-pixel swatches.
uniform sampler2D blitz_lamps : filter_linear, repeat_disable;
uniform sampler2D blitz_sun : filter_nearest, repeat_disable;
uniform bool germany = false;
uniform bool german_eigen = false;
uniform bool german_mirror = false;

vec4 blitz_colour(vec4 ink, vec2 st, float tag, vec3 point, vec3 eye) {
	int tile = int(round(tag));
	if (tile >= 32) {
		int i = tile-32;
		vec2 address = vec2(float(i%4)*256.0,float(i/4)*8.0+256.0);
		vec2 letter = vec2(german_mirror ? 1.0-st.x : st.x,st.y);
		vec2 pos = address+0.5+letter*vec2(255.0,6.0);
		return vec4(ink.rgb,textureLod(atlas,pos/vec2(1024.0,512.0),0.0).a);
	}
	if (tile==22 && !german_eigen) { discard; }
	if (tile==23 && (!german_eigen || !night)) { discard; }
	vec2 pattern = st;
	if (tile==17) {
		pattern.y -= 1.24*TIME;
	}
	if (german_eigen && (tile==11 || tile==17)) {
		pattern += tile==11 ? vec2(sin(point.z*0.8+wind_time)*0.065,wind_time*0.25)
				: vec2(0.0,-1.7*wind_time);
	}
	float pixel = max(length(dFdx(pattern)),length(dFdy(pattern)))*64.0;
	float lod = mipmaps ? clamp(floor(log2(max(pixel,1.0))+0.25),0.0,4.0) : 0.0;
	vec2 base = vec2(float(tile%16),float(tile/16))*64.0;
	vec2 uv = base+fract(pattern)*64.0;
	vec3 grain = textureLod(atlas,uv/vec2(1024.0,512.0),lod).rgb;
	// Blend a second, oblique projection of natural materials. Its larger
	// patches span road sections, field boundaries and the terrain grid.
	if (tile==1 || tile==6 || tile==7 || tile==9 || tile==11) {
		vec2 layer = mat2(vec2(.82,-.57),vec2(.57,.82))*point.xz;
		layer += vec2(point.y*.49,-point.y*.87);
		if (tile==11) { layer += vec2(.15,-.31)*wind_time; }
		vec2 coarse = base+fract(layer*(tile==9 ? .14 : .069))*64.0;
		vec3 sample2 = textureLod(atlas,coarse/vec2(1024.0,512.0),max(0.0,lod-1.0)).rgb;
		grain = mix(grain,sample2,tile==9 ? .41 : .3);
	}
	vec3 normal = normalize(cross(dFdx(point),dFdy(point)));
	if (dot(normal,eye)<0.0) { normal *= -1.0; }
	float light = 0.77+0.18*normal.y+0.23*dot(normal,vec3(-0.67,0.51,0.54));
	vec3 colour = ink.rgb*grain*1.14*light;
	if (tile==16 || tile==21) {
		colour += vec3(0.17,0.24,0.35)*smoothstep(0.04,0.86,reflect(-normalize(eye),normal).y);
	}
	if (tile==11) {
		float sun = sin(point.z*2.7+sin(point.x*2.4+point.z*1.6)+point.x*0.42);
		colour += vec3(0.12,0.17,0.16)*smoothstep(0.84,1.0,sun)*grain;
	}
	if (tile==20 && (!german_eigen || night)) { discard; }
	return vec4(colour,1.0);
}

float blitz_shade(vec3 p) {
	float h = p.y*(0.045/0.021);
	vec2 pixel = (vec2(600.0,1260.0)+vec2(german_mirror ? -p.x : p.x,p.z)+vec2(0.53,-0.42)*h)*2.0;
	vec2 uv = (floor(pixel)+0.5)/3072.0;
	vec4 test = vec4(textureLod(blitz_sun,uv+vec2(0.0,1.0)/3072.0,0.0).r,
		textureLod(blitz_sun,uv+vec2(1.0)/3072.0,0.0).r,
		textureLod(blitz_sun,uv+vec2(1.0,0.0)/3072.0,0.0).r,
		textureLod(blitz_sun,uv,0.0).r)*255.0;
	vec4 occluded = smoothstep(vec4(1.0),vec4(2.7),test-(h+8.0));
	vec2 f = fract(pixel);
	return mix(mix(occluded.w,occluded.z,f.x),mix(occluded.x,occluded.y,f.x),f.y);
}
