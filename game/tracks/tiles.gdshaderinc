// All triangles on either side use the same camera test. For a
// parallel projection only the view direction matters.
float sign_side(vec2 axis, float plane, vec3 eye, vec3 back, bool ortho) {
	if (dot(axis,axis)<0.5 || axis.x>1.5) { return 1.0; }
	float facing = ortho ? dot(axis,back.xz) : dot(axis,eye.xz)-plane;
	if (facing==0.0) { return axis.x!=0.0 ? axis.x : axis.y; }
	return facing;
}

// Section 250 stores a rotation of 64-pixel tiles, including repeated frames.
uniform sampler2D tiles : filter_nearest, repeat_disable;
uniform int frame = -1;

// Moving models already use uniform local units. Only their pivot
// follows the terrain elevation, so a quarter turn preserves the diameter.
// Moving.setup_model stretches local Y by 0.045/0.021. Read that
// directly, even on the first frame of an instanced level. Mirroring
// and rotation preserve the squared length of the local up vector.
float projected_height(float y, mat4 model, vec2 scale_offset) {
	vec3 up = model[1].xyz;
	float base = dot(up, up) > 2.0 ? model[3].y : y;
	return y + base * (scale_offset.x - 1.0) + scale_offset.y;
}

// Only open the portion of a roof between the camera and the car.
// Taper toward the eye so nearby walls beside the driver remain intact.
bool covers_driver(vec3 rel, vec3 eye) {
	float t = dot(rel,eye) / max(dot(eye,eye),0.001);
	vec3 offset = rel - t * eye;
	float radius = 3.1 * (1.0 - t);
	return rel.y > 1.3 && t > 0.1 && t < 1.0 && dot(offset,offset) < radius*radius;
}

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
