// The material sheet holds nine independent monochrome surfaces.
// Subtract a blurred sample so the local paint colour survives at every distance.
uniform sampler2D materials : filter_linear_mipmap, repeat_disable;
uniform sampler2D hd_road : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D hd_cars : source_color, filter_linear_mipmap, repeat_enable;
uniform int hd_course = -1;
instance uniform bool tyre = false;
varying vec3 wheel_local;

vec3 grain(vec3 rgb, vec2 cell, int kind, float strength, float lod) {
	vec2 slot = vec2(float(kind%3),float(kind/3));
	vec2 st = (slot+0.07+0.86*cell)/3.0;
	float fine = textureLod(materials,st,lod).r;
	float base = textureLod(materials,st,3.8).r;
	float edge = min(min(cell.x,cell.y),min(1.0-cell.x,1.0-cell.y));
	float weight = smoothstep(0.0,0.07,edge)*(1.0-smoothstep(1.5,3.8,lod));
	return clamp(rgb+(0.075+rgb)*(fine-base)*strength*weight,0.0,1.0);
}

vec3 scenery(vec3 rgb, vec2 uv, bool water, bool moving, float slope, float lod) {
	vec2 grid = vec2(textureSize(atlas,0))/64.0;
	vec2 p = uv*grid;
	int id = int(floor(p.x))+16*int(floor(p.y));
	vec2 cell = fract(p);
	if (water) { return grain(rgb,cell,8,1.3,lod); }
	if (moving) { return grain(rgb,cell,6,0.48,lod); }
	bool snow = hd_course==4 || hd_course==5;
	bool green = rgb.g>max(rgb.r*1.08,rgb.b*1.12);
	if (green && hd_course!=6 && (slope>0.72 || hd_course==3)) { return grain(rgb,cell,2,1.08,lod); }
	if (snow && slope>0.55 && min(rgb.r,rgb.g)>0.62 && rgb.b>0.63) {
		return grain(rgb,cell,5,0.8,lod);
	}
	// Rock faces, canyon strata and the carved rainforest ruins.
	bool stone = (hd_course==0 && id>=172 && id%16>=11)
			|| (hd_course==1 && id>=176) || (hd_course==2 && id>=190)
			|| (hd_course==3 && id>=176) || (hd_course==4 && id>=152)
			|| (hd_course==5 && (id>=202 || id==106 || id==111));
	if (stone && slope<0.92) { return grain(rgb,cell,1,1.18,lod); }
	if (slope>0.82) { return grain(rgb,cell,0,0.85,lod); }
	if (hd_course==6) { return grain(rgb,cell,6,0.28,lod); }
	bool timber = rgb.r>rgb.g*1.14 && rgb.g>rgb.b*1.12 && rgb.b<0.55;
	return grain(rgb,cell,timber ? 3 : 4,timber ? 0.68 : 0.45,lod);
}
