// One-based indices into the compact sheet drawn by TownFacades.
uniform int facade_slots[208];
uniform sampler2D facade_atlas : source_color, filter_linear_mipmap, repeat_disable;

vec3 facade_colour(int slot, vec2 uv, vec3 point, vec3 eye) {
	vec2 cells = uv*(vec2(textureSize(atlas,0))/64.0);
	vec2 local = fract(cells);
	vec2 sheet = vec2(textureSize(facade_atlas,0))/256.0;
	vec2 cell = vec2(float(slot%8),float(slot/8));
	vec2 pixel = cells*256.0;
	float lod = clamp(log2(max(1.0,max(length(dFdx(pixel)),length(dFdy(pixel)))))-0.35,0.0,5.0);
	float pad = exp2(ceil(lod))*0.5/256.0;
	vec2 st = (cell+clamp(local,vec2(pad),vec2(1.0-pad)))/sheet;
	vec3 paint = textureLod(facade_atlas,st,lod).rgb;
	vec3 normal = normalize(cross(dFdx(point),dFdy(point)));
	// Keep the grain on the building when elevation changes over a crest.
	vec2 metres = vec2(dot(point.xz,vec2(0.82*river_sign,0.57)),map_y*2.14+0.41*point.z);
	float patina = river_noise(metres*2.7)-0.5;
	float grain = hd_course>=2 && hd_course<=5 ? track_grain(metres*0.49,4) : 0.0;
	paint *= 0.97+0.17*patina+grain;
	if (!night) {
		// The same glazing that transmits light at night reflects the sky
		// as the car passes. Sashes, shutters and brick stay matte.
		float glass = textureLod(window_mask,uv,max(0.0,lod-1.0)).r;
		vec3 ray = reflect(-normalize(eye),normal);
		float sun = pow(max(dot(ray,normalize(vec3(-0.49,0.76,-0.43))),0.0),48.0);
		float sky = smoothstep(-0.87,-0.08,ray.y);
		float shimmer = river_noise(ray.xz*4.0+point.xz*0.026);
		paint += glass*(vec3(0.17,0.37,0.43)*(0.20+0.40*sky+0.38*shimmer)+vec3(0.6*sun));
	}
	return paint;
}
