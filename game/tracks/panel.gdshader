shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D cube : filter_nearest, repeat_disable;
uniform sampler2D pan : filter_nearest, repeat_disable;
uniform ivec4 fill_rect;
uniform int fill_index;
uniform sampler2D awards : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D dashboard : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D lettering : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D rims : source_color, filter_linear_mipmap, repeat_disable;
varying flat float graphic;
varying flat float needle;

void vertex() {
	needle = 1.0 - COLOR.r;
	// White and black retain their original PAN and needle meanings.
	graphic = COLOR.r - COLOR.b > 0.5 ? 3.0 : (COLOR.b - COLOR.g > 0.5 ? 1.0 + COLOR.r : 0.0);
	if (COLOR.g - COLOR.r > 0.5) { graphic = 4.0; }
}

void fragment() {
	if (graphic > 3.5) {
		COLOR = texture(awards,UV);
	} else if (graphic > 2.5) {
		COLOR = texture(dashboard,UV);
		// Coordinates in the HD instrument sheet, independent of viewport scale.
		vec2 p = UV * vec2(256.0,432.0);
		vec2 lens = (p - vec2(66.0)) / 53.0;
		float radius = dot(lens,lens);
		if (radius < 1.0 && (p.x < 63.0 || p.y < 83.0)) {
			// Tinted glass over the track, masked away from the silver ticks.
			float glass = (1.0 - smoothstep(0.55,1.0,radius))
				* (1.0 - smoothstep(0.17,0.28,COLOR.b));
			vec3 road = textureLod(scene,SCREEN_UV,0.0).rgb;
			vec3 dial = vec3(0.035,0.044,0.055) + road * (0.62 - 0.29*radius);
			float band = lens.y + 0.32*lens.x + 0.23*radius;
			dial += vec3(0.12,0.15,0.18) * (1.0-smoothstep(-0.49,-0.43,band));
			float spot = distance(lens,vec2(-0.33,-0.59));
			dial += vec3(1.0,0.98,0.89) * (0.82*(1.0-smoothstep(0.04,0.085,spot))
				+ 0.31*(1.0-smoothstep(0.0,0.24,spot)));
			COLOR.rgb = mix(COLOR.rgb,dial,glass);
		} else if (p.x > 166.0 && p.x < 211.0 && p.y < 111.0) {
			// Only the empty part of the reservoir shows the road through the glass.
			vec2 tube = vec2(p.x-188.0,p.y-clamp(p.y,20.0,91.0));
			float clear = 1.0 - smoothstep(11.0,14.0,length(tube));
			COLOR.rgb += textureLod(scene,SCREEN_UV,0.0).rgb * (0.46*clear);
		}
	} else if (graphic > 0.5) {
		COLOR = graphic > 1.5 ? texture(lettering,UV) : texture(rims,UV);
	} else {
		// Panel art and the pointer use the same PAN table. The polygon
		// uses a literal foreground index instead of a texture coordinate.
		ivec2 p = ivec2(UV * vec2(1024.0,512.0));
		int mask = needle > 0.5 ? 196 : int(round(texture(TEXTURE,UV).r*255.0));
		bool filled = (textureSize(TEXTURE,0).x == 1024 || textureSize(TEXTURE,0).x == 3072) &&
			all(greaterThanEqual(p,fill_rect.xy)) && all(lessThan(p,fill_rect.zw));
		if (mask == 0 && !filled) {
			discard;
		}
		int base = 0;
		if (filled) {
			base = fill_index;
		} else if (mask < 15) {
			vec3 rgb = textureLod(scene,SCREEN_UV,0.0).rgb;
			ivec3 cell = min(ivec3(63), (ivec3(round(clamp(rgb,0.0,1.0)*255.0))+2)/4);
			int key = (cell.r*64+cell.g)*64+cell.b;
			base = int(round(texelFetch(cube,ivec2(key%512,key/512),0).r*255.0));
		}
		COLOR = vec4(texelFetch(pan,ivec2(base,mask),0).rgb,1.0);
	}
}
