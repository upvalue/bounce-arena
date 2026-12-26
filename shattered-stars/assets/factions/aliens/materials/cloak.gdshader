shader_type spatial;
// An alien fading out of sight. cloak 0 looks like the normal material, 1 is hidden.
// Three things still give it away: its violet light, a thin rim, and a ripple that runs along it.
render_mode depth_draw_always, cull_back;
instance uniform float cloak : hint_range(0.0, 1.0) = 0.0;
uniform float outline = 1.0; // how clearly the rim and the ripple show while hidden
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D surface : filter_linear_mipmap_anisotropic; // red: shade, green: roughness, blue: metal
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D glow : source_color, filter_linear_mipmap_anisotropic;

varying vec3 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec3 packed = texture(surface, UV).rgb;
	vec3 light = texture(glow, UV).rgb;
	ALBEDO = texture(colour, UV).rgb;
	AO = packed.r;
	AO_LIGHT_AFFECT = 0.45;
	ROUGHNESS = packed.g;
	METALLIC = packed.b;
	NORMAL_MAP = texture(relief, UV).rgb;
	// it goes in patches, not all at once
	float patches = 0.5 + 0.25 * sin(place.x * 9.0 + place.z * 5.0) + 0.25 * sin(place.z * 11.0 - place.x * 4.0 + 1.7);
	float gone = smoothstep(patches * 0.6, patches * 0.6 + 0.4, cloak);
	float edge = gone * (1.0 - gone) * 4.0;
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 1.5);
	float ripple = pow(0.5 + 0.5 * sin(place.z * 7.0 + place.x * 3.0 - TIME * 6.0), 6.0);
	float hint = 0.08 + (rim * 0.62 + ripple * 0.24) * outline;
	float lamp = max(light.r, light.b);
	EMISSION = light * mix(1.0, 1.2, gone) + vec3(0.20, 0.42, 0.40) * (edge * 0.35 + gone * (rim * 0.9 + ripple * 0.35) * outline);
	ALPHA = min(max(mix(1.0, hint, gone), smoothstep(0.1, 0.5, lamp) * 0.85), 1.0);
}
