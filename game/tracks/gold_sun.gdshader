shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, fog_disabled;
uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform vec2 cast_axis;
uniform vec4 hooks[4];
uniform bool island = false;
uniform bool tall_terrain = false;
uniform bool alpine = false;
varying float height;
varying float bucket;

void vertex() {
	height = VERTEX.y;
	bucket = 0.0;
	if (!island && !tall_terrain && !alpine && UV2.x<2.9) {
		int tile = int(floor(UV.y*16.0))*16+int(floor(UV.x*16.0));
		if (tile==139 || tile==162 || tile==163) {
			vec3 p = VERTEX;
			p.xz -= height*cast_axis;
			for (int i=0; i<4; i++) {
				if (distance(p,hooks[i].xyz)<2.5) { bucket = 1.0; }
			}
		}
	}
}

void fragment() {
	if (UV2.x<2.9) {
		// Exclude translucent mist and the flat leaf layer replaced by mesh leaves.
		if ((tall_terrain || alpine) && UV.x<0.0) { discard; }
		// The sea curves up at the edge of the map to close the horizon.
		if (island && COLOR.a>0.95 && COLOR.a<0.98) { discard; }
		// Respect cut-out signs, tunnel openings and the animated ore buckets.
		if (bucket>0.5 || textureLod(atlas,UV,0.0).a<0.5) { discard; }
	}
	// Two unshaded bytes preserve sub-centimetre depth at the road surface.
	// Snake Island's seabed is at -45.63, below the canyon's range.
	float h = clamp(height*3.0+(island || alpine ? 144.0 : 72.0),0.0,255.0);
	if (tall_terrain) { h = clamp(height*1.8+128.0,0.0,255.0); }
	ALBEDO = vec3(floor(h)/255.0,fract(h),0.0);
}
