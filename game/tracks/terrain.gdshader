shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, fog_disabled;

// The editor and the lighting test rig can mix courses. In a race the
// preprocessor keeps just the selected scenery and the shared effects.
#ifndef VQ_SINGLE
#define CANADA
#define USA
#define CARIB
#define BRAZIL
#define AUSTRIA
#define ICELAND
#define JAPAN
#define GERMANY
#endif
#if !defined(GERMANY) || !defined(VQ_SINGLE)
#define IMPORTED
#endif
#if defined(USA) || defined(CARIB) || defined(BRAZIL) || defined(AUSTRIA) || defined(ICELAND) || defined(JAPAN)
#define SUN_MAP
#endif
#if defined(AUSTRIA) || defined(ICELAND) || defined(JAPAN)
#define HIGHLANDS
#endif
#if defined(CARIB) || defined(BRAZIL) || defined(AUSTRIA) || defined(ICELAND)
#define FACADES
#endif

#include "res://tracks/tiles.gdshaderinc"
uniform sampler2D atlas : source_color, filter_nearest_mipmap, repeat_disable;
// Cars share the light uniforms of this viewport, but keep their own
// atlas, perspective UVs and already projected vehicle coordinates.
uniform sampler2D car_atlas : source_color, filter_nearest, repeat_enable;
instance uniform bool vehicle = false;
instance uniform bool paint_texture = false;
instance uniform vec4 paint_colour : source_color = vec4(1.0);
uniform bool mipmaps = false;
#include "res://tracks/hd.gdshaderinc"
#include "res://tracks/eigen_finish.gdshaderinc"
// Both deposits use the same local coordinates and seamless noise volume.
uniform sampler3D coat_grain : filter_linear, repeat_enable;
varying vec3 coat_position;
#include "res://tracks/snow_coat.gdshaderinc"
#include "res://tracks/mud_coat.gdshaderinc"
#include "res://tracks/ash_coat.gdshaderinc"
#include "res://tracks/wipers.gdshaderinc"
// The hovercraft's solid faces (21) use palette index zero as black.
// The fan and its supports (23) still use the separate shade pass.
instance uniform bool opaque_skirt = false;
instance uniform vec2 drift_track = vec2(0.0);
instance uniform vec2 wheel_travel = vec2(0.0);
varying flat float solid_black;
uniform bool affine = false;
varying vec3 linear_uv;
uniform vec2 elevation = vec2(1.0,0.0);
uniform vec3 driver;
uniform bool night = false;
// Keep the material parameter available to scenery and effects. Only the
// race shader has a fixed time of day. The editor can still switch live.
#ifdef VQ_NIGHT
#define night VQ_NIGHT
#endif
uniform vec4 lightning = vec4(0.0);
uniform bool tokyo = false;
uniform vec4 headlights[8];
#ifdef GERMANY
uniform int weld_count = 0;
uniform vec4 weld_arcs[6];
uniform int traffic_count = 0;
uniform int traffic_near = 0;
uniform vec4 traffic_front[72];
uniform vec4 traffic_rear[72];
uniform vec4 traffic_axis[72];

// Local amber light at the front and rear corners, accumulated inside
// the existing traffic passes. A queue needs no extra loop over lamps.
float indicator_light(vec3 delta, vec4 axis) {
	float across = dot(delta.xz,vec2(axis.y,-axis.x));
	float side = axis.w>0.5 ? abs(across)-abs(axis.z) : across-axis.z;
	vec3 d = vec3(side,delta.y,dot(delta.xz,axis.xy));
	float fade = max(0.0,1.0-dot(d,d)/6.25);
	return fade*fade*(1.0-smoothstep(0.0,0.65,delta.y));
}
const vec3 AMBER_LIGHT = vec3(0.46,0.115,0.004);
#endif
#ifdef CARIB
uniform int craft_count = 0;
uniform vec4 craft_fronts[4];
uniform vec2 craft_axes[4];
uniform vec3 island_tower;
uniform vec2 island_axis = vec2(0.0);
uniform vec4 pad_lamps[8];
#endif
uniform int warning_count = 0;
uniform vec4 warnings[12];
uniform int beacon_count = 0;
uniform vec4 beacon_lights[6];
uniform int rear_count = 0;
uniform vec4 rear_lamps[8];
uniform vec4 rear_axes[8];
uniform float rear_intensity;
uniform int shadow_count = 0;
uniform vec4 shadow_axes[6];
uniform vec4 shadow_bounds[6];
#include "res://tracks/vehicle_shadows.gdshaderinc"
uniform sampler2D mark_masks : filter_nearest, repeat_disable;
uniform int mark_count = 0;
uniform vec4 marks[9];
varying float map_y;
uniform bool overview;
uniform bool cutaway = false;
varying vec3 world;
varying flat float side;
// Fragment-local mirror direction and specular strength for the same
// world-space sources that illuminate the road, including moving lamps.
varying vec4 specular_ray;
float incidence(vec3 normal, vec3 from_light) {
	if (!vehicle && specular_ray.w==0.0) {
		return 1.0;
	}
	vec3 light_dir = -from_light/max(length(from_light),0.001);
	float cosine = max(0.0,dot(normal,light_dir));
	float reflected = max(0.0,dot(specular_ray.xyz,light_dir));
	return 0.30+cosine*(0.70+specular_ray.w*pow(reflected,36.0));
}

#include "res://tracks/night_effects.gdshaderinc"
#include "res://tracks/beam_frame.gdshaderinc"

uniform bool rainforest = false;
uniform bool alpine = false;
uniform bool iceland = false;
uniform bool canada = false;
uniform bool island_wind = false;
uniform float wind_time;
#ifdef IMPORTED
#if defined(USA) || defined(ICELAND)
varying vec3 rock_position;
#endif
#ifdef ICELAND
#include "res://tracks/lava.gdshaderinc"
#else
const bool volcano = false;
#endif
#include "res://tracks/windows.gdshaderinc"
#include "res://tracks/canada_props.gdshaderinc"
#include "res://tracks/canada_river.gdshaderinc"
#include "res://tracks/course_lights.gdshaderinc"
#include "res://tracks/road_finish.gdshaderinc"
#ifdef SUN_MAP
#include "res://tracks/gold_finish.gdshaderinc"
#endif
#ifdef FACADES
#include "res://tracks/town_facades.gdshaderinc"
#endif
#ifdef CARIB
#include "res://tracks/island_finish.gdshaderinc"
#endif
#ifdef BRAZIL
#include "res://tracks/ruins_finish.gdshaderinc"
#endif
#ifdef HIGHLANDS
#include "res://tracks/alpine_finish.gdshaderinc"
#endif
#ifdef ICELAND
#include "res://tracks/iceland_finish.gdshaderinc"
#endif
#ifdef JAPAN
#include "res://tracks/tokyo_finish.gdshaderinc"
#endif

// Wind moves across the island. Neighbouring palm crowns feel the same
// gust, while smaller ripples follow the individual leaves and fabrics.
float wind_noise(float tick) {
	return fract(sin(mod(tick,4096.0)*12.9898)*4375.5453);
}

float wind_gust(float tick) {
	return mix(wind_noise(floor(tick)),wind_noise(floor(tick)+1.0),smoothstep(0.0,1.0,fract(tick)));
}

#include "res://tracks/canada_forest.gdshaderinc"
#ifdef AUSTRIA
#include "res://tracks/alpine_wind.gdshaderinc"
#endif
#ifdef HIGHLANDS
#include "res://tracks/alpine_forest.gdshaderinc"
#endif
#ifdef BRAZIL
#include "res://tracks/rainforest_wind.gdshaderinc"
#endif
#ifdef CARIB

vec3 wind_offset(vec3 p, vec4 weights) {
	float t = wind_time;
	float wave = dot(p.xz,vec2(0.074,0.049));
	float tick = 0.65*t-wave*0.4;
	float surge = wind_gust(tick);
	float gust = 0.35+0.47*surge+0.18*sin(1.31*t-wave);
	float angle = 0.5*sin(0.43*t-wave*0.3)+0.6;
	vec2 drift = vec2(cos(angle),sin(angle));
	if (weights.a<0.25) {
		float bend = weights.r*gust*(0.62+0.19*sin(t*2.7-wave));
		float flutter = weights.g*weights.g*gust*sin(t*4.8-dot(p.xz,vec2(0.73,0.42)));
		return vec3(drift.x*bend,0.46*flutter,drift.y*bend);
	}
	float free_edge = weights.r;
	vec2 normal = weights.gb*2.0-1.0;
	float phase = t*5.2-wave*4.0-6.5*free_edge+dot(p.xz,vec2(0.75,0.53));
	float ripple = 0.48*sin(phase)+0.17*sin(phase*1.63+wave);
	float bend = free_edge*(0.35+0.65*gust)*(0.35*dot(drift,normal)+ripple);
	return vec3(normal.x*bend,0.13*free_edge*abs(ripple),normal.y*bend);
}
#endif
#else
const bool gold_rush = false;
#endif
#ifdef GERMANY
#include "res://classic/germany/finish.gdshaderinc"
#else
const bool germany = false;
#endif

void vertex() {
#ifdef GERMANY
	if (germany && !vehicle && UV2.x < -0.5) {
		// Roll about local X first, then steer each front tyre around
		// its own kingpin. The vehicle pose includes the mirrored map.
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
	// Player and rival meshes use their own UV2 tags for glass and lamps.
	// PackedSnow stores the height at full load in UV.x. Retract along
	// the local roof normal so the pile follows the body through a flip.
	if (vehicle && UV2.x>7.5) {
		VERTEX -= MODEL_MATRIX[1].xyz*UV.x*(1.0-smoothstep(0.10,1.0,snow_cover));
	}
#ifdef IMPORTED
	bool traffic = !vehicle && UV2.x>3.5;
	if (traffic && UV2.x>7.0) {
		// Spoke coordinates are (height, forward) relative to the axle.
		vec2 forward = vec2(cos(UV2.y),sin(UV2.y));
		float roll = dot(wheel_travel,forward)/(UV2.x-7.0);
		vec2 d = mat2(vec2(cos(roll),sin(roll)),vec2(-sin(roll),cos(roll)))*UV-UV;
		VERTEX += mat3(MODEL_MATRIX)*vec3(forward.x*d.y,d.x*0.021/0.045,forward.y*d.y);
		UV = vec2(0.0);
	} else if (traffic && UV2.x>5.5) {
		// Rotate in the local fan plane, before the craft's course pose.
		float angle = wind_time*13.0;
		vec2 d = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*UV-UV;
		VERTEX += mat3(MODEL_MATRIX)*(normalize(vec3(1.0,0.0,-0.1))*d.x+vec3(0.0,d.y*0.021/0.045,0.0));
		UV = vec2(0.0);
	}
#ifdef USA
	if (gold_rush && !vehicle && UV2.x!=3.0 && !overview) {
		VERTEX = lift_vertex(VERTEX,UV,NORMAL);
	}
#endif
#if defined(USA) || defined(ICELAND)
	rock_position = vec3(0.0);
#endif
#endif
	coat_position = vec3(0.0);
	if (vehicle && (snow_cover>=0.0 || mud_cover.x+mud_cover.y+ash_cover>0.0)) {
		coat_position = (inverse(MODEL_MATRIX)*vec4(VERTEX,1.0)).xyz;
	}
#if defined(USA) || defined(ICELAND)
	if (!vehicle && ((volcano && dot(MODEL_MATRIX[1].xyz,MODEL_MATRIX[1].xyz)>=2.0)
			|| (gold_rush && UV2.x==3.0 && UV2.y>=3.0))) {
		rock_position = (inverse(MODEL_MATRIX)*vec4(VERTEX,1.0)).xyz*vec3(1.0,0.045/0.021,1.0);
	}
#endif
	map_y = VERTEX.y;
	if (!vehicle) {
#ifdef ICELAND
		if (iceland && !overview && (traffic || VERTEX.y< -14.5)) {
			VERTEX = iceland_sea(VERTEX,UV2,UV);
		}
#endif
#ifdef CARIB
		if (island_wind && !traffic && UV2.x!=3.0 && COLOR.a>0.95 && COLOR.a<0.98) {
			// Leave the horizon skirt and beach rim intact.
			VERTEX.y = max(VERTEX.y,-39.51);
		}
#endif
#ifdef AUSTRIA
		if (alpine && UV2.x==3.0 && UV2.y==1.25) {
			float path = 1.0-smoothstep(0.95,1.84,abs(UV.x-drift_track.x));
			VERTEX.y -= path*drift_track.y*UV.y;
		}
#endif
		VERTEX.y = projected_height(VERTEX.y, MODEL_MATRIX, elevation);
#ifdef IMPORTED
		if ((canada || gold_rush || island_wind || rainforest || alpine || iceland || tokyo) && UV2.x==3.0) {
			if (UV2.y<0.0 && !overview) {
				// Stand coordinates are reflected once, including the wind.
				float flip = MODEL_MATRIX[0].x;
				vec2 rest = vec2(VERTEX.x*flip,VERTEX.z);
				vec3 offset;
#ifdef BRAZIL
				if (rainforest) { offset = jungle_wind(rest,-UV2.y-1.0,COLOR.a,UV); }
				else
#endif
#ifdef AUSTRIA
				if (alpine) { offset = alpine_wind(rest,-UV2.y-1.0,COLOR.a,UV.x,wind_time); }
				else
#endif
				{ offset = pine_wind(rest,-UV2.y-1.0,COLOR.a,UV.x); }
				VERTEX += offset*vec3(flip,1.0,1.0);
			} else if (UV2.y==0.0) {
				VERTEX.xz += vec2(0.055,0.032)*COLOR.a*sin(1.7*wind_time+VERTEX.x*0.19+VERTEX.z*0.25);
			}
		}
#ifdef CARIB
		if (island_wind && !traffic && UV2.x!=3.0 && !overview && COLOR.a<0.75) {
			VERTEX += wind_offset(VERTEX,COLOR);
		}
#endif
#endif
	}
#ifdef GERMANY
	if (german_eigen && !vehicle && !overview) {
		if (UV2.y==8.0 || UV2.y==19.0 || UV2.y==22.0) {
			float wave = sin(wind_time*2.0+VERTEX.x*0.3+VERTEX.z*0.25);
			VERTEX.xz += wave*(UV2.y==19.0 ? 0.39*UV.x : 0.09)*vec2(1.0,0.65);
		} else if (UV2.y==23.0 && night) {
			float pulse = wind_time*2.2+COLOR.b*43.0;
			VERTEX += vec3(cos(pulse)*0.7,sin(pulse*1.3)*0.47,sin(pulse)*0.7);
		}
	}
#endif
	world = VERTEX;
#ifdef IMPORTED
	solid_black = (traffic ? UV2.y>15.5 : UV2.x>1.5 && UV2.x<2.1) ? 1.0 : 0.0;
	side = vehicle ? 1.0 : sign_side(UV2,CUSTOM0.x,CAMERA_POSITION_WORLD,
			INV_VIEW_MATRIX[2].xyz,PROJECTION_MATRIX[3].w>0.5);
	if (!vehicle && UV2.x<4.5 && UV2.x!=3.0 && UV.x >= 0.0) {
		UV = frame_uv(UV, textureSize(atlas, 0));
	}
	linear_uv = vec3(UV, 1.0) * (PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0)).w;
#endif
}

#ifdef JAPAN
// Tokyo has amber light pools painted into the asphalt and buildings.
// Neutralise that cast while preserving the saturated sign colours.
vec3 tokyo_day(vec3 rgb, vec3 normal) {
	float y = dot(rgb,vec3(0.30,0.59,0.11));
	float chroma = max(rgb.r,max(rgb.g,rgb.b))-min(rgb.r,min(rgb.g,rgb.b));
	float sign_colour = smoothstep(0.21,0.53,chroma);
	float upward = abs(normal.y);
	float sun = abs(dot(normal,normalize(vec3(0.45,0.85,-0.27))));
	vec3 concrete = mix(vec3(0.14,0.18,0.24),vec3(0.31,0.34,0.36),upward);
	float amber = max(0.0,rgb.r-rgb.b);
	float neutral = max(0.0,y-0.58*amber);
	vec3 surface = concrete + vec3(1.02,0.99,0.94)*neutral;
	surface += (rgb-y)*vec3(0.32,0.41,0.45);
	vec3 ink = rgb*0.92+vec3(0.10,0.11,0.12);
	return mix(surface,ink,sign_colour)*(0.78+0.29*sun);
}
#endif
#ifdef IMPORTED

// Traffic uses the level atlas for livery. Material selection is per
// panel, never global by colour: the same atlas also paints the road.
vec3 traffic_finish(vec3 base, vec2 st, int finish, vec3 n, vec3 eye) {
	vec3 r = reflect(-eye,n);
	vec3 sky = reflected_sky(r,night);
	float rim = pow(1.0-clamp(dot(eye,n),0.0,1.0),4.0);
	vec3 sun = normalize(vec3(-0.47,0.81,-0.35));
	float diffuse = 0.69+0.12*n.y+0.27*max(0.0,dot(n,sun));
	float shine = pow(max(0.0,dot(r,sun)),80.0);
	if (finish==4) { return base*diffuse+vec3(0.036*rim); }
	if (finish==3) { return base*(diffuse+0.44*sky)+0.12*sky*rim; }
	if (finish==8) { return base*diffuse+vec3(1.0,0.73,0.21)*(sky*0.25+shine); }
	float window = 0.0;
	if (finish==2) {
		// Blue glazing in red, yellow or brown frames.
		window = smoothstep(0.014,0.085,base.b-base.r);
	} else if (finish==5) {
		window = 1.0;
	} else if (finish==6) {
		// Keep the red lower panel and narrow seals of the cable cabin.
		vec2 local = fract(st*16.0);
		window = step(0.06,local.y)*(1.0-smoothstep(0.49,0.52,local.y))*step(0.13,base.g);
	} else if (finish==7) {
		window = smoothstep(0.19,0.42,base.g-base.b)*smoothstep(0.31,0.56,base.g);
	} else if (finish==9) {
		window = 1.0-smoothstep(0.08,0.17,max(base.r,max(base.g,base.b)));
	} else if (finish==10) {
		// Axles replace the old wheel prints below the trailer.
		if (fract(st.y*16.0)>0.735) { return vec3(0.049,0.054,0.069)*diffuse; }
	} else if (finish==11) {
		// The sky painted on the crane cab is inside this gasket.
		vec2 local = fract(st*vec2(16.0,20.0));
		window = step(0.16,local.x)*step(local.x,0.86)*step(0.036,local.y)*step(local.y,0.90);
		if (local.y>0.67 && local.y<0.76 && base.r>base.b) { window = 0.0; }
	} else if (finish==12) {
		window = smoothstep(0.025,0.078,base.b-base.r)*(1.0-smoothstep(0.44,0.65,base.r));
	} else if (finish==13) {
		vec2 local = fract(st*16.0);
		window = step(0.095,local.x)*step(local.x,0.866)*step(0.09,local.y)*step(local.y,0.44+0.12*(1.0-local.x));
	}
	vec3 body = base*diffuse+sky*(0.092+0.32*rim)+vec3(0.29*shine);
	vec3 pane = vec3(0.019,0.047,0.08)+sky*vec3(0.40,0.53,0.66)*(0.86+0.47*rim)+vec3(0.38*shine);
	if (finish==7 && night) { pane += vec3(0.73,0.43,0.11); }
	return mix(body,pane,window);
}

#endif
void fragment() {
	vec4 texel;
#ifdef IMPORTED
	if (side < 0.0) {
		discard;
	}
	bool traffic = !vehicle && UV2.x>3.5;
	bool hardware = traffic && UV2.x>4.5;
	bool prop = (canada || gold_rush || island_wind || rainforest || alpine || iceland || tokyo) && !vehicle && abs(UV2.x-3.0)<0.05;
	bool blitz = germany && !vehicle;
	bool port = tokyo && !vehicle && abs(UV2.x-3.25)<0.05;
	bool water = !blitz && !vehicle && !prop && UV.x < 0.0;
	vec2 uv = affine && !traffic ? linear_uv.xy / linear_uv.z : UV;
#ifdef CARIB
	// One double-sided cloth mesh. Mirror the print on the reverse
	// face, treating the two adjacent finish tiles as a single banner.
	if (island_wind && !vehicle && !traffic && !prop && COLOR.a>0.25 && COLOR.a<0.75 && FRONT_FACING) {
		float tile = floor(UV.y*16.0)*16.0+floor(UV.x*16.0);
		if (tile==185.0 || tile==186.0) {
			uv.x = 20.0/16.0-uv.x;
		} else if (tile!=168.0) {
			uv.x = (2.0*floor(UV.x*16.0)+1.0)/16.0-uv.x;
		}
	}
#endif
	if (water) {
		uv.x += 2.0;
	}
	// The atlas uses 64-pixel tiles. Limit sampling to the current tile.
	float lod = 0.0;
	if (mipmaps) {
		vec2 pixel = uv * vec2(textureSize(atlas, 0));
		float span = max(length(dFdx(pixel)), length(dFdy(pixel)));
		lod = clamp(floor(log2(max(1.0,span))+0.5), 0.0, 5.0);
	}
	int wall = 0;
#ifdef FACADES
	if ((island_wind || rainforest || alpine || iceland) && !vehicle && !traffic && !prop && !water && !overview) {
		ivec2 cell = ivec2(floor(uv*(vec2(textureSize(atlas,0))/64.0)));
		int tile = cell.y*16+cell.x;
		// The lighthouse uses the hotel roof cell for its dark metal cap.
		if (tile>=0 && tile<208 && !(island_wind && tile==58 && world.z> -100.0)) {
			wall = facade_slots[tile];
		}
	}
#endif
#else
	const bool traffic = false;
	const bool prop = false;
	bool blitz = !vehicle;
#endif
#ifdef GERMANY
	if (blitz) {
		texel = blitz_colour(COLOR,UV,UV2.y,world,CAMERA_POSITION_WORLD-world);
	} else
#endif
#ifdef IMPORTED
#ifdef JAPAN
	if (port) {
		texel = vec4(tokyo_basin(world,map_y,CAMERA_POSITION_WORLD-world,UV2.y),1.0);
	} else
#endif
#ifdef FACADES
	if (wall>0) {
		texel = vec4(facade_colour(wall-1,uv,world,CAMERA_POSITION_WORLD-world),1.0);
	} else
#endif
#ifdef USA
	if (prop && gold_rush && UV2.y>2.5) {
		vec3 n = normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
		if (dot(n,CAMERA_POSITION_WORLD-world)<0.0) { n = -n; }
		texel = vec4(gold_boulder(rock_position,n,UV2.y-3.0),1.0);
	} else
#endif
	if (prop) {
		texel = vec4(UV2.y>1.5 ? straw(COLOR.rgb,UV) : COLOR.rgb,1.0);
#ifdef HIGHLANDS
#ifdef ICELAND
		if (iceland && abs(UV2.y-1.375)<0.001) {
			vec3 n = normalize(cross(dFdx(world),dFdy(world)));
			if (dot(n,CAMERA_POSITION_WORLD-world)<0.0) { n = -n; }
			n.x *= river_sign;
			float sun = max(0.0,dot(n,vec3(-0.49,0.76,-0.43)));
			texel.rgb = iceland_basalt(texel.rgb,vec3(world.x*river_sign,map_y,world.z),n,sun,false);
		} else
#endif
		if (alpine && abs(UV2.y-1.375)<0.001) {
			vec3 n = normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
			if (dot(n,CAMERA_POSITION_WORLD-world)<0.0) { n = -n; }
			texel.rgb = alpine_powder(texel.rgb,n);
		} else if (alpine || iceland || tokyo) {
			texel.rgb = UV2.y<0.0 ? alpine_forest(texel.rgb,UV,UV2,world.xz)
					: alpine_trim(texel.rgb,vec3(world.x,map_y,world.z),CAMERA_POSITION_WORLD-world);
		}
#endif
#ifdef BRAZIL
		if (rainforest) {
			texel.rgb = UV2.y==1.0 && !overview
					? ruins_trim(texel.rgb,vec3(world.x,map_y,world.z),CAMERA_POSITION_WORLD-world)
					: jungle_leaf(texel.rgb,UV,UV2);
		}
#endif
#ifdef CARIB
		if (island_wind) { texel.rgb = palm_leaf(texel.rgb,UV,UV2); }
#endif
#if defined(CANADA) || defined(USA)
		if (canada || gold_rush) { texel.rgb = canadian_forest(texel.rgb,UV,UV2,world.xz); }
#endif
	} else if (hardware) {
		texel = vec4(COLOR.rgb,1.0);
	} else
#endif
	if (vehicle) {
		bool sprayed = germany && paint_colour.a<0.5;
		texel = sprayed ? vec4(1.0) : vec4(paint_colour.rgb,1.0);
		if (paint_texture && !tyre && UV2.x<1.5) {
			if (hd_course>=0) {
				vec2 pixel = UV*vec2(textureSize(hd_cars,0));
				float detail_lod = log2(max(1.0,max(length(dFdx(pixel)),length(dFdy(pixel)))));
				vec3 coat = textureLod(hd_cars,UV,clamp(detail_lod-0.8,0.0,3.0)).rgb;
				vec3 soft = textureLod(hd_cars,UV,clamp(detail_lod+1.0,2.0,4.0)).rgb;
				coat = clamp(coat+0.38*(coat-soft),0.0,1.0);
				coat = grain(coat,fract(UV*vec2(16.0,8.0)),6,0.55,detail_lod);
				texel.rgb *= coat;
			} else {
				texel.rgb *= texture(car_atlas,UV).rgb;
			}
		}
		if (sprayed) {
			// Retain the shading of the panels even on dark base coats.
			float brightness = dot(texel.rgb,vec3(0.30,0.59,0.11));
			texel.rgb = paint_colour.rgb*(0.25+brightness*1.1);
		}
#ifdef IMPORTED
	} else {
		if (hd_course>=0) {
			vec2 pixel = uv*vec2(textureSize(hd_road,0));
			float detail_lod = log2(max(1.0,max(length(dFdx(pixel)),length(dFdy(pixel)))));
			float level = clamp(detail_lod-0.55,0.0,mipmaps ? 5.0 : 1.5);
			vec2 grid = vec2(textureSize(atlas,0))/64.0;
			vec2 cell = floor(uv*grid);
			vec2 margin = exp2(ceil(level))*0.5/vec2(textureSize(hd_road,0));
			vec2 inside = clamp(uv,cell/grid+margin,(cell+1.0)/grid-margin);
			texel = textureLod(hd_road,inside,level);
			vec2 inset = max(margin,vec2(4.0)/vec2(textureSize(hd_road,0)));
			vec2 tap = clamp(uv,cell/grid+inset,(cell+1.0)/grid-inset);
			vec3 blurred = textureLod(hd_road,tap,clamp(level+1.0,2.0,3.0)).rgb;
			texel.rgb = clamp(texel.rgb+0.28*(texel.rgb-blurred)*(1.0-smoothstep(1.0,2.5,level)),0.0,1.0);
			vec3 n = normalize(cross(dFdx(world),dFdy(world)));
			bool actor = dot(MODEL_MATRIX[1].xyz,MODEL_MATRIX[1].xyz)>=2.0;
			// Road grain is continuous in metres across atlas boundaries.
			if (UV2.x<2.1 || actor || traffic) {
				texel.rgb = scenery(texel.rgb,uv,water,actor || traffic,abs(n.y),detail_lod);
			}
		} else {
			texel = textureLod(atlas,uv,lod);
		}
	}
	if (water) {
		float wave = sin(1.7*world.x + 2.4*world.z - 2.0*TIME) * 0.08;
		float detail = dot(texel.rgb, vec3(0.3,0.5,0.2));
		texel = vec4(mix(vec3(0.045,0.23,0.32),vec3(0.67,0.94,0.97),
			clamp(0.12 + detail + wave,0.0,1.0)),1.0);
	}
#ifdef CARIB
	if (island_wind && !vehicle && !prop && !traffic && COLOR.a>0.76 && COLOR.a<0.85 && texel.a<0.99) {
		// Isolated palette holes in the lichen belong to solid cliff rock.
		vec3 sample_rock = textureLod(atlas,uv,3.0).rgb;
		texel.rgb = mix(sample_rock,texel.rgb,texel.a);
		texel.a = 1.0;
	}
#endif
	if (texel.a < 0.5 && !opaque_skirt) {
		if (solid_black < 0.5) {
			discard;
		}
		texel.rgb = vec3(0.0);
	}
#ifdef JAPAN
	if (!vehicle && !traffic && tokyo && !night && !prop && !port) {
		vec3 normal = normalize(cross(dFdx(world),dFdy(world)));
		texel.rgb = tokyo_day(texel.rgb,normal);
	}
#endif
#else
	}
	if (texel.a<0.5) { discard; }
#endif
	vec3 face = vec3(0.0);
	specular_ray = vec4(0.0);
#ifdef IMPORTED
	if (traffic) {
		vec3 eye = normalize(CAMERA_POSITION_WORLD-world);
		face = mat3(INV_VIEW_MATRIX)*NORMAL;
		if (dot(MODEL_MATRIX[1].xyz,MODEL_MATRIX[1].xyz)<2.0) {
			face.y /= max(0.001,elevation.x);
		}
		face = normalize(face);
		if (dot(face,eye)<0.0) { face = -face; }
		int finish = int(round(mod(UV2.y,16.0)));
		float gloss = hardware ? (COLOR.a<0.375 ? 0.045 : 1.65) : (finish==4 ? 0.045 : 0.95);
		specular_ray = vec4(reflect(-eye,face),gloss);
		vec2 edges;
		texel.rgb = hardware ? vehicle_finish(texel.rgb,uv,vec2(2.0,0.0),COLOR,face,eye,false,night,false,edges)
				: traffic_finish(texel.rgb,uv,finish,face,eye);
	} else
#endif
	if (vehicle) {
		vec3 eye = normalize(CAMERA_POSITION_WORLD-world);
		bool detailed = tyre || UV2.x>0.5 || !paint_texture;
		face = detailed ? normalize(mat3(INV_VIEW_MATRIX)*NORMAL) : normalize(cross(dFdx(world),dFdy(world)));
		if (dot(face,eye)<0.0) { face = -face; }
		if (UV2.x>7.5) {
			texel.rgb = packed_powder(face,UV.y);
		} else if (detailed) {
			// Untextured metal parts are Smoke's exhaust stacks.
			vec2 surface = paint_texture ? UV2 : vec2(2.0,0.0);
			vec4 ink = paint_texture ? COLOR : vec4(texel.rgb,texel.r<0.15 ? 0.25 : 0.5);
			float gloss = tyre || (surface.x>1.5 && surface.x<2.5) ? (ink.a>0.375 && ink.a<0.875 ? 1.8 : 0.045) : 0.92;
			specular_ray = vec4(reflect(-eye,face),gloss);
			// Some Eigen panels use vertex pigments instead of the atlas.
			// Keep the window masks and metal fittings on both kinds.
			bool coated = germany && paint_colour.a<0.5 && !tyre;
			if (coated && ((surface.x>3.5 && surface.x<4.5) || ink.a>0.875)) {
				ink.rgb = paint_colour.rgb;
			}
			vec2 edges;
			texel.rgb = vehicle_finish(texel.rgb,UV,surface,ink,face,eye,tyre,night,coated,edges);
			if (snow_cover>=0.0 || mud_cover.x+mud_cover.y+ash_cover>0.0) {
				vec3 clean = texel.rgb;
				float pane = edges.x;
				vec3 axis = normalize(transpose(mat3(MODEL_MATRIX))*face);
				if (snow_cover>=0.0 && !tyre) {
					texel.rgb = winter_finish(texel.rgb,surface,ink,axis,pane,specular_ray.w);
				}
				if (mud_cover.x+mud_cover.y>0.0) {
					texel.rgb = muddy_finish(texel.rgb,edges.y,surface,face,tyre,pane,gold_rush,specular_ray.w);
				}
				if (ash_cover>0.0) {
					texel.rgb = ashen_finish(texel.rgb,edges.y,surface,axis,tyre,pane,specular_ray.w);
				}
				if (pane<0.0 && wiper_trace.x>0.0) {
					float swept = wiped_glass(UV,surface);
					texel.rgb = mix(texel.rgb,clean,swept);
					specular_ray.w = mix(specular_ray.w,gloss,swept);
				}
			}
		}
	}
#ifdef IMPORTED
	if (!vehicle && !traffic && !overview && !prop && !port && !blitz && dot(MODEL_MATRIX[1].xyz,MODEL_MATRIX[1].xyz)<2.0) {
		vec3 point = vec3(world.x,map_y,world.z);
		if (UV2.x>2.1 || canada) {
			texel.rgb = road_finish(texel.rgb,uv,UV2,point,COLOR);
		}
#ifdef CANADA
		if (canada) {
			texel.rgb = canadian_river(texel.rgb,UV,point,CAMERA_POSITION_WORLD-world,wind_time);
		}
#endif
#ifdef USA
		if (gold_rush) {
			texel.rgb = gold_finish(texel.rgb,uv,UV2,point,COLOR);
		}
#endif
#ifdef CARIB
		if (island_wind) {
			texel.rgb = island_finish(texel.rgb,uv,UV2,point,COLOR,CAMERA_POSITION_WORLD-world);
		}
#endif
#ifdef BRAZIL
		if (rainforest) {
			texel.rgb = ruins_finish(texel.rgb,uv,point,COLOR,CAMERA_POSITION_WORLD-world);
		}
#endif
#ifdef AUSTRIA
		if (alpine) {
			texel.rgb = alpine_finish(texel.rgb,uv,UV2,point,COLOR,CAMERA_POSITION_WORLD-world,wall>0);
		}
#endif
#ifdef ICELAND
		if (iceland) {
			texel.rgb = iceland_finish(texel.rgb,uv,UV2,point,COLOR,CAMERA_POSITION_WORLD-world,wall>0);
		}
#endif
#ifdef JAPAN
		if (tokyo && UV2.x<2.1) {
			texel.rgb = tokyo_finish(texel.rgb,uv,point,COLOR,CAMERA_POSITION_WORLD-world);
		}
#endif
	}
#ifdef SUN_MAP
	if (!overview && !night && sun_projection.z>0.0) {
		texel.rgb *= vec3(1.0)-vec3(0.43,0.36,0.23)*canyon_shade(world);
	}
#endif
#endif
#ifdef GERMANY
	if (blitz && !night && !german_classic) {
		float shade = blitz_shade(vec3(world.x,map_y,world.z));
		texel.rgb *= vec3(1.0)-vec3(0.43,0.38,0.25)*shade*(german_eigen ? 1.0 : 0.78);
	}
#endif
	vec3 unlit = texel.rgb;
#ifdef GERMANY
	// night_lights.gd includes a 40 m margin for cones beyond this sphere.
	vec3 view_delta = CAMERA_POSITION_WORLD-world;
	int local_traffic = dot(view_delta,view_delta)<6400.0 ? traffic_near : traffic_count;
#endif
	if (!overview) {
		// Cut a sight line through roofs and upper road decks.
		vec3 rel = world - driver;
		if (!vehicle && !germany && cutaway && covers_driver(rel, CAMERA_POSITION_WORLD - driver)) {
			discard;
		}
		// Moving meshes have a scaled up axis. Project onto static scenery only.
		vec3 up = MODEL_MATRIX[1].xyz;
		if (!vehicle && dot(up,up)<2.0) {
			// At night the same bounds still occlude window light.
			int contact_shadows = night ? 0 : shadow_count;
#ifdef AUSTRIA
			float shade = alpine ? snowman_shade(vec3(world.x,map_y,world.z)) : 0.0;
#else
			float shade = 0.0;
#endif
			for (int i=0; i<contact_shadows; i++) {
				vec4 pose = shadow_axes[i];
				vec2 delta = world.xz - pose.xy;
				vec4 bounds = shadow_bounds[i];
				if (abs(map_y-bounds.z)>1.25) {
					continue;
				}
				if (shadow_projection.z>0.0) {
					float road_y = bounds.z*elevation.x+elevation.y;
					shade = max(shade,vehicle_shade(i,delta,bounds,world.y,road_y));
					continue;
				}
				if (dot(delta,delta)>dot(bounds.xy,bounds.xy)) {
					continue;
				}
				vec2 local = vec2(dot(delta,pose.zw),dot(delta,vec2(pose.w,-pose.z)));
				if (all(lessThanEqual(abs(local),bounds.xy))) {
					texel.rgb *= 0.60;
					break;
				}
			}
			texel.rgb *= vec3(1.0)-shade*vec3(1.0,0.97,0.89);
			for (int i=0; i<mark_count; i++) {
				vec4 mark = marks[i];
				vec2 offset = world.xz-mark.xz;
				if (abs(map_y-mark.y)>0.8 || any(greaterThanEqual(abs(offset),vec2(1.8)))) {
					continue;
				}
				// Dark smoke, page 768. Keep one impression fixed on the road
				// while the clouds rise. The last two cells dissolve the edges.
				int tile = int(mark.w*153.0) >> 10;
				ivec2 cell = ivec2(tile%4,12+tile/4);
				int width = textureSize(mark_masks,0).x/4;
				ivec2 pixel = ivec2((offset/3.6+0.5)*float(width));
				float mask = round(texelFetch(mark_masks,cell*width+pixel,0).r*255.0);
				if (mask>0.0) {
					texel.rgb *= 1.0-clamp((45.0-mask)*0.13,0.0,0.65)*(1.0-smoothstep(26.0,50.0,mark.w));
				}
			}
		}
#ifdef BRAZIL
		if (rainforest && !night && !vehicle && !water && !prop) {
			vec2 cell = floor(UV*16.0);
			float tile = cell.y*16.0+cell.x;
			if (tile==82.0 || tile==125.0) {
				float coal = smoothstep(0.055,0.28,texel.r-texel.g);
				float pulse = 0.81+0.12*sin(3.1*wind_time+world.x)+0.07*sin(6.7*wind_time+world.z);
				texel.rgb += vec3(0.66,0.14,0.015)*coal*pulse;
			}
		}
#endif
		if (night) {
			vec3 road = texel.rgb;
			vec3 ambient = road * vec3(0.22,0.31,0.46) + vec3(0.019,0.035,0.08);
			// Tokyo already includes street lamps, shop windows and neon.
			if (tokyo && !(prop && UV2.y<0.0)) {
				ambient = road*vec3(0.88,0.86,0.91)+vec3(0.035,0.046,0.074);
			}
			// Preserve the painted vehicle detail under moonlight.
			if (vehicle || traffic) {
				ambient = road*(tokyo ? vec3(0.78,0.82,0.91) : vec3(0.57,0.64,0.76))+vec3(0.012,0.018,0.035);
			}
			if (lightning.w>0.0) {
				// Diffuse sky light reaches the whole course, even outside
				// the strike area. Preserve the underlying surface colours.
				vec3 source = lightning.xyz;
				source.y = source.y*elevation.x+elevation.y+3.0;
				vec3 ray = world-source;
				float near_bolt = 1.0-smoothstep(0.0,28.0,length(ray));
				vec3 sky = road*vec3(1.13,1.22,1.36)+vec3(0.075,0.105,0.155);
				ambient = mix(ambient,sky,lightning.w);
				ambient += vec3(0.36,0.47,0.67)*near_bolt*lightning.w*incidence(face,ray);
			}
			unlit = ambient;
			float illumination = 0.0;
			int beams = rear_count;
#ifdef CARIB
			beams += craft_count;
#endif
#ifdef GERMANY
			float indicators = 0.0;
			beams += local_traffic;
#endif
			for (int i=0; i<beams; i++) {
				vec4 lamp;
				vec2 axis;
#ifdef GERMANY
				bool high_beam = false;
				if (i>=beams-local_traffic) {
					int index = i-(beams-local_traffic);
					lamp = traffic_front[index];
					if (lamp.w==0.0) { continue; }
					high_beam = lamp.w<0.0;
					// Conservative spheres include the full cone and side
					// indicators. Reject distant traffic before fetching its
					// orientation or computing a beam on a parallel road.
					vec3 ray = world-lamp.xyz;
					if (dot(ray,ray)>(high_beam ? 1024.0 : 576.0)) { continue; }
					lamp.w = abs(lamp.w);
					vec4 direction = traffic_axis[index];
					axis = -direction.xy;
					if (direction.z!=0.0) {
						indicators += indicator_light(world-lamp.xyz,direction);
					}
				} else
#endif
#ifdef CARIB
				if (i>=rear_count) {
					lamp = craft_fronts[i-rear_count];
					axis = craft_axes[i-rear_count];
				} else
#endif
				{
					lamp = headlights[i];
					axis = -rear_axes[i].xy;
				}
				vec3 delta = world-lamp.xyz;
				bool stunt = i<rear_count && stunt_back[min(i,7)].w>0.5;
				vec3 local = stunt ? beam_local(min(i,7),delta) : delta;
				if (stunt) {
					axis = vec2(0.0,-1.0);
				} else if (follow_road) {
					axis = normalize(axis);
				}
				float ahead = dot(local.xz,axis);
				float reach = 19.0;
#ifdef GERMANY
				if (high_beam) { reach = 26.0; }
#endif
				if (ahead< -0.15 || ahead>reach) {
					continue;
				}
				float lateral = dot(local.xz,vec2(axis.y,-axis.x));
				float across = abs(lateral);
				float width = 0.6+0.29*ahead;
				float edge = abs(across-lamp.w-0.045*ahead)/width;
#ifdef GERMANY
				if (edge>=1.15) { continue; }
#endif
				float cone = 1.0-smoothstep(0.14,1.15,edge);
				float height = stunt ? air_beam_height(ahead,local.y)
						: follow_road ? beam_height(i,world.y,lateral,ahead)
						: 1.0-smoothstep(1.0,2.4+ahead*0.19,abs(local.y+0.55));
				float beam = cone*height*smoothstep(-0.15,0.4,ahead)*(1.0-smoothstep(3.0,reach,ahead));
#ifdef GERMANY
				if (high_beam) { beam = min(1.0,1.8*beam); }
#endif
				// Keep road markings legible when cones overlap on the grid.
				illumination += (1.0-illumination)*beam*min(1.0,incidence(face,delta));
			}
			vec3 lit = vec3(1.0,0.955,0.84) * (road*0.74+0.32);
			texel.rgb = mix(ambient,max(ambient,lit),illumination);
#ifdef GERMANY
			texel.rgb += AMBER_LIGHT*indicators*(0.48+0.52*road);
#endif
#ifdef ICELAND
			if (volcano) {
				texel.rgb += lava_light(world,road,face,prop ? vec2(0.0) : uv,dot(up,up)>=2.0);
			}
#endif
#ifdef USA
			if (gold_rush) {
				texel.rgb += gold_light(world,road,face,uv);
			}
#endif
#ifdef BRAZIL
			if (rainforest) {
				texel.rgb += ruin_light(world,road,face);
			}
#endif
			if (flash_count>0) {
				texel.rgb += burst_light(world,road);
			}
			if (spark_count>0) {
				texel.rgb += star_light(world,road);
			}
#ifdef IMPORTED
			if (houses) {
				bool moving = vehicle || hardware || dot(up,up)>=2.0;
				texel.rgb += house_light(uv,world,road,moving || port || ((island_wind || rainforest || alpine || iceland || tokyo) && prop),face)*(tokyo ? 0.36 : 1.0);
#ifdef AUSTRIA
				if (!vehicle && !hardware && moving && (cabins[0].w>0.0 || cabins[1].w>0.0)) {
					texel.rgb += vec3(1.0,0.68,0.29)*texture(window_mask,uv).r;
				}
#endif
			}
#endif
#ifdef CARIB
			if (dot(island_axis,island_axis)>0.5) {
				vec3 tower_delta = world-island_tower;
				float d = abs(dot(tower_delta.xz,island_axis));
				float cross_beam = dot(tower_delta.xz,vec2(-island_axis.y,island_axis.x));
				float width = 0.9+0.14*min(d,65.0)+0.035*d;
				// Match the two horizontal shafts in lighthouse.gdshader.
				// A taller footprint projects a second cone down the cliff.
				vec2 offset_from_axis = vec2(cross_beam,tower_delta.y);
				float falloff = 1.0-smoothstep(0.01,1.0,dot(offset_from_axis,offset_from_axis)/(width*width));
				float beam = falloff*smoothstep(1.3,2.1,d)/(1.0+0.003*d);
				// Tile 58 also covers other buildings. Only the seven roof
				// faces directly above the lenses block their own light.
				bool tower_roof = !vehicle && dot(tower_delta.xz,tower_delta.xz)<16.0
						&& ivec2(floor(UV*16.0))==ivec2(10,3);
				if (!tower_roof) {
					texel.rgb += vec3(1.0,0.91,0.65)*(0.48+0.64*road)*beam*incidence(face,tower_delta);
				}
				if (distance(world,pad_lamps[0].xyz)<13.0) {
					for (int i=0; i<8; i++) {
						vec3 offset = world-pad_lamps[i].xyz;
						float fade = max(0.0,1.0-dot(offset,offset)/3.24);
						texel.rgb += vec3(0.61,0.033,0.01)*fade*fade*pad_lamps[i].w*incidence(face,offset);
					}
				}
			}
#endif
#ifdef GERMANY
			for (int i=0; i<weld_count; i++) {
				vec3 ray = world-weld_arcs[i].xyz;
				float d2 = dot(ray,ray);
				if (d2>=81.0) { continue; }
				float fade = max(0.0,1.0-d2/81.0);
				float power = weld_arcs[i].w*fade*fade/(1.0+0.09*d2);
				texel.rgb += vec3(0.55,0.82,1.25)*power*incidence(face,ray)*(0.58+texel.rgb);
			}
#endif
			for (int i=0; i<warning_count; i++) {
				vec4 lamp = warnings[i];
				vec3 delta = world-lamp.xyz;
				bool signal_red = lamp.w < 0.0;
				// Elevated signals and the loader roof beacon reach the ground.
				bool elevated = signal_red || lamp.w>1.0;
				delta.y *= elevated ? 0.36 : 1.0;
				float fade = max(0.0,1.0-dot(delta,delta)/(elevated ? 25.0 : 12.25));
				vec3 tint = signal_red ? vec3(1.0,0.023,0.01) : vec3(1.0,0.48,0.035);
				texel.rgb += tint*incidence(face,delta)*abs(lamp.w)*fade*fade*(0.5+0.5*texel.rgb);
			}
		}
		for (int i=0; i<beacon_count; i++) {
			vec4 beacon = beacon_lights[i];
			vec3 delta = world-beacon.xyz;
			float fade = max(0.0,1.0-dot(delta,delta)/30.25);
			vec3 flash = beacon.w<0.0 ? vec3(1.0,0.025,0.015) : vec3(0.03,0.34,1.0);
			texel.rgb += flash*incidence(face,delta)*abs(beacon.w)*fade*fade*rear_intensity*(0.5+0.5*texel.rgb);
		}
		int tails = rear_count;
#ifdef GERMANY
		if (night) {
			tails += local_traffic;
		}
#endif
		for (int i=0; i<tails; i++) {
			vec4 lamp;
			vec4 axis;
#ifdef GERMANY
			if (i>=rear_count) {
				lamp = traffic_rear[i-rear_count];
				if (lamp.w==0.0) { continue; }
				// Rear indicators reach 2.5 m from the outside lens,
				// within the 5 m radius already used by the tail lights.
				vec3 ray = world-lamp.xyz;
				if (dot(ray,ray)>25.0) { continue; }
				vec4 direction = traffic_axis[i-rear_count];
				axis = vec4(direction.xy,lamp.w<0.0 ? 1.65 : 0.72,direction.w>1.5 ? 1.0 : 0.0);
				if (direction.z!=0.0) {
					texel.rgb += AMBER_LIGHT*indicator_light(world-lamp.xyz,direction)*(0.48+0.52*texel.rgb);
				}
				lamp.w = abs(lamp.w);
			} else
#endif
			{
				lamp = rear_lamps[i];
				axis = rear_axes[i];
			}
			vec3 delta = world-lamp.xyz;
			if (dot(delta,delta)>25.0) {
				continue;
			}
			if (night && i<rear_count && stunt_back[min(i,7)].w>0.5) {
				float red = air_rear_light(i,delta,lamp.w,3.2);
				vec3 light = vec3(1.0,0.045,0.01)*axis.z*red*incidence(face,delta);
				if (axis.w>0.0) {
					vec4 reverse = reverse_lamps[i];
					vec3 ray = world-reverse.xyz;
					float white = air_rear_light(i,ray,reverse.w,4.7);
					light += vec3(0.58,0.68,0.8)*axis.w*white*incidence(face,ray);
				}
				texel.rgb += light*rear_intensity*(0.45+0.55*texel.rgb);
				continue;
			}
			float along = dot(delta.xz,axis.xy);
			float across = abs(dot(delta.xz,vec2(axis.y,-axis.x)));
			float height = 1.0-smoothstep(0.55,2.1,abs(delta.y));
			float sweep = smoothstep(-0.25,0.3,along)*height;
			vec2 red = vec2((across-lamp.w)/1.25,along/2.5);
			vec2 white = vec2(across/2.4,along/4.7);
			vec3 light = vec3(1.0,0.045,0.01)*axis.z*max(0.0,1.0-length(red));
			light += vec3(0.58,0.68,0.8)*axis.w*max(0.0,1.0-length(white));
			texel.rgb += light*incidence(face,delta)*sweep*(night ? 1.0 : rear_intensity)*(0.45+0.55*texel.rgb);
		}
	}
	if (vehicle || traffic) {
		// Dark tyres and body trim absorb more light than bright paint.
		float reflectance = 0.55+0.45*max(unlit.r,max(unlit.g,unlit.b));
		texel.rgb = unlit+reflectance*(texel.rgb-unlit);
	}
#ifdef GERMANY
	if (germany && night && !overview) {
		vec2 rest = vec2(german_mirror ? -world.x : world.x,world.z);
		vec3 light = textureLod(blitz_lamps,(rest+blitz_origin+vec2(0.5))/vec2(textureSize(blitz_lamps,0)),0.0).rgb;
		// Keep projected pools below the eaves.
		if (blitz && round(UV2.y)==5.0) { light *= 0.12; }
		texel.rgb += light*(0.34+0.78*unlit);
	}
	if (blitz && !overview) {
		// A varying can differ by one ULP even for a constant mesh tag.
		int material_id = int(round(UV2.y));
		if (night && material_id==21) {
			texel.rgb += vec3(0.99,0.63,0.23)*(0.80+0.15*sin(world.x*3.0+world.z));
		}
		if (night && material_id==11) {
			vec2 lake = (vec2(abs(world.x),world.z)-vec2(367.5,-313.5))/vec2(82.5,114.0);
			float moon = 1.0-smoothstep(0.0,1.0,length(lake));
			texel.rgb += unlit*(0.35+moon*vec3(0.31,0.44,0.72));
		}
		if (material_id==23) {
			texel.rgb = vec3(0.86,1.0,0.26)*(0.65+0.35*sin(wind_time*3.1+COLOR.b*37.0));
		}
		if (COLOR.a<0.4 || (night && material_id>=32)) {
			texel.rgb = max(texel.rgb,COLOR.rgb*(night ? 1.16 : 1.0));
		}
		if (german_eigen && world.z< -450.0 && abs(world.x)>412.5 && map_y<80.0) {
			float mist = smoothstep(13.0,75.0,distance(driver,world))*smoothstep(450.0,525.0,-world.z);
			texel.rgb = mix(texel.rgb,night ? vec3(0.09,0.14,0.20) : vec3(0.63,0.72,0.68),0.33*mist);
		}
	}
#endif
	ALBEDO = texel.rgb;
}
