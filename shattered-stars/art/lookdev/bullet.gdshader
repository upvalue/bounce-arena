shader_type spatial;
// Bullets are flat shapes: a dart, or a jagged star once your own shot can hurt you.
// The dark edge keeps them visible on pale ground, where a glow alone disappears.
render_mode unshaded, depth_draw_never, cull_disabled;

uniform vec3 color : source_color;
uniform vec3 core : source_color = vec3(1.0);
uniform vec3 edge : source_color = vec3(0.0);
uniform float armed = 0.0;
uniform float halo = 0.5;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d; // 0 in the middle, 1 at the shape's edge
	if (armed > 0.5) {
		float a = atan(p.y, p.x);
		float turn = a / TAU * 7.0 + 3.5;
		float reach = 0.42 + 0.34 * fract(sin(floor(mod(turn, 7.0)) * 12.9 + 1.7) * 43.7); // uneven splinters
		float spike = 1.0 - abs(fract(turn) * 2.0 - 1.0);
		d = length(p) / mix(0.17, reach, spike * spike);
	} else {
		d = length(vec2(p.x / 0.17, max(abs(p.y) - 0.22, 0.0) / 0.24));
	}
	float w = fwidth(d);
	float body = 1.0 - smoothstep(1.0 - w, 1.0, d);
	float rim = 1.0 - smoothstep(1.4 - w, 1.4, d);
	float glow = pow(max(1.0 - length(p), 0.0), 2.0) * halo;
	vec3 c = mix(color, core, 1.0 - smoothstep(0.45 - w, 0.45, d));
	ALBEDO = mix(mix(color, edge, rim), c, body);
	ALPHA = max(rim * 0.9, glow * (1.0 - rim));
	ALPHA = max(ALPHA, body);
}
