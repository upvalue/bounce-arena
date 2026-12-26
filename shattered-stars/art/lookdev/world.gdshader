shader_type spatial;
// Every wall, floor and prop. Texture gives brightness, the ramp gives colour.
// Light is worked out once per texture pixel and falls in steps, like an old software renderer.
render_mode specular_disabled;

const float TEXELS = 16.0; // per metre

uniform sampler2D detail : filter_nearest, repeat_enable;
uniform sampler2D ramps : filter_nearest, repeat_disable, source_color;
uniform float row = 0.0;          // which ramp the main material uses
uniform float second_row = 1.0;   // and the one the green channel switches to
uniform float value_shift = 0.0;
uniform float contrast = 0.6;     // 1 is the texture as painted; lower is calmer
uniform vec2 slide = vec2(0.0);   // metres, moves joints off the middle of a part
uniform vec3 glow : source_color = vec3(0.0);
uniform float light_steps = 8.0;
uniform float light_dither = 0.3;

varying vec3 world_position;
varying vec3 world_normal;
varying vec2 texel;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float bayer(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i.x + i.y * 4]) + 0.5) / 16.0;
}

void fragment() {
	vec3 n = abs(world_normal);
	vec2 at = world_position.xz;
	if (n.y < 0.6) {
		at = n.x > n.z ? vec2(world_position.z, -world_position.y) : vec2(world_position.x, -world_position.y);
	}
	texel = floor((at + slide) * TEXELS);
	vec4 d = texture(detail, (texel + 0.5) / 64.0);
	float v = clamp(0.4 + (d.r - 0.4) * contrast + value_shift, 0.0, 0.999);
	float r = d.g > 0.5 ? second_row : row;
	ALBEDO = texture(ramps, vec2(v, (r + 0.5) / 4.0)).rgb;
	ALBEDO *= 1.0 - 0.85 * step(0.01, dot(glow, vec3(1.0))); // glowing parts ignore most of the light
	ROUGHNESS = 1.0;
	EMISSION = glow * (0.75 + 0.5 * d.r);
	vec3 snapped = (floor(world_position * TEXELS + world_normal * 0.1) + 0.5) / TEXELS;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(snapped, 1.0)).xyz;
}

void light() {
	float amount = max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION;
	float stepped = floor(amount * light_steps + mix(0.5, bayer(texel), light_dither)) / light_steps;
	DIFFUSE_LIGHT += stepped * LIGHT_COLOR / PI;
}
