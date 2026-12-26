shader_type spatial;
// The ring under something to pick up, with a soft glow inside it. If it expires, the ring runs down like a clock.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(0.36, 1.0, 0.54);
/** How much of its time is left. 1 is a full ring. */
instance uniform float left : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ring = smoothstep(0.075, 0.035, abs(r - 0.88));
	// From the top, anticlockwise, so what is left shrinks clockwise.
	float turn = fract(atan(-p.x, -p.y) / TAU);
	float lit = max(step(turn, left), step(1.0, left));
	float glow = 0.3 * smoothstep(0.95, 0.2, r);
	ALBEDO = tint;
	ALPHA = max(ring * mix(0.14, 0.9, lit), glow);
}
