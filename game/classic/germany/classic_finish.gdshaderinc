// Classic uses the existing swatches as small indexed-looking tiles. The
// bands across the asphalt follow each lane, including the approach ramps.
// Material IDs come from Model and the three mountain road tags in Road.
vec3 classic_surface(vec3 ink, vec2 st, int tag, vec3 point, vec3 eye) {
	bool road = tag==24 || tag==25 || tag==28;
	int tile = road ? (tag==25 ? 2 : 1) : tag;
	vec3 n = normalize(cross(dFdx(point),dFdy(point)));
	if (dot(n,eye)<0.0) { n *= -1.0; }
	float top = max(0.0,n.y);
	// A small number of light levels gives walls, gables and crowns a
	// clear silhouette without projecting the detailed scenery shadow map.
	float light = .72+.08*round(3.0*top+dot(n.xz,vec2(-1.6,1.3)));
	vec2 uv = tag==28 ? st*.2 : st;
	if (tile==17) { uv.y -= floor(TIME*9.0)*.125; }
	if (tile==11 || tile==26) {
		// Scroll two scales of the same low-resolution water tile.
		vec2 water = point.xz*vec2(german_mirror ? -2.0 : 2.0,3.0);
		vec2 tide = vec2(0.0,floor(TIME*4.0));
		vec2 a = floor(mod(water+tide,64.0));
		vec2 b = floor(mod(water.yx*.53-tide,64.0));
		float tone = textureLod(atlas,(vec2(704.5,.5)+a)/1024.0,0.0).b;
		tone += textureLod(atlas,(vec2(704.5,.5)+b)/1024.0,0.0).b;
		float band = clamp(round((tone-1.42)*23.0)/8.0,0.0,1.0);
		return mix(vec3(.012,.19,.28),vec3(.055,.71,.79),band)+step(.98,band)*.17;
	}
	if (tile==27) { return vec3(.79,.94,.98); }
	float grain = 1.0;
	if (tile==2) {
		// Large staggered setts with just three values. A common origin
		// keeps the joints continuous from the road to the market square.
		vec2 stones = point.xz*vec2(german_mirror ? -1.5 : 1.5,2.25);
		float span = max(length(dFdx(stones)),length(dFdy(stones)));
		stones.x += mod(floor(stones.y),2.0)*.5;
		vec2 seam = fract(stones);
		float tone = mod(floor(stones.x)+floor(stones.y)*2.0,3.0)==0.0 ? 1.04 : .97;
		if (seam.x<.065 || seam.y<.09) { tone = .86; }
		grain = mix(tone,.97,smoothstep(.08,.27,span));
	} else if (tile>0 && tile<19 && tile!=16) {
		// Pick one texel per block. Keep brick joints and planks aligned
		// with the grid and respect the menu's mip setting in the distance.
		float span = 64.0*max(length(dFdx(uv)),length(dFdy(uv)));
		float lod = mipmaps ? clamp(floor(log2(max(1.0,span))+.5),0.0,4.0) : 0.0;
		float step_px = max(2.0,exp2(lod));
		vec2 cell = floor(fract(uv)*64.0/step_px)*step_px;
		vec2 base = 64.0*vec2(float(tile%16),float(tile/16));
		float tone = textureLod(atlas,(base+cell+.5)/1024.0,lod).g;
		grain = clamp(1.0+round((tone-.81)*20.0)*.07,.58,1.33);
	}
	vec3 col = ink;
	if (tile==1 && ink.r<.57) {
		float lane = abs(fract(st.x/.84)-.5);
		float verge = smoothstep(.23,.5,lane);
		col = ink*vec3(.57,.58,.61)+verge*.19;
		if (road && map_y>25.0) {
			col *= vec3(.77,.8,.85);
			if (tag==28) { col = vec3(.42,.27,.15); }
		}
	} else if (tile==6 || tile==7 || tile==9) {
		// Adjacent ground tiles share vertex colours along their edge.
		float grass = smoothstep(-.02,.08,ink.g-ink.r);
		col = ink*mix(vec3(.91,.78,.62),vec3(.46,.79,.37),grass);
		grain = 1.0+(grain-1.0)*1.5;
	} else if (tile==8) {
		col = ink*vec3(.64,.91,.50);
	} else if (tile==12 || tile==18) {
		col = ink*vec3(1.18,1.04,.49);
	} else if (tile==16 || tile==21) {
		col = vec3(.09,.16,.23)+.25*ink;
		if (tile==21 && max(abs(st.x-.5),abs(st.y-.5))>.45) { col = vec3(.72,.67,.55); }
	} else if (tile==2) {
		col = ink*vec3(.89,.84,.79);
	} else if (tile==5 || tile==14 || tile==3) {
		col = ink*vec3(1.03,.82,.68);
	}
	// Match the pale, grooved surface on Yodel Peaks. Snow and wet
	// patches are part of the road, with no second layer or reflections.
	float height = map_y*(.045/.021);
	if (height>97.0 && (road || (top>.42 && tile!=16 && tile!=21))) {
		float lane = tile==1 ? st.x/.84 : st.x;
		float track = road ? step(.33,abs(fract(lane)-.5)) : 0.0;
		vec3 snow = vec3(.89,.93,.95)-.19*track;
		col = mix(col,snow,smoothstep(97.0,111.0,height));
		grain = .65+.35*grain;
	}
	return round(clamp(col*light*grain,0.0,1.0)*31.0)/31.0;
}
