// The scenery is unshaded. Attenuate only the light arriving from
// this window, leaving headlights and the other windows independent.
#ifdef ICELAND
uniform bool crane_flash = false;
uniform vec3 vessel_tilt[3];

// Same waterline and map height scale as IcelandShips.afloat.
vec3 vessel_motion(vec3 point, int vessel) {
	vec3 tilt = vessel_tilt[vessel];
	float height = (point.y+15.665)*(45.0/21.0);
	return vec3(-tilt.x*height,dot(tilt,vec3(point.xz,1.0))*(21.0/45.0),-tilt.y*height);
}
#endif
#ifdef USA
uniform vec2 signal_power;
#endif
#ifdef BRAZIL
uniform vec4 campfire_power;
#endif
#ifdef AUSTRIA
uniform vec4 cabins[2];
#endif
uniform bool houses = false;
uniform sampler2D window_mask : filter_linear_mipmap, repeat_disable;
uniform sampler2D window_grid : filter_nearest, repeat_disable;

float window_visibility(vec3 source, vec3 ray, float reach, bool moving) {
	vec2 direction = ray.xz/reach;
	vec2 across = vec2(direction.y,-direction.x);
	float visibility = 1.0;
	for (int j=0; j<shadow_count; j++) {
		vec4 car = shadow_axes[j];
		vec2 offset = car.xy-source.xz;
		float along = dot(offset,direction);
		if (along<=0.0 || along>reach+0.8) {
			continue;
		}
		vec4 bounds = shadow_bounds[j];
		// Do not put the receiving car in its own projected shadow.
		if (moving) {
			vec2 local = source.xz+ray.xz-car.xy;
			vec2 axes = vec2(dot(local,car.zw),dot(local,vec2(car.w,-car.z)));
			if (all(lessThanEqual(abs(axes),bounds.xy+vec2(0.35)))) {
				continue;
			}
		}
		float road = bounds.z*elevation.x+elevation.y;
		float height = source.y+ray.y*min(1.0,along/reach)-road;
		if (height< -0.5 || height>2.1) {
			continue;
		}
		float width = abs(dot(car.zw,across))*bounds.x+abs(dot(car.zw,direction))*bounds.y;
		float softness = 0.18+0.12*max(0.0,reach-along);
		float block = 1.0-smoothstep(width-softness,width+softness,abs(dot(offset,across)));
		block *= (1.0-smoothstep(1.1,2.1,height))*smoothstep(-0.8,0.2,reach-along);
		visibility = min(visibility,1.0-0.85*block);
	}
	return visibility;
}

vec3 house_light(vec2 uv, vec3 point, vec3 surface, bool moving, vec3 face) {
	vec2 mask = moving ? vec2(0.0) : texture(window_mask,uv).rg;
	vec3 glow = vec3(1.0,0.65,0.26)*(1.25*mask.r+0.19*mask.g);
	ivec2 size = textureSize(window_grid,0);
	int stride = size.x/size.y;
	ivec2 cell = ivec2(floor(point.xz/16.0))+ivec2(size.y/2);
	if (any(lessThan(cell,ivec2(0))) || any(greaterThanEqual(cell,ivec2(size.y)))) {
		return glow;
	}
	cell.x *= stride;
	int count = int(texelFetch(window_grid,cell,0).r);
#ifdef ICELAND
	float heat_spill = 0.0;
#endif
	float spill = 0.0;
	vec3 signals = vec3(0.0);
	float pools = 0.0;
#ifdef AUSTRIA
	for (int j=0; j<2; j++) {
		if (cabins[j].w>0.0) {
			vec3 delta = point-cabins[j].xyz;
			pools += 0.48*incidence(face,delta)*(1.0-smoothstep(1.0,7.0,length(delta.xz)))
					*(1.0-smoothstep(3.0,16.0,abs(delta.y)))*step(delta.y,0.0);
		}
	}
#endif
	for (int i=1; i<=count; i++) {
		ivec2 entry = cell+ivec2(2*i-1,0);
		vec4 lamp = texelFetch(window_grid,entry,0);
		vec3 source = vec3(lamp.x,lamp.y*elevation.x+elevation.y,lamp.z);
		vec3 ray = point-source;
		float r2 = dot(ray.xz,ray.xz);
#ifdef ICELAND
		// Cape Thor crane beacon and port/starboard lights.
		if (lamp.w>=22.0) {
			bool crane = lamp.w==22.0;
			if (!crane || crane_flash) {
				if (!crane) {
					int vessel = lamp.z<114.0 ? 0 : (lamp.z<130.0 ? 1 : 2);
					vec3 shift = vessel_motion(lamp.xyz,vessel);
					ray -= shift*vec3(1.0,elevation.x,1.0);
				}
				vec3 tint = lamp.w==24.0 ? vec3(0.01,1.0,0.24) : vec3(1.0,0.015,0.005);
				float fade = 1.0-smoothstep(0.0,crane ? 5.0 : 3.8,length(ray));
				signals += tint*incidence(face,ray)*fade*fade;
			}
			continue;
		}
		if (lamp.w==21.0) {
			float fade = max(0.0,1.0-dot(ray,ray)/81.0);
			heat_spill += fade*fade*incidence(face,ray);
			continue;
		}
#endif
#ifdef BRAZIL
		if (lamp.w>=13.0) {
			bool brazier = lamp.w>=17.0;
			float power = campfire_power[(int(lamp.w)-13)%4];
			float d = length(ray);
			float fade = 1.0-smoothstep(0.0,9.0,d);
			float visibility = window_visibility(source,ray,max(sqrt(r2),0.001),moving);
			glow += vec3(1.0,0.42,0.095)*power*1.35*fade*visibility
					*incidence(face,ray)*(0.29+0.62*surface);
			// Preserve the dark logs; only the red coals emit light.
			if (!brazier && !moving && r2<9.0) {
				float coal = smoothstep(0.04,0.27,surface.r-surface.g);
				float heat = coal*power*(1.0-smoothstep(1.1,3.0,d));
				glow += vec3(1.35,0.22+0.32*heat,0.055)*heat;
			}
			continue;
		}
#endif
		if (r2>=81.0 || ray.y>0.3 || ray.y< -13.0) {
			continue;
		}
		if (lamp.w>4.0) {
			float d = sqrt(r2);
#ifdef USA
			if (lamp.w>10.5) {
				vec3 tint = lamp.w>11.5 ? vec3(1.0,0.02,0.005)*signal_power.y
						: vec3(1.0,0.46,0.025)*signal_power.x;
				signals += tint*incidence(face,ray)*(1.0-smoothstep(0.0,6.5,d))
						*(1.0-smoothstep(6.0,13.0,-ray.y));
				continue;
			}
#endif
			float falloff = 1.0-smoothstep(0.5,8.8,d);
			pools += incidence(face,ray)*falloff*(1.0-smoothstep(6.0,13.0,-ray.y))
					*window_visibility(source,ray,max(d,0.001),moving);
			continue;
		}
		vec2 normal = vec2(cos(lamp.w),sin(lamp.w));
		float depth = dot(ray.xz,normal);
		if (depth<=0.05) {
			continue;
		}
		float width = 0.95+0.39*depth;
		float lateral = dot(ray.xz,vec2(normal.y,-normal.x))/width;
		float beam = (1.0-smoothstep(0.4,1.25,abs(lateral)))*smoothstep(0.05,0.85,depth);
		if (beam>0.0) {
			float fade = (1.0-smoothstep(2.0,9.0,sqrt(r2)))*(1.0-smoothstep(4.0,13.0,-ray.y));
			// Project the same glass mask onto the ground. Soften the
			// frame shadows as the light spreads away from the wall.
			vec4 pane = texelFetch(window_grid,entry+ivec2(1,0),0);
			vec2 local = vec2(0.5+0.45*lateral,1.0-depth/8.5);
			// Pane rectangles stay in the original atlas units, even for HD masks.
			vec2 sample_uv = (pane.xy+local*pane.zw)/vec2(textureSize(atlas,0));
			float glass = textureLod(window_mask,sample_uv,0.12*depth).r;
			float transmission = mix(0.63,1.2,glass);
			spill += incidence(face,ray)*beam*fade*transmission*window_visibility(source,ray,sqrt(r2),moving);
		}
	}
#ifdef ICELAND
	if (heat_spill>0.0) {
		float pulse = 0.95+0.08*sin(3.2*lava_time+point.x*0.4+point.z*0.2);
		glow += vec3(1.0,0.19,0.018)*(0.29+0.72*surface)*pulse*heat_spill/(1.3+heat_spill);
	}
#endif
	glow += min(signals,vec3(1.0))*(0.32+0.48*surface);
	glow += vec3(1.0,0.72,0.39)*(0.31+0.56*surface)*min(pools,1.15);
	return glow+vec3(1.0,0.57,0.21)*(0.29+0.46*surface)*min(spill,1.35);
}
