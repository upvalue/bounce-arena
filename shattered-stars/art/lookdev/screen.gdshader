shader_type spatial;
// One quad over the camera. Redraws the finished world in big pixels, using only the
// look's palette. Bullets are drawn after it, so they stay sharp and keep colours
// that the world is not able to contain.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D lut : filter_nearest, repeat_disable; // 64 slices of 64x64, side by side
uniform float pixel = 2.0;
uniform float dither = 0.06;
uniform float exposure = 1.0;
uniform float outline = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float bayer(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i.x + i.y * 4]) + 0.5) / 16.0 - 0.5;
}

float metres(vec2 uv, mat4 inverse_projection) {
	vec4 p = inverse_projection * vec4(uv * 2.0 - 1.0, texture(depth_map, uv).r * 2.0 - 1.0, 1.0);
	return -p.z / p.w;
}

void fragment() {
	vec2 cell = floor(FRAGCOORD.xy / pixel);
	vec2 uv = (cell + 0.5) * pixel / VIEWPORT_SIZE;
	vec3 c = texture(screen, uv).rgb * exposure;
	if (outline > 0.0) {
		vec2 s = pixel / VIEWPORT_SIZE;
		float here = metres(uv, INV_PROJECTION_MATRIX);
		float near = min(min(metres(uv + vec2(s.x, 0.0), INV_PROJECTION_MATRIX), metres(uv - vec2(s.x, 0.0), INV_PROJECTION_MATRIX)),
				min(metres(uv + vec2(0.0, s.y), INV_PROJECTION_MATRIX), metres(uv - vec2(0.0, s.y), INV_PROJECTION_MATRIX)));
		c *= 1.0 - outline * step(0.35, here - near);
	}
	c = clamp(c + bayer(cell) * dither, 0.0, 1.0);
	vec3 i = floor(c * 63.0 + 0.5);
	c = texture(lut, vec2((i.b * 64.0 + i.r + 0.5) / 4096.0, (i.g + 0.5) / 64.0)).rgb;
	ALBEDO = c; // the Compatibility renderer shows this value unchanged
}
