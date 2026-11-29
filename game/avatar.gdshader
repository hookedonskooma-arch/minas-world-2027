shader_type spatial;
render_mode diffuse_burley;

uniform sampler2D avatar_texture : source_color, filter_linear_mipmap;
uniform vec4 hair_color : source_color = vec4(1.0);
uniform vec4 eye_color : source_color = vec4(1.0);
uniform bool dye_hair = false;
uniform bool dye_eyes = false;
varying vec3 avatar_position;

void vertex() {
	avatar_position = VERTEX;
}

void fragment() {
	vec3 base = texture(avatar_texture, UV).rgb;
	float luma = dot(base, vec3(0.2126, 0.7152, 0.0722));
	float hair_mask = smoothstep(0.74, 0.80, avatar_position.y)
		* smoothstep(0.025, 0.09, base.r - base.g)
		* (1.0 - smoothstep(0.48, 0.69, base.g / max(base.r, 0.01)));
	float iris_mask = smoothstep(0.745, 0.762, avatar_position.y)
		* (1.0 - smoothstep(0.795, 0.813, avatar_position.y))
		* smoothstep(0.055, 0.09, avatar_position.z)
		* smoothstep(0.028, 0.04, abs(avatar_position.x))
		* (1.0 - smoothstep(0.072, 0.084, abs(avatar_position.x)))
		* smoothstep(0.026, 0.065, base.g - base.b)
		* (1.0 - smoothstep(0.26, 0.43, luma));
	if (dye_hair) {
		base = mix(base, hair_color.rgb * (0.45 + luma * 1.55), hair_mask);
	}
	if (dye_eyes) {
		base = mix(base, eye_color.rgb * (0.22 + luma * 2.5), iris_mask);
	}
	ALBEDO = base;
	ROUGHNESS = 0.82;
}
