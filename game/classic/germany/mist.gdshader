shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, skip_vertex_transform;

uniform vec2 elevation = vec2(1.0,0.0);
uniform vec3 pigment : source_color;
uniform bool water;
uniform bool classic_art;
uniform bool night;
uniform float clock;
varying float density;
varying float grain;
varying float droplet;

// Stable random directions on each circular nozzle, no screen-space noise.
vec3 mist_seed(float seed) {
	vec3 v = fract(vec3(seed)*vec3(.1031,.11369,.13787));
	v += dot(v,v.yzx+19.19);
	return fract((v.xxy+v.yzz)*v.zyx);
}

void vertex() {
	vec3 seed = mist_seed(UV2.y+1.0);
	droplet = step(66.0,UV2.x);
	// Evenly distributed travel phases prevent pulsing gaps between puffs.
	float group = floor(UV2.y/(classic_art ? 12.0 : (water ? 208.0 : 96.0)));
	float speed = (water ? 2.45 : 1.85)+.09*sin(group*1.72);
	float age = fract(clock*speed+group*.128+UV2.x*.618034);
	float cone = age*(water ? 1.55 : 1.48);
	float roll = seed.z*6.283185+age*1.1;
	vec2 spread = vec2(cos(roll),sin(roll))*sqrt(seed.x)*cone;
	float reach = mix(5.65,7.44,seed.y);
	float direction = -sign(VERTEX.x);
	vec3 travel = vec3(direction*age*reach,spread.x-age*1.04-age*age*(water ? 1.19 : .98),spread.y);
	travel.y += sin(seed.y*19.0+clock*4.3)*age*.15;
	vec3 centre = (MODEL_MATRIX*vec4(VERTEX+travel,1.0)).xyz;
	centre.y = centre.y*elevation.x+elevation.y;
	VERTEX = (VIEW_MATRIX*vec4(centre,1.0)).xyz;
	float radius = (.107+cone*.69)*(.88+seed.y*.33);
	vec2 offset = UV*radius;
	if (droplet>.5) {
		// Elongate each droplet in the projected direction of its trajectory.
		vec3 velocity = mat3(MODELVIEW_MATRIX)*vec3(direction*reach,-(1.04+age*3.16),spread.y);
		vec2 axis = normalize(velocity.xy+vec2(.0001));
		offset = (UV.x*axis*mix(.07,.18,seed.x)+UV.y*vec2(-axis.y,axis.x)*.023)*(water ? 1.0 : .72);
	}
	VERTEX.xy += offset;
	density = (1.0-smoothstep(.53,1.0,age))*smoothstep(.0,.032,age);
	density *= smoothstep(.02,.39,2.76+travel.y);
	grain = seed.y;
}

void fragment() {
	float r2 = dot(UV,UV);
	if (r2>=1.0) { discard; }
	float fade = (1.0-r2)*(1.0-r2);
	if (classic_art) { fade = r2<.44 ? 1.0 : .45; }
	vec3 tint = water ? vec3(.79,.92,.99) : mix(pigment,vec3(1.0),.09);
	ALBEDO = mix(tint,vec3(.96,.98,1.0),droplet*(water ? .84 : .21))*(night ? .62 : 1.0);
	ALPHA = density*fade*mix((water ? .29 : .3)*(.64+.62*grain),.9,droplet);
}
