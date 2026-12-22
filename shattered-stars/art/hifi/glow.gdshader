shader_type spatial;
// Lamps, visors, screens, and the shards of a bounced shot: hot in the middle of each face, coloured at its edges.
render_mode unshaded, shadows_disabled;
uniform vec3 colour = vec3(1.0);
uniform vec3 core = vec3(1.0);
uniform float facet = 0.0;
uniform float root = 0.0; // above 0: white-hot at the centre, cooling to the colour this far out, in metres
varying float out_;

void vertex() {
	out_ = length(VERTEX);
}

void fragment() {
	float f = pow(max(dot(NORMAL, VIEW), 0.0), 1.5);
	if (root > 0.0) {
		float heat = 1.0 - smoothstep(0.05, root, out_);
		ALBEDO = mix(mix(colour * vec3(1.0, 0.93, 0.5), mix(colour, core, 0.35), smoothstep(0.35, 0.95, f)), core * 1.25, heat * (0.45 + 0.55 * f));
	} else {
		ALBEDO = mix(colour * (1.0 - 0.45 * facet), core, f * 0.85);
	}
}
