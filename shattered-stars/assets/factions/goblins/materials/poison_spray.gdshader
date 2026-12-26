shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform float strength : hint_range(0.0, 1.0) = 1.0;
varying vec2 pos;
void vertex() {
    pos = vec2(VERTEX.x,-VERTEX.z);
}
vec2 random2(vec2 p) {
    vec3 q = fract(p.xyx*vec3(0.1031,0.103,0.0973));
    q += dot(q,q.yzx+33.33);
    return fract((q.xx+q.yz)*q.zy);
}
// Constant lateral coordinate follows a ray from the nozzle.
float streaks(vec2 stream, vec2 density, float speed) {
    vec2 p = (stream - vec2(0.0, TIME * speed)) * density;
    vec2 h = random2(floor(p));
    vec2 q = fract(p) - vec2(0.19 + 0.62 * h.x, 0.42 + 0.16 * h.y);
    q.x *= 1.68 + 0.92 * h.y + q.y;
    float size = 0.18 + 0.20 * h.x;
    return (1.0 - smoothstep(size * 0.29, size, length(q))) * smoothstep(0.18, 0.46, h.y);
}
void fragment() {
    float r = length(pos);
    float ray = pos.x / (0.076 + pos.y * 0.4663);
    float rush = r - TIME * 6.4;
    float tuft = sin(13.0 * ray + rush * 3.1) + 0.62 * sin(ray * 26.0 - rush * 5.6);
    float vapor = 0.5 + 0.5 * sin(4.5 * rush + sin(ray * 12.0) + tuft);
    float fringe = abs(ray) + 0.132 * tuft;
    float cone = (1.0 - smoothstep(0.69, 1.04, fringe))
                 * (1.0 - smoothstep(3.11 + vapor * 0.56, 4.0, r))
                 * (1.0 - smoothstep(0.93, 1.04, abs(ray)));
    float density = (1.0 - smoothstep(0.12, 3.7, r)) * 0.56 + 0.44;
    vec2 stream = vec2(ray, r + 0.23 * sin(8.0 * ray) + 0.13 * sin(19.0 * ray));
    float strands = streaks(stream, vec2(5.0, 1.78), 6.4);
    float spray = streaks(stream, vec2(10.0, 3.4), 8.3);
    float beads = (strands + spray * density) * smoothstep(-1.12, 0.38, tuft + density * 0.5);
    float fog = density * (0.51 + 0.34 * vapor + 0.13 * tuft);
    ALBEDO = mix(vec3(0.317, 0.36, 0.119), vec3(0.59, 0.57, 0.29), min(1.0, beads + 0.19 * vapor));
    ALPHA = strength * cone * min(0.93, fog + 0.87 * beads);
}
