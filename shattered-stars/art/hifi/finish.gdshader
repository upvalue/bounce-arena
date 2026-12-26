shader_type canvas_item;
// The last step over the whole picture: a slight vignette, fine grain,
// and, for comparison, the 256-colour palette.
uniform sampler2D lut : filter_nearest;
uniform float limit = 0.0;
uniform float pixel = 1.0;
uniform float grain = 0.012;

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 cell = floor(UV * size / pixel);
	vec3 c = texture(TEXTURE, pixel > 1.5 ? (cell + 0.5) * pixel / size : UV).rgb;
	vec2 v = UV - 0.5;
	c *= 1.0 - dot(v, v) * 0.75;
	float n = fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5) - 0.5;
	c += n * grain;
	if (limit > 0.5) {
		int x = int(cell.x) & 3, y = int(cell.y) & 3;
		int order[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
		c = clamp(c + (float(order[y * 4 + x]) / 15.0 - 0.5) * 0.045, 0.0, 1.0);
		ivec3 q = ivec3(round(c * 63.0));
		c = texelFetch(lut, ivec2(q.b * 64 + q.r, q.g), 0).rgb;
	}
	COLOR = vec4(c, 1.0);
}
