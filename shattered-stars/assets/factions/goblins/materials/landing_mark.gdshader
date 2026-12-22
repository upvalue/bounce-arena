shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;
varying vec2 pos;
void vertex() {
    pos = VERTEX.xz;
    VERTEX.y = 0.07;
}
void fragment() {
    float r = length(pos);
    vec2 d = pos / max(r, 0.01);
    float bend = sin(d.x * 12.0 + d.y * 7.0);
    float scrape = sin(d.y * 32.0 + d.x * 24.0 + bend * 2.0);
    float grit = sin(dot(pos, vec2(61.0, -48.0)) + 1.6 * scrape);
    float ink = sin(d.x * 9.0 - d.y * 16.0 + scrape) + 0.45 * grit;
    float path = r - 1.2 + 0.022 * bend + 0.012 * scrape + 0.004 * grit;
    float width = 0.039 + 0.014 * ink + 0.007 * scrape;
    float outer = (1.0 - smoothstep(width - 0.012, width + 0.014, abs(path)))
                  * smoothstep(-1.22, -0.66, ink);
    float trail = (1.0 - smoothstep(0.006, 0.024, abs(path + 0.073 - 0.015 * grit)))
                  * smoothstep(0.38, 1.0, scrape);
    float closing = r - (1.065 + 0.024 * scrape - 0.018 * bend) * (1.0 - progress);
    float inner = (1.0 - smoothstep(0.026, 0.061, abs(closing) + 0.008 * grit))
                  * smoothstep(-1.2, -0.74, scrape + 0.32 * bend);
    ALBEDO = mix(vec3(0.56, 0.55, 0.271), vec3(0.705, 0.636, 0.43), max(inner, 0.38 + 0.28 * ink));
    ALPHA = 0.94 * max(inner, max(outer, trail * 0.78));
}
