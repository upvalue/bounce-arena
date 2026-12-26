shader_type spatial;
// Every solid surface. Rooms carry baked light; characters work theirs out from the lamp list.
// Lamps never go through the engine's own lights, so there is no limit per object and one
// draw call per material. Only the overhead key light is a real light, for its moving shadows.
render_mode specular_disabled, ambient_light_disabled;

uniform sampler2D colour_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : repeat_enable, filter_linear_mipmap_anisotropic, hint_normal;
uniform sampler2D surface_map : repeat_enable, filter_linear_mipmap_anisotropic; // shade, roughness, metal
uniform sampler2D glow_map : repeat_enable, filter_linear_mipmap, hint_default_black;
uniform sampler2D baked : filter_linear, hint_default_black;
uniform float has_bake = 0.0;
uniform float glow_strength = 1.0;
uniform float exposure = 1.0;
uniform float relief = 1.0;
uniform vec3 tint = vec3(1.0);
uniform vec3 ambient = vec3(0.05, 0.045, 0.07); // characters only
uniform vec3 rim = vec3(0.0);
uniform vec3 sky = vec3(0.30, 0.28, 0.42); // what metal reflects

const int LAMPS = 16;
const int SHOTS = 24;
uniform vec4 lamp_at[16];
uniform vec4 lamp_colour[16];
uniform vec4 shot_at[24];
uniform vec4 shot_colour[24];

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 a = texture(colour_map, UV).rgb * tint;
	vec3 s = texture(surface_map, UV).rgb;
	vec3 t = texture(normal_map, UV).xyz * 2.0 - 1.0;
	t.xy *= relief;
	t.z = sqrt(max(1.0 - dot(t.xy, t.xy), 0.05));
	vec3 flat_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	NORMAL = normalize(TANGENT * t.x + BINORMAL * t.y + NORMAL * t.z);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - place);
	float gloss = exp2(10.0 * (1.0 - s.g) + 1.0);
	float shine = (gloss + 8.0) * 0.012 * mix(0.05, 1.0, s.b);

	// Lamps: how much the bumps catch each one, and the highlight it leaves.
	vec3 lit = ambient * (0.6 + 0.4 * n.y);
	vec3 spec = vec3(0.0);
	float bumped = 0.12 * max(n.y, 0.0) + 0.02;
	float smooth_ = 0.12 * max(flat_n.y, 0.0) + 0.02;
	for (int i = 0; i < LAMPS; i++) {
		vec3 d = lamp_at[i].xyz - place;
		float r2 = dot(d, d);
		float power = lamp_colour[i].a / (r2 + 0.25) * smoothstep(64.0, 16.0, r2);
		vec3 l = d * inversesqrt(r2);
		float f = max(dot(n, l), 0.0);
		bumped += f * power;
		smooth_ += max(dot(flat_n, l), 0.0) * power;
		lit += lamp_colour[i].rgb * power * mix(max(dot(n, l) * 0.8 + 0.2, 0.0), 0.0, has_bake);
		spec += lamp_colour[i].rgb * power * f * pow(max(dot(n, normalize(l + eye)), 0.0), gloss);
	}
	if (has_bake > 0.5) {
		vec3 b = texture(baked, UV2).rgb;
		lit = pow(b, vec3(2.2)) * 4.0 * exposure * clamp(bumped / smooth_, 0.25, 2.2);
	}
	float room_light = dot(lit, vec3(0.33)); // how bright it is here, for reflections
	for (int i = 0; i < SHOTS; i++) {
		vec3 d = shot_at[i].xyz - place;
		float r2 = dot(d, d);
		float power = shot_colour[i].a / (r2 + 0.5) * smoothstep(12.0, 2.0, r2);
		vec3 l = d * inversesqrt(r2);
		float f = max(dot(n, l), 0.0);
		lit += shot_colour[i].rgb * power * f;
		spec += shot_colour[i].rgb * power * f * pow(max(dot(n, normalize(l + eye)), 0.0), gloss);
	}
	vec3 tone = mix(vec3(1.0), a * 1.6, s.b);
	vec3 bounce = reflect(-eye, n);
	vec3 mirror = mix(vec3(0.02), sky, smoothstep(-0.2, 0.9, bounce.y)) * (0.15 + room_light * 2.0) * (1.0 - s.g) * mix(0.10, 1.4, s.b);
	vec3 linear = pow(a, vec3(2.2)) * lit * (1.0 - 0.55 * s.b) * s.r + (spec * shine + mirror) * pow(tone, vec3(2.2)) * s.r;
	float edge = pow(1.0 - max(dot(n, eye), 0.0), 3.0);
	linear += rim * edge * (0.4 + 0.6 * max(n.y, 0.0));
	// This renderer shows shader values unchanged, so convert to screen colour here.
	EMISSION = pow(linear, vec3(1.0 / 2.2)) + texture(glow_map, UV).rgb * glow_strength;
	ALBEDO = a * s.r;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR * 0.3183;
}
