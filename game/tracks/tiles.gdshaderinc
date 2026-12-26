// Section 250 stores a rotation of 64-pixel tiles, including repeated frames.
uniform sampler2D tiles : filter_nearest, repeat_disable;
uniform int frame = -1;

vec2 frame_uv(vec2 uv, ivec2 size) {
	if (frame < 0) {
		return uv;
	}
	vec2 scale = vec2(size) / 64.0;
	vec2 cell = floor(uv * scale);
	int id = int(cell.x + cell.y * 16.0);
	vec2 target = round(texelFetch(tiles, ivec2(id, frame), 0).rg * 255.0);
	return uv + (target - cell) / scale;
}
