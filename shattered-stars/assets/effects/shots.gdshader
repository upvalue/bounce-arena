shader_type spatial;
// Every bullet, and every flash and spark that bullets make, from flat cards just over the fight.
// scripts/bullets.gd writes each card once. What happens after that, such as a spark slowing down,
// is worked out here from its age, so effects cost the game nothing once they have started.
//
// The numbers for each card travel in its transform, which is otherwise unused:
//   column 0: direction x, direction z, tail length in metres
//   column 1: when it began, how long it lasts (0 for bullets), size
//   column 2: drift x, drift z, how quickly it slows down
//   custom:   kind, seed, speed, strength. For the player's bullets, speed is the form instead:
//             1 for a saw blade, 2 for one that explodes, 3 for both
// Colour is laid over a soft dark patch, so it shows on pale ground as well as dark.
render_mode unshaded, skip_vertex_transform, blend_premul_alpha, depth_draw_never,
		depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

// Keep these in the order of Bullets.Card.
const int SHOT = 0;
const int ARMED = 1;
const int ENEMY = 2;
const int PELLET = 3;
const int LANCE = 4;
const int SHELL = 5;
const int TAIL = 6;
const int MUZZLE = 7;
const int SPARK = 8;
const int BOUNCE = 9;
const int HIT = 10;
const int FIZZLE = 11;

/** Seconds of play. Unlike TIME, it stops when the game is paused. */
uniform float now = 0.0;
/** 0 to 1. The glow round bullets shrinks as the arena fills, so it doesn't wash everything out. */
uniform float crowd = 0.0;

varying vec2 spot; // metres from the card's origin, before size. The bullet flies towards +y.
varying flat int kind;
varying flat float seed;
varying flat float age; // 0 to 1
varying flat float tail;
varying flat float strength;
varying flat float form;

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
	vec3 a = MODEL_MATRIX[0].xyz;
	vec3 b = MODEL_MATRIX[1].xyz;
	vec3 c = MODEL_MATRIX[2].xyz;
	vec3 at = MODEL_MATRIX[3].xyz;
	kind = int(INSTANCE_CUSTOM.x + 0.5);
	seed = INSTANCE_CUSTOM.y;
	strength = INSTANCE_CUSTOM.w;
	form = kind <= ARMED ? INSTANCE_CUSTOM.z : 0.0;
	tail = a.z;
	float size = b.z;
	float seconds = 0.0;
	age = 0.0;
	if (kind >= TAIL) {
		seconds = now - b.x;
		age = b.y > 0.0 ? seconds / b.y : 2.0;
		if (age > 1.0) {
			size = 0.0; // over, so draw nothing
		}
	}
	vec3 forward = vec3(a.x, 0.0, a.y);
	vec3 right = vec3(-a.y, 0.0, a.x);
	// How far the card reaches to each side, behind and ahead.
	vec3 reach = vec3(0.55, tail + 0.45, 0.5);
	if (kind == ARMED) {
		reach = vec3(0.85, max(tail, 0.4) + 0.45, 0.85);
	} else if (kind == ENEMY) {
		reach = vec3(0.7, 1.1, 0.7);
	} else if (kind == PELLET || kind == SHELL) {
		reach = vec3(0.6);
	} else if (kind == LANCE) {
		reach = vec3(0.4, 1.5, 0.3);
	} else if (kind == TAIL) {
		reach = vec3(0.3, tail, 0.1);
	} else if (kind == MUZZLE) {
		reach = vec3(0.7, 0.5, 1.3);
	} else if (kind == SPARK) {
		float slowing = exp(-c.z * seconds);
		at += forward * INSTANCE_CUSTOM.z * (1.0 - slowing) / c.z;
		tail = 0.1 + INSTANCE_CUSTOM.z * slowing * 0.05;
		reach = vec3(0.12, tail, 0.08);
	} else if (kind == BOUNCE) {
		reach = vec3(1.2, 0.35, 1.2);
	} else if (kind >= HIT) {
		reach = vec3(1.0);
	}
	if (form > 0.5) {
		reach = vec3(0.75, max(tail, 0.3) + 0.45, 0.75);
	}
	at += vec3(c.x, 0.0, c.y) * seconds;
	spot = vec2(mix(-reach.x, reach.x, UV.x), mix(reach.z, -reach.y, UV.y));
	VERTEX = (VIEW_MATRIX * vec4(at + (right * spot.x + forward * spot.y) * size, 1.0)).xyz;
}

// A hot line that thins and fades towards its end. x: the white middle, y: the colour round it.
vec2 streak(float across, float back, float wide) {
	float w = wide * mix(1.0, 0.25, back);
	float fade = (1.0 - back) * (1.0 - back);
	return vec2(exp(-pow(across / w, 2.0)), exp(-pow(across / (w * 2.4), 2.0))) * fade;
}

void fragment() {
	vec2 p = spot;
	float r = length(p);
	vec3 tint = COLOR.rgb;
	vec3 core = mix(tint, vec3(1.0), 0.88);
	vec3 light = vec3(0.0);
	float dark = 0.0;
	float glow = mix(1.0, 0.35, crowd);

	if (form > 0.5) {
		// A spinning toothed blade, a heavy round shell, or a blade with the shell as its hub.
		// Yellow ones burn round the edge, like any other bullet that can hurt the player.
		bool blade = mod(form + 0.5, 2.0) > 1.0;
		bool shell = form > 1.5;
		float armed = kind == ARMED ? 1.0 : 0.0;
		float back = clamp(-p.y / max(tail, 0.05), 0.0, 1.0);
		vec2 line = streak(p.x, back, 0.11) * step(p.y, 0.0);
		light = tint * line.y * 0.5;
		dark = line.y * 0.5;
		float churn = noise(p * 9.0 + vec2(0.0, now * 7.0));
		float flame = smoothstep(0.62, 0.25, r + (churn - 0.5) * 0.35) * armed;
		light += tint * (flame * 0.55 + exp(-r * r * 9.0) * 0.4 * glow);
		dark = max(dark, max(flame * 0.6, exp(-r * r * 8.0) * 0.8));
		if (blade) {
			float turn = fract((atan(p.x, p.y) + now * 16.0 + seed * 6.28) / TAU * 9.0);
			float edge = 0.25 + 0.09 * turn;
			float body = smoothstep(edge + 0.012, edge - 0.012, r);
			float rim = body * smoothstep(edge - 0.09, edge - 0.03, r);
			float hole = smoothstep(0.07, 0.09, r);
			light = mix(light, tint * (0.3 + 0.25 * turn), body) + core * rim * 0.9;
			light = mix(tint * 0.1, light, hole);
			dark = max(dark, body);
		}
		if (shell) {
			float wide = blade ? 0.13 : 0.24;
			float beat = 0.5 + 0.5 * sin(now * mix(9.0, 22.0, armed) + seed * 6.28);
			float body = smoothstep(wide + 0.012, wide - 0.012, r);
			float rim = body * smoothstep(wide * 0.6, wide * 0.85, r);
			float heart = smoothstep(wide * (0.35 + 0.25 * beat), wide * 0.2, r);
			light = mix(light, tint * 0.18, body) + core * (rim * 0.85 + heart);
			dark = max(dark, body);
		}
	} else if (kind == SHOT) {
		// A thin needle with a long smooth tail.
		float ahead = max(p.y, 0.0);
		float back = clamp(-p.y / max(tail, 0.05), 0.0, 1.0);
		vec2 line = streak(p.x, back, 0.075) * exp(-pow(ahead / 0.13, 2.0));
		float head = exp(-dot(p, p) * 22.0);
		light = core * line.x * 1.2 + tint * (line.y * 0.7 + head * 0.35 * glow);
		dark = max(line.y * 0.6, head * 0.45);
	} else if (kind == ARMED) {
		// A burning core with torn pieces tumbling round it, no two alike.
		float spin = now * 4.0 * (seed > 0.5 ? 1.0 : -1.0) + seed * 6.28;
		float slot = (atan(p.x, p.y) + spin) / TAU * 7.0;
		float piece = mod(floor(slot), 7.0);
		float pick = hash(vec2(piece, 4.0));
		float other = hash(vec2(piece, 9.0));
		float turn = (fract(slot) - 0.5 - (other - 0.5) * 0.35) * TAU / 7.0;
		vec2 q = vec2(sin(turn), cos(turn)) * r - vec2(0.0, 0.27 + 0.17 * other);
		float tumble = pick * 6.28 + now * (4.0 + 5.0 * other);
		q = mat2(vec2(cos(tumble), sin(tumble)), vec2(-sin(tumble), cos(tumble))) * q;
		float shard = abs(q.x + q.y * 0.3) / (0.03 + 0.035 * pick) + abs(q.y) / (0.08 + 0.11 * other);
		float solid = smoothstep(1.2, 0.6, shard);
		float churn = noise(p * 11.0 + vec2(0.0, now * 7.0));
		float heart = smoothstep(0.24, 0.08, r + (churn - 0.5) * 0.12);
		float fire = smoothstep(0.36, 0.12, r + (churn - 0.5) * 0.3);
		float halo = exp(-r * r * 6.5);
		float near = smoothstep(0.5, 0.2, r);
		light = tint * (fire * (0.45 + 0.5 * churn) + halo * 0.4 * glow)
				+ mix(tint * 0.75, core, near * 0.7) * solid + core * heart;
		dark = max(max(halo * 0.75, fire * 0.8), solid);
		// Crumbs left along its path.
		float back = clamp(-p.y / max(tail, 0.05), 0.0, 1.0);
		vec2 cell = vec2(p.x * 9.0, p.y * 7.0 + now * 60.0 * 0.6);
		float crumb = hash(floor(cell));
		float dot_ = smoothstep(0.42, 0.2, length(fract(cell) - 0.5)) * step(0.62, crumb);
		float wake = exp(-pow(p.x / 0.17, 2.0)) * (1.0 - back) * step(p.y, -0.15);
		light += tint * wake * (dot_ * 0.9 + 0.22);
		dark = max(dark, wake * 0.4);
	} else if (kind == ENEMY) {
		// A fat boiling blob with a ragged tail.
		vec2 q = vec2(p.x, -p.y);
		float behind = smoothstep(0.0, 0.9, q.y);
		float body = length(vec2(q.x, q.y * (q.y > 0.0 ? 0.42 : 1.0)));
		float boil = noise(vec2(q.x * 12.0, q.y * 7.0 - now * 5.0)) * 0.6
				+ noise(vec2(q.x * 25.0, q.y * 15.0 - now * 9.0)) * 0.4;
		float mass = smoothstep(0.31, 0.22, body + (boil - 0.5) * mix(0.12, 0.42, behind));
		light = tint * mass * (0.12 + 1.35 * boil * boil + 0.3 * boil) * (1.0 - behind * 0.45)
				+ core * smoothstep(0.19, 0.03, body + (boil - 0.5) * 0.08)
				+ tint * exp(-body * body * 10.0) * 0.32 * glow;
		dark = max(exp(-body * body * 9.0) * 0.8, mass * 0.9);
	} else if (kind == PELLET) {
		// Small and round, with no tail.
		float boil = noise(p * 14.0 + now * 4.0);
		light = tint * smoothstep(0.32, 0.22, r + (boil - 0.5) * 0.07) * (0.7 + 0.5 * boil)
				+ core * smoothstep(0.18, 0.07, r) + tint * exp(-r * r * 12.0) * 0.3 * glow;
		dark = exp(-r * r * 9.0) * 0.85;
	} else if (kind == LANCE) {
		// A thin bright needle, pointed at both ends.
		float along = clamp(1.0 - abs(p.y + 0.6) / 0.85, 0.0, 1.0);
		float wide = 0.1 * sqrt(along) + 0.001;
		light = (core * exp(-pow(p.x / (wide * 0.5), 2.0)) * 1.1 + tint * exp(-pow(p.x / wide, 2.0))
				+ tint * exp(-pow(p.x / 0.18, 2.0)) * 0.35) * smoothstep(0.0, 0.12, along);
		dark = exp(-pow(p.x / 0.2, 2.0)) * smoothstep(0.0, 0.3, along) * 0.8;
	} else if (kind == SHELL) {
		// A big ball with a dark ring round its core.
		float boil = noise(p * 12.0 + now * 2.5) * 0.6 + noise(p * 26.0 - now * 4.0) * 0.4;
		float edge = r + (boil - 0.5) * 0.1;
		float outer = smoothstep(0.42, 0.33, edge) * smoothstep(0.19, 0.25, edge);
		light = tint * outer * (0.6 + 0.8 * boil) + core * smoothstep(0.14, 0.08, r)
				+ tint * smoothstep(0.18, 0.11, r) + tint * exp(-r * r * 10.0) * 0.12 * glow;
		dark = exp(-r * r * 7.0) * 0.85;
	} else if (kind == TAIL) {
		// What is left of a bullet's tail when it turns a corner.
		float back = clamp(-p.y / max(tail, 0.05), 0.0, 1.0);
		vec2 line = streak(p.x, back, 0.075) * (1.0 - age) * step(p.y, 0.0);
		light = core * line.x * (1.0 - age) + tint * line.y * 0.7;
		dark = line.y * 0.5;
	} else if (kind == MUZZLE) {
		// A short jet of burning gas.
		float along = clamp((p.y + 0.1) / (1.2 - 0.3 * age), 0.0, 1.0);
		float torn = noise(vec2(p.x * 11.0, p.y * 6.0 - age * 5.0)) - 0.5;
		float wide = (0.05 + 0.2 * along) * sqrt(max(1.0 - along, 0.0)) + 0.001;
		float jet = smoothstep(1.3, 0.5, abs(p.x) / wide + torn * 1.3) * step(-0.1, p.y) * (1.0 - along);
		float bloom = exp(-dot(p, p) * 9.0);
		light = (core * jet * jet * 1.1 + tint * (jet * 0.8 + bloom * 0.4)) * (1.0 - age);
		dark = jet * 0.4 * (1.0 - age);
	} else if (kind == SPARK) {
		// White-hot, then its own colour, then out.
		float back = clamp(-p.y / tail, 0.0, 1.0);
		float line = exp(-pow(p.x / 0.045, 2.0)) * (1.0 - back) * exp(-pow(max(p.y, 0.0) / 0.04, 2.0));
		light = mix(core, tint, smoothstep(0.0, 0.45, age)) * line * 1.2 * (1.0 - age * age);
		dark = line * 0.5 * (1.0 - age);
	} else if (kind == BOUNCE) {
		// Light that spreads along the wall, and a ripple that leaves it. +y is away from the wall.
		float out_ = 1.0 - (1.0 - age) * (1.0 - age);
		float flat_ = length(vec2(p.x / (0.35 + 0.6 * out_), p.y / 0.28));
		float smear = exp(-flat_ * flat_ * 2.2);
		float ripple = exp(-pow((r - 0.15 - 0.55 * out_) / 0.06, 2.0)) * smoothstep(-0.05, 0.35, p.y / max(r, 0.01));
		float torn = 0.55 + 0.9 * noise(p * 8.0);
		light = core * smear * (1.0 - age) * (1.0 - age) * 1.1
				+ tint * (smear * 0.6 + ripple * 0.45 * torn * torn) * (1.0 - age);
		dark = (smear * 0.4 + ripple * 0.25) * (1.0 - age);
	} else if (kind == HIT) {
		// A ragged ball that burns out from the middle.
		float out_ = 1.0 - (1.0 - age) * (1.0 - age);
		float torn = noise(p * 6.0 + age * 2.0) * 0.6 + noise(p * 14.0) * 0.4 - 0.5;
		float edge = r + torn * 0.4;
		float ball = smoothstep(0.3 + 0.25 * out_, 0.1 + 0.2 * out_, edge);
		float hole = smoothstep(0.55 * age - 0.1, 0.55 * age + 0.12, edge);
		light = (mix(core, tint, smoothstep(0.0, 0.5, age + r * 0.6)) * ball * hole
				+ tint * exp(-r * r * 6.0) * 0.3) * (1.0 - age);
		dark = ball * hole * 0.6 * (1.0 - age);
	} else {
		// A spent bullet: a faint ring of smoke.
		float torn = noise(p * 7.0) - 0.5;
		float ring = exp(-pow((r + torn * 0.2 - 0.1 - 0.4 * age) / 0.1, 2.0)) * (1.0 - age);
		light = tint * ring * 0.4;
		dark = ring * 0.35;
	}
	ALBEDO = light * strength;
	ALPHA = clamp(dark * strength, 0.0, 1.0);
}
