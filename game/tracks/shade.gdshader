shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, fog_disabled, depth_draw_never;
#include "tiles.gdshaderinc"

#include "palette.gdshaderinc"
uniform bool alpine_fog = false;
uniform bool hd_layers = false;
uniform bool tokyo_day = false;
uniform vec2 elevation = vec2(1.0,0.0);
varying flat float side;
uniform bool rainforest_wind = false;
uniform bool rainforest_foliage = false;
uniform float wind_time;
varying flat float foliage;
varying vec2 canopy_position;

// A shared gust crosses neighbouring crowns. Use unprojected positions
// so camera elevation changes never reset or accelerate the movement.
vec3 leaf_offset(vec3 p, float tip) {
	float wave = dot(p.xz,vec2(0.14,0.091));
	float phase = dot(p,vec3(0.47,0.81,-0.36));
	float gust = 0.55+0.29*sin(1.37*wind_time-wave)+0.16*sin(2.19*wind_time+phase);
	float sway = sin(2.4*wind_time-wave)+0.37*sin(3.61*wind_time+phase);
	float lift = sin(4.1*wind_time+phase)+0.4*sin(6.7*wind_time-wave);
	return gust*tip*vec3(0.48*sway,0.23*lift,0.29*sway+0.16*lift);
}

void vertex() {
	vec2 uv = UV.x < 0.0 ? UV + vec2(2.0,0.0) : UV;
	foliage = 0.0;
	canopy_position = VERTEX.xz;
	vec3 rest = VERTEX;
	VERTEX.y = projected_height(VERTEX.y, MODEL_MATRIX, elevation);
	if (rainforest_wind || rainforest_foliage) {
		vec2 cell = floor(uv*16.0);
		float tile = cell.y*16.0+cell.x;
		if (tile==85.0 || (tile>=88.0 && tile<=91.0)) {
			if (rainforest_foliage) {
				// Collapse each replaced panel before rasterisation.
				// Leave waterfalls, fog and signs on the palette pass.
				VERTEX = vec3(0.0);
			} else {
				foliage = 1.0;
				VERTEX += leaf_offset(rest,smoothstep(0.05,0.95,fract(uv.y*16.0)));
			}
		}
	}
	side = sign_side(UV2,CUSTOM0.x,CAMERA_POSITION_WORLD,
			INV_VIEW_MATRIX[2].xyz,PROJECTION_MATRIX[3].w>0.5);
	if (uv.y >= 0.0) {
		UV = frame_uv(uv, textureSize(indices, 0)/max(1,textureSize(indices,0).x/1024));
	}
}

// Interpolate the four palette results, never the numerical indices.
// Empty texels retain the background. Clamp to the animated cell.
vec4 layer_sample(ivec2 p, int base) {
	int mask = int(round(texelFetch(indices,p,0).r*255.0));
	if (mask==0 || (alpine_fog && mask>=144 && mask<=153)) {
		return vec4(0.0);
	}
	return vec4(texelFetch(shades,ivec2(base,mask),0).rgb,1.0);
}

vec4 smooth_layer(vec2 uv, int base) {
	ivec2 size = textureSize(indices,0);
	vec2 pixel = uv*vec2(size);
	int side_px = size.x/16;
	ivec2 low = clamp(ivec2(floor(pixel/float(side_px)))*side_px,ivec2(0),size-side_px);
	ivec2 high = low+side_px-1;
	ivec2 p = ivec2(floor(pixel-0.5));
	ivec2 a = clamp(p,low,high);
	ivec2 b = clamp(p+1,low,high);
	vec2 w = smoothstep(vec2(0.0),vec2(1.0),fract(pixel-0.5));
	vec4 top = mix(layer_sample(a,base),layer_sample(ivec2(b.x,a.y),base),w.x);
	vec4 bottom = mix(layer_sample(ivec2(a.x,b.y),base),layer_sample(b,base),w.x);
	return mix(top,bottom,w.y);
}

void fragment() {
	if (side < 0.0) {
		discard;
	}
	// The untextured footprint should darken the rails under the train.
	vec2 sample_uv = UV;
	if (foliage>0.5) {
		// Flutter within each leaf cluster, fading at atlas boundaries.
		vec2 local = fract(UV*16.0);
		vec2 edge = smoothstep(vec2(0.0),vec2(0.16),min(local,1.0-local));
		float phase = dot(canopy_position,vec2(1.27,-0.86));
		vec2 ripple = sin(vec2(6.8,5.3)*wind_time+vec2(phase,1.63*phase));
		sample_uv += ripple*edge.x*edge.y*local.y*vec2(0.028,0.018)/16.0;
	}
	if (hd_layers && UV.y>=0.0) {
		vec4 layer = smooth_layer(sample_uv,background_index(SCREEN_UV));
		if (layer.a<0.01) { discard; }
		ALBEDO = layer.rgb/layer.a;
		ALPHA = layer.a;
	} else {
		int mask = UV.y < 0.0 ? 42 : int(round(texture(indices, sample_uv).r * 255.0));
		if (mask == 0 || (alpine_fog && mask>=144 && mask<=153)) {
			discard;
		}
		ALBEDO = lookup_shade(mask, SCREEN_UV);
		ALPHA = 1.0;
	}
	if (tokyo_day && UV.y>=0.0 && UV.y<1.0/16.0) {
		// In JAPAN the lamp halo and the cutout fence use adjacent tiles.
		int tile = int(floor(UV.x*16.0));
		if (tile==8) {
			discard;
		}
		if (tile==9) {
			ALPHA *= 0.56;
		}
	}
}
