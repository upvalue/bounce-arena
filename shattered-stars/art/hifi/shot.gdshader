shader_type spatial;
// The light around a bullet, on a flat card just over the floor of the fight.
// kind 0: your shot, a thin hot streak. 1: your shot after a bounce, crackling. 2: enemy plasma.
// Colour is laid over a soft dark patch, so it shows on pale stone as well as dark.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 colour = vec3(1.0);
uniform vec3 core = vec3(1.0);
uniform int kind = 0;
uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23)) + seed) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0; // forward is -y
	float r = length(p);
	vec3 c = vec3(0.0);
	float dark = 0.0;
	if (kind == 0) {
		float back = clamp((p.y + 0.72) / 1.6, 0.0, 1.0); // 0 at the tip, 1 at the end of the tail
		float inside = step(-0.72, p.y);
		float wide = mix(0.055, 0.012, back) * smoothstep(0.0, 0.10, back);
		float fade = pow(1.0 - back, 1.6) * inside;
		float x = abs(p.x);
		float hot = exp(-pow(x / max(wide, 0.001), 2.0)) * fade;
		float sheath = exp(-pow(x / (wide * 3.2 + 0.004), 2.0)) * fade;
		float head = exp(-dot(p - vec2(0.0, -0.55), p - vec2(0.0, -0.55)) * 26.0);
		float wisps = noise(vec2(p.x * 26.0, p.y * 7.0 - TIME * 6.0)) * exp(-pow(x / 0.09, 2.0)) * fade * 0.35;
		c = core * hot * 1.3 + colour * (sheath * 0.75 + head * 0.38 + wisps);
		dark = (sheath + head * 0.6) * 0.55;
	} else if (kind == 1) {
		float a = atan(p.y, p.x);
		float bolts = 0.0;
		for (int i = 0; i < 6; i++) { // thin arcs reaching out from the shards
			float at = float(i) * 1.047 + seed + hash(vec2(float(i), floor(TIME * 14.0))) * 0.7;
			float bend = (noise(vec2(r * 9.0, float(i) * 7.0 + floor(TIME * 14.0))) - 0.5) * 0.9;
			float turn = mod(a - at - bend + PI, TAU) - PI;
			float off = abs(turn) < 1.2 ? abs(turn) * r : 1.0;
			float reach = 0.55 + 0.4 * hash(vec2(float(i), 3.0));
			bolts += exp(-pow(off / 0.016, 2.0)) * smoothstep(reach, reach * 0.4, r) * 0.9;
		}
		float churn = noise(p * 16.0 + TIME * 3.0) * 0.5 + 0.7;
		float halo = exp(-r * r * 9.0) * 0.55 * churn;
		float heart = exp(-pow(r / 0.15, 4.0));
		c = colour * (halo + exp(-r * r * 40.0) * 0.7) + core * (heart * 1.2 + bolts * 0.8);
		dark = exp(-r * r * 5.0) * 0.85;
	} else {
		vec2 q = p - vec2(0.0, -0.18);
		float tail = smoothstep(0.0, 0.9, q.y);
		float body = length(vec2(q.x * 1.0, q.y * mix(1.0, 0.42, step(0.0, q.y))));
		float boil = noise(vec2(q.x * 12.0, q.y * 7.0 - TIME * 5.0)) * 0.6 + noise(vec2(q.x * 25.0, q.y * 16.0 - TIME * 9.0)) * 0.4;
		float edge = body + (boil - 0.5) * mix(0.13, 0.42, tail);
		float mass = smoothstep(0.27, 0.19, edge);
		float hot = smoothstep(0.15, 0.03, body + (boil - 0.5) * 0.05);
		c = colour * mass * (0.35 + 0.95 * boil) * (1.0 - tail * 0.55) + core * hot + colour * exp(-body * body * 13.0) * 0.32;
		dark = exp(-body * body * 12.0) * 0.8;
	}
	float edge_fade = smoothstep(1.0, 0.8, r);
	ALBEDO = c * edge_fade;
	ALPHA = clamp(dark, 0.0, 1.0) * edge_fade;
}
