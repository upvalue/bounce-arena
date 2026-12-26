shader_type spatial;
// What the player's abilities look like, on one flat card. scripts/ability_effect.gd sets the numbers.
// Drawn under the bullets, and pale violet, so it is never taken for one.
// The card keeps its direction while the player turns.
render_mode unshaded, skip_vertex_transform, blend_premul_alpha, depth_draw_never,
		depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

// Keep these in the order of AbilityEffect.Kind.
const int CHARGE = 0;
const int SHIELD = 1;
const int PULSE = 2;
const int LEAVE = 3;
const int ARRIVE = 4;
const int TRAIL = 5;

const vec3 TINT = vec3(0.70, 0.60, 1.0);
const vec3 CORE = vec3(0.93, 0.90, 1.0);

uniform int kind = 1;
/** 0 to 1 over its life. */
uniform float age = 0.0;
uniform float seconds = 0.0;
uniform float radius = 1.0;
/** Where a trail goes, from the middle of the card. */
uniform vec2 reach = vec2(0.0);
uniform float amount = 0.0;
uniform float flash = 0.0;
uniform float seed = 0.0;

varying vec2 spot; // metres from the middle

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23)) + seed * 61.7) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec2 corner = UV * 2.0 - 1.0;
	vec3 at = MODEL_MATRIX[3].xyz;
	if (kind == TRAIL) {
		float far = max(length(reach), 0.01);
		vec2 way = reach / far;
		vec2 side = vec2(-way.y, way.x);
		spot = vec2(corner.x * radius, UV.y * far);
		vec2 place = side * spot.x + way * spot.y;
		at += vec3(place.x, 0.0, place.y);
	} else {
		spot = corner * (radius + 0.4);
		at += vec3(spot.x, 0.0, spot.y);
	}
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}

float ring(float r, float at, float wide) {
	return exp(-pow((r - at) / wide, 2.0));
}

void fragment() {
	float r = length(spot);
	// 0 to 1 clockwise from the top.
	float turn = fract(atan(spot.x, -spot.y) / TAU + 1.0);
	vec3 light = vec3(0.0);
	float dark = 0.0;
	if (kind == CHARGE) {
		// Fills up while waiting, then blinks once when ready.
		float ready = step(0.999, amount);
		float line = ring(r, radius, 0.06);
		float filled = step(turn, amount);
		float blink = ready * (1.0 - age) * 12.0;
		light = mix(TINT * 0.3, CORE * 0.85, filled) * line + CORE * ready * ring(r, radius, 0.08) * clamp(blink, 0.0, 0.8);
		dark = line * 0.6;
	} else if (kind == SHIELD) {
		// A bubble whose rim runs out like a clock.
		float left = step(turn, 1.0 - age);
		float inside = smoothstep(radius + 0.03, radius - 0.03, r);
		float curve = pow(clamp(r / radius, 0.0, 1.0), 4.0);
		float stir = noise(spot * 4.0 + vec2(seconds * 1.5, -seconds));
		float open_ = smoothstep(0.0, 0.05, age);
		float rim = ring(r, radius, 0.045 + 0.05 * flash);
		light = (TINT * inside * curve * (0.25 + 0.35 * stir + 0.6 * flash)
				+ mix(TINT * 0.35, CORE, left) * rim * (0.85 + flash)) * open_;
		dark = (inside * curve * 0.3 + rim * 0.5) * open_;
	} else if (kind == PULSE || kind == ARRIVE) {
		// A torn wave that runs outwards.
		float out_ = 1.0 - pow(1.0 - age, 3.0);
		float torn = noise(spot * 2.5) - 0.5;
		float front = radius * mix(0.1, 1.0, out_);
		float edge = r - front - torn * 0.25;
		float line = exp(-pow(edge / 0.07, 2.0));
		float wake = smoothstep(-radius * 0.35, 0.0, edge) * step(edge, 0.0);
		float fade = 1.0 - age * age;
		light = (CORE * line * 0.9 + TINT * wake * wake * 0.35) * fade;
		dark = (line * 0.4 + wake * 0.2) * fade;
	} else if (kind == LEAVE) {
		// Closes in on the spot that was left.
		float torn = noise(spot * 5.0) - 0.5;
		float line = ring(r + torn * 0.15, radius * (1.0 - age), 0.07);
		light = mix(TINT, CORE, age) * line * (1.0 - age * age);
		dark = line * 0.4 * (1.0 - age);
	} else {
		// Streaks from the old spot to the new one, fading from the old end.
		float along = spot.y / max(length(reach), 0.01);
		float lines = noise(vec2(spot.x * 16.0, along * 2.0));
		float across = exp(-pow(spot.x / (radius * 0.45), 2.0));
		float fade = smoothstep(age - 0.1, age + 0.4, along) * (1.0 - age);
		light = mix(TINT, CORE, lines * lines) * across * lines * fade;
		dark = across * lines * fade * 0.3;
	}
	ALBEDO = light;
	ALPHA = clamp(dark, 0.0, 1.0);
}
