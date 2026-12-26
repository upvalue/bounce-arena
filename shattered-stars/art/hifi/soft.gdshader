shader_type spatial;
// Soft cards: halo round a lamp (0), contact shadow (1), blood (2), scorch (3), floor mist (4), light shaft (5).
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 colour = vec3(1.0);
uniform int kind = 0;
uniform float strength = 1.0;
uniform float seed = 0.0;
varying vec3 place;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23)) + seed) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float cloud(vec2 p) { return noise(p) * 0.5 + noise(p * 2.1) * 0.3 + noise(p * 4.7) * 0.2; }

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (kind == 0) { // face the camera
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec3 c = vec3(0.0);
	float a = 0.0;
	if (kind == 0) {
		c = colour * (pow(max(1.0 - r, 0.0), 3.0)) * strength;
	} else if (kind == 1) {
		a = pow(max(1.0 - r, 0.0), 1.2) * strength;
	} else if (kind == 2) {
		float v = 1.0 - r + (cloud(p * 3.5) - 0.5) * 1.1;
		a = smoothstep(0.42, 0.50, v) * strength;
		c = colour * a * (0.5 + 0.7 * cloud(p * 9.0)) + vec3(0.16) * a * smoothstep(0.66, 0.74, cloud(p * 5.0 + 3.0));
	} else if (kind == 3) {
		float v = 1.0 - r + (cloud(p * 4.0) - 0.5) * 0.9;
		a = smoothstep(0.15, 0.9, v) * strength;
	} else if (kind == 4) {
		float v = cloud(place.xz * 0.45 + vec2(TIME * 0.05, 0.0)) * cloud(place.xz * 0.21 + 9.0);
		c = colour * smoothstep(0.12, 0.5, v) * strength;
	} else {
		c = colour * strength * pow(1.0 - UV.y, 1.5) * smoothstep(1.0, 0.2, abs(p.x)) * (0.7 + 0.5 * noise(vec2(UV.x * 9.0, 1.0)));
	}
	ALBEDO = c;
	ALPHA = a;
}
