shader_type spatial;
// The pieces of a broken enemy. scripts/wreckage.gd cuts up the model and stores each piece's middle.
// Everything after that is worked out here from the time since it broke, so pieces cost no script time.
render_mode cull_disabled, diffuse_burley;

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);

const float GRAVITY = 18.0;

varying float age;

vec3 random3(float n) {
	return fract(sin(vec3(n * 127.1 + 1.7, n * 269.5 + 8.3, n * 419.2 + 3.1)) * 43758.5453);
}

mat3 turn(vec3 axis, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	float o = 1.0 - c;
	return mat3(
		vec3(o * axis.x * axis.x + c, o * axis.x * axis.y + axis.z * s, o * axis.z * axis.x - axis.y * s),
		vec3(o * axis.x * axis.y - axis.z * s, o * axis.y * axis.y + c, o * axis.y * axis.z + axis.x * s),
		vec3(o * axis.z * axis.x + axis.y * s, o * axis.y * axis.z - axis.x * s, o * axis.z * axis.z + c));
}

void vertex() {
	// INSTANCE_CUSTOM: age, a random number, and which way the shot was going (x, z).
	// COLOR: how big the enemy is, and how long the pieces stay.
	age = INSTANCE_CUSTOM.x;
	float size = COLOR.r;
	float stays = COLOR.g;
	vec3 middle = CUSTOM0.xyz;
	float width = UV2.x;
	vec3 r = random3(CUSTOM0.w + INSTANCE_CUSTOM.y);
	vec3 r2 = random3(CUSTOM0.w * 3.7 + INSTANCE_CUSTOM.y + 0.31);

	vec2 out_way = normalize(middle.xz + (r.xy - 0.5) * 0.7 * size + 0.001);
	float heavy = 1.0 / (1.0 + width * 0.8);
	vec2 speed = (out_way * mix(1.8, 5.2, r.z) + INSTANCE_CUSTOM.zw * mix(2.0, 5.0, r.x)) * heavy * sqrt(size);
	float up = mix(3.0, 7.0, r2.x) * heavy * sqrt(size);

	// Up, down, one small bounce, then still.
	float rest = min(width * 0.3, middle.y);
	float t = max(age - 0.03, 0.0);
	float lands = (up + sqrt(up * up + 2.0 * GRAVITY * (middle.y - rest))) / GRAVITY;
	float hop = (GRAVITY * lands - up) * 0.35;
	float hop_time = 2.0 * hop / GRAVITY;
	float t1 = min(t, lands);
	float t2 = clamp(t - lands, 0.0, hop_time);
	float moving = t1 + t2 * 0.45;
	vec3 at = middle;
	at.xz += speed * moving;
	at.y = t < lands ? middle.y + up * t - 0.5 * GRAVITY * t * t : rest + hop * t2 - 0.5 * GRAVITY * t2 * t2;

	mat3 spin = turn(normalize(r2 - 0.5 + 0.001), mix(5.0, 16.0, r.y) * heavy * moving);
	float left = 1.0 - smoothstep(stays - 0.5, stays, age);
	VERTEX = at + spin * (VERTEX - middle) * left * 1.2;
	NORMAL = spin * NORMAL;
}

void fragment() {
	// White-hot for an instant, then burnt and dark, so wreckage never looks like a live enemy.
	vec3 base = texture(colour, UV).rgb * tint.rgb;
	float burnt = smoothstep(0.2, 1.0, age);
	base *= mix(1.15, 0.62, burnt);
	ALBEDO = FRONT_FACING ? base : vec3(0.05);
	// Then a pale glow that fades while the pieces are in the air, so the eye can follow them.
	EMISSION = vec3(1.0, 0.93, 0.86) * ((1.0 - smoothstep(0.05, 0.16, age)) * 0.9
			+ (1.0 - smoothstep(0.1, 0.55, age)) * 0.35);
	ROUGHNESS = 0.8;
	METALLIC = 0.25;
}
