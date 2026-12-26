shader_type spatial;
// Every raider shot, drawn from one MultiMesh. The instance colour is the bullet's colour.
// Custom number 1 is the shape: 0 slug, 1 pellet, 2 lance, 3 shell. Number 2 makes each one flicker differently.
// The colour is laid over a soft dark patch, so it shows on pale ground as well as dark.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 core : source_color = vec3(1.0, 0.84, 0.78);

varying flat float shape;
varying flat float seed;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23)) + seed) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	shape = INSTANCE_CUSTOM.x;
	seed = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0; // the shot flies towards -y
	float r = length(p);
	vec3 tint = COLOR.rgb;
	vec3 light = vec3(0.0);
	float dark = 0.0;
	if (shape < 0.5) { // slug: a boiling head with a short tail
		vec2 q = p - vec2(0.0, -0.18);
		float tail = smoothstep(0.0, 0.9, q.y);
		float body = length(vec2(q.x, q.y * mix(1.0, 0.42, step(0.0, q.y))));
		float boil = noise(vec2(q.x * 12.0, q.y * 7.0 - TIME * 5.0)) * 0.6 + noise(vec2(q.x * 25.0, q.y * 16.0 - TIME * 9.0)) * 0.4;
		float mass = smoothstep(0.27, 0.19, body + (boil - 0.5) * mix(0.13, 0.42, tail));
		light = tint * mass * (0.35 + 0.95 * boil) * (1.0 - tail * 0.55) + core * smoothstep(0.15, 0.03, body) + tint * exp(-body * body * 13.0) * 0.32;
		dark = exp(-body * body * 12.0) * 0.8;
	} else if (shape < 1.5) { // pellet: small, round, no tail
		float boil = noise(p * 14.0 + TIME * 4.0);
		light = tint * smoothstep(0.21, 0.15, r + (boil - 0.5) * 0.05) * (0.7 + 0.5 * boil) + core * smoothstep(0.12, 0.05, r) + tint * exp(-r * r * 26.0) * 0.3;
		dark = exp(-r * r * 18.0) * 0.8;
	} else if (shape < 2.5) { // lance: a thin bright needle, pointed at both ends
		float along = clamp(1.0 - abs(p.y + 0.1) / 0.85, 0.0, 1.0);
		float wide = 0.075 * sqrt(along) + 0.001;
		float x = abs(p.x);
		light = (core * exp(-pow(x / (wide * 0.5), 2.0)) * 1.1 + tint * exp(-pow(x / wide, 2.0)) + tint * exp(-pow(x / 0.13, 2.0)) * 0.35) * smoothstep(0.0, 0.12, along);
		dark = exp(-pow(x / 0.15, 2.0)) * smoothstep(0.0, 0.3, along) * 0.8;
	} else { // shell: a big ball with a dark ring round its core
		float boil = noise(p * 9.0 + TIME * 2.5) * 0.6 + noise(p * 22.0 - TIME * 4.0) * 0.4;
		float edge = r + (boil - 0.5) * 0.16;
		float outer = smoothstep(0.56, 0.44, edge) * smoothstep(0.27, 0.35, edge);
		light = tint * outer * (0.6 + 0.8 * boil) + core * smoothstep(0.19, 0.11, r) + tint * smoothstep(0.25, 0.15, r) + tint * exp(-r * r * 6.0) * 0.12;
		dark = exp(-r * r * 5.0) * 0.85;
	}
	float fade = smoothstep(1.0, 0.8, r);
	ALBEDO = light * fade;
	ALPHA = clamp(dark, 0.0, 1.0) * fade;
}
