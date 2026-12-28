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
