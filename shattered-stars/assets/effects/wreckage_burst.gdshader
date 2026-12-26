shader_type spatial;
// Flash, sparks, smoke and scorch mark of an enemy breaking apart, all in one mesh from scripts/wreckage.gd.
// White, grey and black only: blue, yellow and red belong to bullets. Smoke stays low, under the bullets.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

varying float age;
varying flat float kind;
varying flat float seed;

const float SCORCH = 0.0;
const float SMOKE = 1.0;
const float FLASH = 2.0;

float random(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(random(i), random(i + vec2(1, 0)), f.x),
			mix(random(i + vec2(0, 1)), random(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	// CUSTOM0: kind, then three random numbers. INSTANCE_CUSTOM: age, a random number, shot direction (x, z).
	age = INSTANCE_CUSTOM.x;
	kind = CUSTOM0.x;
	vec3 r = fract(CUSTOM0.yzw + INSTANCE_CUSTOM.y * vec3(7.31, 3.77, 5.13));
	seed = r.x * 40.0;
	vec3 at = MODEL_MATRIX[3].xyz;
	float size = COLOR.r;
	vec2 corner = UV * 2.0 - 1.0;
	vec3 way = vec3(cos(r.x * TAU), 0.0, sin(r.x * TAU));

	if (kind == SCORCH) {
		at += vec3(corner.x, 0.0, corner.y) * size * 1.15 * smoothstep(0.0, 0.08, age) + vec3(0.0, 0.03, 0.0);
	} else if (kind == SMOKE) {
		float spread = 1.0 - exp(-age * 4.0);
		at += way * size * spread * mix(0.3, 1.3, r.y);
		at.y += 0.25 + spread * 0.5 * r.z;
		float wide = size * mix(0.35, 0.85, spread) * mix(0.7, 1.2, r.z);
		at += (vec3(corner.x, 0.0, corner.y)) * wide;
	} else if (kind == FLASH) {
		at.y += 0.6; // flat, so the floor doesn't cut it off
		at += vec3(corner.x, 0.0, corner.y) * size * mix(0.7, 1.9, smoothstep(0.0, 0.1, age));
	} else {
		// Thin streaks that slow down as they go.
		float t = age / mix(0.28, 0.6, r.y);
		vec3 speed = way * mix(5.0, 13.0, r.z) + vec3(INSTANCE_CUSTOM.z, 0.0, INSTANCE_CUSTOM.w) * 4.0;
		speed.y = mix(1.0, 6.0, r.y);
		speed *= sqrt(size);
		float drag = 5.0;
		at.y += 0.5;
		at += speed * (1.0 - exp(-age * drag)) / drag;
		vec3 along = normalize(speed);
		vec3 across = normalize(cross(along, INV_VIEW_MATRIX[2].xyz));
		float left = max(1.0 - t, 0.0);
		at += along * corner.x * 0.6 * left * sqrt(size) + across * corner.y * 0.065 * step(0.001, left);
	}
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	if (kind == SCORCH) {
		float edge = far + (noise(p * 3.5 + seed) - 0.5) * 0.7;
		float a = (1.0 - smoothstep(0.35, 0.95, edge)) * 0.62 * (1.0 - smoothstep(3.5, 6.0, age));
		ALBEDO = vec3(0.0);
		ALPHA = a;
	} else if (kind == SMOKE) {
		float edge = far + (noise(p * 2.2 + seed + age) - 0.5) * 0.8;
		float a = (1.0 - smoothstep(0.2, 0.95, edge)) * 0.5 * (1.0 - smoothstep(0.1, 1.0, age)) * smoothstep(0.0, 0.06, age);
		ALBEDO = mix(vec3(0.34, 0.33, 0.32), vec3(0.12), smoothstep(0.0, 0.5, age)) * a;
		ALPHA = a;
	} else if (kind == FLASH) {
		float angle = atan(p.y, p.x);
		float ragged = noise(vec2(angle * 2.5 + seed, seed)) * 0.45;
		float a = pow(clamp(1.0 - far - ragged * far, 0.0, 1.0), 1.3) * (1.0 - smoothstep(0.06, 0.2, age));
		a = clamp(a * 2.2, 0.0, 1.0);
		ALBEDO = vec3(1.0, 0.95, 0.9) * a;
		ALPHA = a * 0.5;
	} else {
		float a = (1.0 - abs(p.y)) * smoothstep(-1.0, 0.8, p.x) * (1.0 - smoothstep(0.8, 1.0, p.x));
		ALBEDO = mix(vec3(1.0, 0.96, 0.92), vec3(0.5, 0.45, 0.42), smoothstep(0.1, 0.4, age)) * a;
		ALPHA = a * 0.6;
	}
}
