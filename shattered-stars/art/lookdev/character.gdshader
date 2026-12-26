shader_type spatial;
// Characters: same stepped light as the world, plus a side colour on their edges
// so they stay readable over any floor.
render_mode specular_disabled;

uniform sampler2D albedo : filter_nearest, source_color;
uniform sampler2D glow_map : filter_nearest, source_color;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tint_amount = 0.0;
uniform vec3 glow : source_color = vec3(1.0);
uniform vec3 rim : source_color = vec3(0.0);
uniform float light_steps = 4.0;

void fragment() {
	vec3 c = texture(albedo, UV).rgb;
	float v = dot(c, vec3(0.3, 0.55, 0.15));
	ALBEDO = mix(c, tint * v * 1.35, tint_amount);
	float g = dot(texture(glow_map, UV).rgb, vec3(0.5));
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = glow * g * 1.6 + rim * step(0.62, edge) * 0.35;
	ROUGHNESS = 1.0;
}

void light() {
	float amount = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	DIFFUSE_LIGHT += floor(amount * light_steps + 0.5) / light_steps * LIGHT_COLOR / PI;
}
