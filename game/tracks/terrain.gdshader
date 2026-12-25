shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec3 driver;
uniform vec2 heading;
uniform bool overview;
uniform float mist;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 texel = texture(atlas, UV);
	if (texel.a < 0.5) {
		discard;
	}
	if (!overview) {
		// Cut a sight line through roofs and upper road decks.
		vec3 rel = world - driver;
		vec3 ray = normalize(CAMERA_POSITION_WORLD - driver);
		vec3 offset = rel - ray * dot(rel, ray);
		if (rel.y > 1.3 && dot(offset, offset) < 20.25) {
			discard;
		}
		vec2 local = vec2(dot(rel.xz, heading), dot(rel.xz, vec2(-heading.y, heading.x)));
		float shadow = 1.0 - smoothstep(0.82, 1.16, length(local / vec2(2.5, 1.4)));
		texel.rgb *= 1.0 - shadow * 0.46 * (1.0 - smoothstep(0.8, 2.4, abs(rel.y)));
		if (mist > 0.0) {
			float band = sin(world.z * 0.3 + TIME) + sin(world.x * 0.7 - TIME * 0.6);
			float density = smoothstep(2.0, 23.0, length(rel.xz) + 1.8 * band);
			texel.rgb = mix(texel.rgb, vec3(0.73, 0.83, 0.82), density * mist * 0.92);
		}
	}
	ALBEDO = texel.rgb;
}
