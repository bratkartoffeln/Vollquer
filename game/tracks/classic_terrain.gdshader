shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, fog_disabled;

// Classic cars have their own material. All seven imported tracks share
// the same tile format and lighting, including the moving scenery.
#include "res://tracks/tiles.gdshaderinc"
uniform sampler2D atlas : source_color, filter_nearest_mipmap, repeat_disable;
uniform bool mipmaps = false;
uniform bool affine = false;
uniform vec2 elevation = vec2(1.0,0.0);
uniform bool overview;
uniform bool cutaway = false;
uniform vec3 driver;
uniform int shadow_count = 0;
uniform vec4 shadow_axes[6];
uniform vec4 shadow_bounds[6];
varying float map_y;
varying vec3 world;

#ifdef GERMANY
uniform bool germany = true;
uniform bool german_classic = true;
uniform bool german_eigen = false;
uniform bool german_mirror = false;
instance uniform vec2 wheel_travel = vec2(0.0);
#include "res://classic/germany/classic_finish.gdshaderinc"
#else
instance uniform bool opaque_skirt = false;
varying flat float side;
varying flat float solid_black;
varying vec3 linear_uv;
// Short-lived scorch marks from the lightning on Moosejaw Falls.
uniform sampler2D mark_masks : filter_nearest, repeat_disable;
uniform int mark_count = 0;
uniform vec4 marks[9];
#endif

void vertex() {
#ifdef GERMANY
	// Wheel coordinates are local to the axle, before mirroring and
	// before the camera's height correction.
	if (UV2.x < -0.5) {
		vec3 rel = vec3(UV2.y,UV);
		float a = wheel_travel.x;
		vec3 spun = vec3(rel.x,mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*UV);
		if (UV2.x < -1.5) {
			float turn = wheel_travel.y;
			vec2 dir = normalize(vec2(1.0-(UV2.x+2.0)*turn,turn));
			spun.xz = mat2(vec2(dir.x,-dir.y),dir.yx)*spun.xz;
		}
		VERTEX += mat3(MODEL_MATRIX)*(spun-rel);
		UV = vec2(0.0);
		UV2 = vec2(3.0,0.0);
	}
#endif
	map_y = VERTEX.y;
	VERTEX.y = projected_height(VERTEX.y,MODEL_MATRIX,elevation);
	world = VERTEX;
#ifndef GERMANY
	side = sign_side(UV2,CUSTOM0.x,CAMERA_POSITION_WORLD,
			INV_VIEW_MATRIX[2].xyz,PROJECTION_MATRIX[3].w>0.5);
	solid_black = UV2.x>1.5 && UV2.x<2.1 ? 1.0 : 0.0;
	if (UV.x>=0.0) {
		UV = frame_uv(UV,textureSize(atlas,0));
	}
	linear_uv = vec3(UV,1.0)*(PROJECTION_MATRIX*VIEW_MATRIX*vec4(VERTEX,1.0)).w;
#endif
}

void fragment() {
	vec3 colour;
#ifdef GERMANY
	int tile = int(round(UV2.y));
	if (tile>=32) {
		// Sign text uses a separate alpha strip. Keep the letters
		// readable on the mirrored route as well.
		int i = tile-32;
		vec2 address = vec2(float(i%4)*256.0,float(i/4)*24.0+256.0);
		vec2 letter = vec2(german_mirror ? 1.0-UV.x : UV.x,UV.y);
		vec2 pos = address+0.5+letter*vec2(255.0,23.0);
		if (textureLod(atlas,pos/1024.0,0.0).a<0.5) { discard; }
		colour = COLOR.rgb;
	} else {
		if (tile==20 || tile==22 || tile==23) { discard; }
		colour = classic_surface(COLOR.rgb,UV,tile,world,CAMERA_POSITION_WORLD-world);
	}
#else
	if (side<0.0 || (!overview && cutaway && covers_driver(world-driver,CAMERA_POSITION_WORLD-driver))) {
		discard;
	}
	bool water = UV.x<0.0;
	vec2 uv = affine ? linear_uv.xy/linear_uv.z : UV;
	if (water) { uv.x += 2.0; }
	float lod = 0.0;
	if (mipmaps) {
		vec2 pixel = uv*vec2(textureSize(atlas,0));
		float span = max(length(dFdx(pixel)),length(dFdy(pixel)));
		lod = clamp(floor(log2(max(1.0,span))+0.5),0.0,5.0);
	}
	vec4 texel = textureLod(atlas,uv,lod);
	colour = texel.rgb;
	if (water) {
		float wave = sin(1.7*world.x+2.4*world.z-2.0*TIME)*0.08;
		float detail = dot(colour,vec3(0.3,0.5,0.2));
		colour = mix(vec3(0.045,0.23,0.32),vec3(0.67,0.94,0.97),clamp(0.12+detail+wave,0.0,1.0));
	} else if (texel.a<0.5 && !opaque_skirt) {
		if (solid_black<0.5) { discard; }
		colour = vec3(0.0);
	}
#endif
	// Project onto static scenery only. Moving models have a scaled
	// local Y axis so wheels and other rotating parts keep their shape.
	vec3 up = MODEL_MATRIX[1].xyz;
	if (!overview && dot(up,up)<2.0) {
		for (int i=0; i<shadow_count; i++) {
			vec4 pose = shadow_axes[i];
			vec2 delta = world.xz-pose.xy;
			vec4 bounds = shadow_bounds[i];
			if (abs(map_y-bounds.z)>1.25 || dot(delta,delta)>dot(bounds.xy,bounds.xy)) {
				continue;
			}
			vec2 local = vec2(dot(delta,pose.zw),dot(delta,vec2(pose.w,-pose.z)));
			if (all(lessThanEqual(abs(local),bounds.xy))) {
				colour *= 0.60;
				break;
			}
		}
#ifndef GERMANY
		for (int i=0; i<mark_count; i++) {
			vec4 mark = marks[i];
			vec2 offset = world.xz-mark.xz;
			if (abs(map_y-mark.y)>0.8 || any(greaterThanEqual(abs(offset),vec2(1.8)))) {
				continue;
			}
			int tile = int(mark.w*153.0) >> 10;
			ivec2 cell = ivec2(tile%4,12+tile/4);
			int width = textureSize(mark_masks,0).x/4;
			ivec2 pixel = ivec2((offset/3.6+0.5)*float(width));
			float mask = round(texelFetch(mark_masks,cell*width+pixel,0).r*255.0);
			if (mask>0.0) {
				colour *= 1.0-clamp((45.0-mask)*0.13,0.0,0.65)*(1.0-smoothstep(26.0,50.0,mark.w));
			}
		}
#endif
	}
#ifdef GERMANY
	if (!overview && COLOR.a<0.4) { colour = max(colour,COLOR.rgb); }
#endif
	ALBEDO = colour;
}
