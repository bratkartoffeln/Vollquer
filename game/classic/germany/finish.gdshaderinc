// The generated route shares vehicle lights and shadows with
// terrain.gdshader. Its vertex colours tint repeating 64-pixel swatches.
uniform sampler2D blitz_lamps : filter_linear, repeat_disable;
uniform sampler2D blitz_sun : filter_nearest, repeat_disable;
// Older converted scenes use the original extent.
uniform vec2 blitz_origin = vec2(600.0,1260.0);
uniform bool germany = false;
uniform bool german_eigen = false;
uniform bool german_classic = false;
uniform bool german_mirror = false;

#include "res://classic/germany/classic_finish.gdshaderinc"

vec4 blitz_colour(vec4 ink, vec2 st, float tag, vec3 point, vec3 eye) {
	int tile = int(round(tag));
	if (tile >= 32) {
		int i = tile-32;
		vec2 address = vec2(float(i%4)*256.0,float(i/4)*24.0+256.0);
		vec2 letter = vec2(german_mirror ? 1.0-st.x : st.x,st.y);
		vec2 pos = address+0.5+letter*vec2(255.0,23.0);
		return vec4(ink.rgb,textureLod(atlas,pos/vec2(1024.0,1024.0),0.0).a);
	}
	if (german_classic) {
		if (tile==20 || tile==22 || tile==23) { discard; }
		return vec4(classic_surface(ink.rgb,st,tile,point,eye),1.0);
	}
	// The fountain's concentric waves belong to the basin surface itself.
	if (tile==26) {
		float d = length(st);
		float phase = d*19.0-TIME*6.2;
		float ring = smoothstep(.5,.98,sin(phase))*(1.0-smoothstep(.22,1.13,d));
		float foam = 1.0-smoothstep(.08,.38+.07*sin(phase),d);
		float wave = sin(point.x*3.1+TIME)*sin(point.z*5.4-TIME*1.7);
		return vec4(mix(ink.rgb*(.9+.08*wave),vec3(.85,.96,.96),.78*foam+.32*ring),1.0);
	}
	if (tile==27) {
		float shine = sin(st.y*33.0-TIME*14.0+st.x*8.0);
		if (st.x<0.0 && fract(st.y-TIME*2.9+st.x)>.51) { discard; }
		return vec4(mix(ink.rgb*.83,vec3(.95,.99,1.0),smoothstep(-.75,.95,shine)),1.0);
	}
	bool timber_crossing = tile==28;
	if (timber_crossing) { tile = 24; }
	bool hill_road = tile==24 || tile==25;
	if (hill_road) { tile -= 23; }
	if (tile==20 && (!german_eigen || night)) { discard; }
	if (tile==22 && !german_eigen) { discard; }
	if (tile==23 && (!german_eigen || !night)) { discard; }
	vec2 pattern = timber_crossing ? st/5.0 : st;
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
	// Keep the full mip footprint in the same swatch at tile seams.
	float border = exp2(lod)*0.5;
	vec2 uv = base+clamp(fract(pattern)*64.0,vec2(border),vec2(64.0-border));
	vec3 grain = textureLod(atlas,uv/vec2(1024.0,1024.0),lod).rgb;
	vec3 normal = normalize(cross(dFdx(point),dFdy(point)));
	if (dot(normal,eye)<0.0) { normal *= -1.0; }
	float light = 0.77+0.18*normal.y+0.23*dot(normal,vec3(-0.67,0.51,0.54));
	vec3 colour = ink.rgb*grain*1.14*light;
	// Wetness modifies the existing surface. Pattern.x spans 1.68
	// repeats on a two-lane road, so runoff gathers near either edge.
	// Use the original world height before the chase camera compresses relief.
	float storm_height = map_y*(.045/.021);
	if (hill_road && tile==1 && storm_height>53.0 && (storm_height<111.0 || timber_crossing)) {
		float wet = smoothstep(53.0,76.0,storm_height)*(1.0-smoothstep(98.0,111.0,storm_height));
		vec2 storm_pos = point.xz*vec2(german_mirror ? -1.0 : 1.0,1.0);
		float edge = timber_crossing ? abs(st.x)/5.3 : abs(st.x/0.84-1.0);
		float wash = sin(storm_pos.x*.39+storm_pos.y*.27);
		float flow = sin(storm_pos.x*1.38+sin(storm_pos.y*1.7))+cos(storm_pos.y*.91-storm_pos.x*.48+wash)+wash*.46;
		float runoff = smoothstep(71.5,75.0,storm_height)*(1.0-smoothstep(77.0,80.5,storm_height));
		float mud = smoothstep(.63,1.02,edge+flow*.16+runoff*.66);
		float pool = smoothstep(1.48,1.88,flow+.26*edge+3.0*(grain.r-.84));
		float ripple = sin(storm_pos.x*11.0+storm_pos.y*16.0+wind_time*7.0);
		float storm_sky = pow(1.0-abs(dot(normal,normalize(eye))),2.0);
		vec3 asphalt = mix(colour*.65,vec3(.41,.282,.157)*grain,mud);
		vec3 reflection = vec3(.34,.44,.53)*(.87+storm_sky*.7+ripple*.05);
		colour = mix(colour,mix(asphalt,reflection,pool*(.66-.32*mud)),wet);
		if (timber_crossing) {
			// Both axles churn the same two tracks across the road.
			float rut = abs(abs(st.y+.06*wash)-1.08);
			float tread = smoothstep(.1,.6,sin(st.x*14.0+rut*9.0));
			float dirt = 1.0-smoothstep(2.4,5.9,abs(st.y)+.65*flow-edge*.65);
			vec3 soil = vec3(.43,.285,.161)*grain*(.95+.08*flow);
			soil *= 1.0-(.20+.22*tread)*(1.0-smoothstep(.22,.42,rut));
			soil = mix(soil,reflection,.33*pool);
			colour = mix(colour,soil,dirt);
		}
	}
	// Snow settles on the upper faces of roofs, crenellations and boughs.
	if (storm_height>96.0 && tile!=11 && tile!=17 && tile!=19 && tile!=16 && tile!=21) {
		float frost = smoothstep(96.0,112.0,storm_height);
		float facing_up = smoothstep(.23,.74,normal.y);
		float speck = clamp(grain.r-.72,-.3,.24);
		float cover = clamp(facing_up+speck*.56,0.0,1.0);
		if (tile==5 || tile==8) { cover = smoothstep(.12,.48,normal.y+speck*.36); }
		if (hill_road) {
			float across = tile==1 ? st.x/.84-1.0 : st.x*3.2;
			float rut = tile==1 ? abs(abs(across)-.48)*3.2 : abs(mod(across+.18,2.1)-1.05);
			cover = .36+.53*smoothstep(.15,.43,rut+speck*.72);
		}
		vec3 powder = vec3(.83,.895,.955)*(.9+.12*normal.y+speck*.24)*light;
		colour = mix(colour,powder,cover*frost);
	}
	if (tile==16 || tile==21) {
		colour += vec3(0.17,0.24,0.35)*smoothstep(0.04,0.86,reflect(-normalize(eye),normal).y);
	}
	if (tile==11) {
		float sun = sin(point.z*3.1+sin(point.x*2.4+point.z*1.6)+point.x*.42+wind_time*.61);
		sun *= sin(point.x*1.72-point.z*.83+wind_time*.92);
		colour += vec3(.08,.11,.12)*smoothstep(.72,1.0,sun)*grain;
	}
	return vec4(colour,1.0);
}

float blitz_shade(vec3 p) {
	float h = p.y*(0.045/0.021);
	vec2 pixel = (blitz_origin+vec2(german_mirror ? -p.x : p.x,p.z)+vec2(0.53,-0.42)*h)*2.0;
	vec2 texel = 1.0/vec2(textureSize(blitz_sun,0));
	vec2 uv = (floor(pixel)+0.5)*texel;
	vec4 test = vec4(textureLod(blitz_sun,uv+vec2(0.0,1.0)*texel,0.0).r,
		textureLod(blitz_sun,uv+vec2(1.0)*texel,0.0).r,
		textureLod(blitz_sun,uv+vec2(1.0,0.0)*texel,0.0).r,
		textureLod(blitz_sun,uv,0.0).r)*255.0;
	vec4 occluded = smoothstep(vec4(1.0),vec4(2.7),test-(h+8.0));
	vec2 f = fract(pixel);
	return mix(mix(occluded.w,occluded.z,f.x),mix(occluded.x,occluded.y,f.x),f.y);
}
