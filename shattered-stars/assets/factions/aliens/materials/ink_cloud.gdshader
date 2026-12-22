shader_type spatial;
// Ink that aliens hide in: one flat card, 1.85 m up, so it covers aliens but the 2 m cover still stands out of it.
// Bullets are drawn after it (they have a higher render priority), so they always show through.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform float grow : hint_range(0.0, 1.0) = 1.0; // 0 to 1 as it bursts out
instance uniform float fade : hint_range(0.0, 1.0) = 0.0; // 0 to 1 as it thins away
instance uniform float seed : hint_range(0.0, 1.0) = 0.0;
instance uniform vec3 player_at = vec3(1000.0); // the player pushes the ink aside
uniform float sight = 2.3; // how far the player sees inside it, in metres

varying vec3 world;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float layers(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 7.0) * 0.3 + noise(p * 4.3 + 3.0) * 0.2;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	// three slow arms, wound tighter towards the middle
	float turn = atan(p.y, p.x) + r * 2.6 - TIME * 0.22 + seed * TAU;
	vec2 wound = vec2(cos(turn), sin(turn)) * r;
	vec2 drift = vec2(seed * 31.0, TIME * 0.12);
	vec2 bend = vec2(layers(wound * 2.4 + drift), layers(wound * 2.4 - drift + 11.0)) - 0.5;
	float ink = layers(wound * 3.2 + bend * 2.6 + drift);
	float arms = 0.5 + 0.5 * cos(turn * 3.0);
	float reach = grow * (0.70 + 0.12 * arms + 0.42 * (ink - 0.5));
	float inside = smoothstep(0.0, 0.17, reach - r);
	// threads where the ink folds over itself, and a paler lip
	float thread = 1.0 - smoothstep(0.0, 0.055, abs(ink - 0.5));
	float lip = inside * (1.0 - smoothstep(0.05, 0.30, reach - r));
	vec3 colour = mix(vec3(0.016, 0.014, 0.028), vec3(0.120, 0.102, 0.168), smoothstep(0.36, 0.66, ink));
	colour += vec3(0.110, 0.095, 0.150) * thread * (0.30 + 0.65 * lip) + vec3(0.110, 0.098, 0.145) * lip;
	float thick = inside * mix(0.86, 0.95, smoothstep(0.3, 0.6, ink));
	thick *= 1.0 - smoothstep(0.0, 0.55, fade * 1.05 - (0.75 - ink));
	float near = distance(world.xz, player_at.xz) + (ink - 0.5) * 1.3;
	thick *= mix(0.16, 1.0, smoothstep(sight * 0.55, sight, near));
	ALBEDO = colour;
	ALPHA = thick * (1.0 - pow(fade, 4.0));
}
