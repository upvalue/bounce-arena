shader_type spatial;
// Where a shell will land. A ring stays put while another closes in on the middle.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.16, 0.08);
/** 0 when it's thrown, 1 as it lands. */
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ring = smoothstep(0.07, 0.03, abs(r - 0.9)) * step(0.35, fract(atan(p.x, p.y) / TAU * 12.0));
	float closing = smoothstep(0.06, 0.02, abs(r - 0.9 * (1.0 - progress)));
	float inside = step(r, 0.9) * mix(0.06, 0.3, progress * progress);
	ALBEDO = tint;
	ALPHA = max(max(ring, closing) * 0.9, inside) * step(r, 1.0);
}
