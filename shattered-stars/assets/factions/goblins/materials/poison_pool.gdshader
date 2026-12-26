shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform float grow : hint_range(0.0, 1.0) = 1.0;
instance uniform float fade : hint_range(0.0, 1.0) = 0.0;
instance uniform float seed : hint_range(0.0, 1.0) = 0.0;
varying vec2 pos;
varying vec2 deck;
void vertex() {
    pos = VERTEX.xz;
    VERTEX.y = 0.06;
    deck = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
float hash21(vec2 p) {
    vec3 q = fract(p.xyx * vec3(0.1031,0.1030,0.0973));
    q += dot(q, q.yzx + 33.33);
    return fract((q.x+q.y)*q.z);
}
float field(vec2 p) {
    vec2 a = floor(p);
    vec2 b = smoothstep(vec2(0.0),vec2(1.0),fract(p));
    return mix(mix(hash21(a),hash21(a+vec2(1.0,0.0)),b.x),
               mix(hash21(a+vec2(0.0,1.0)),hash21(a+1.0),b.x),b.y);
}
// Pigment and bubbles follow the deck, so a trail shares one liquid surface.
void fragment() {
    float r = length(pos);
    vec2 p = pos / max(r, 0.01) + seed * vec2(9.2, 7.3);
    float lobes = clamp(3.1 * (field(p * 2.4) - 0.5), -1.0, 1.0);
    float grit = field(deck * 16.0);
    float froth = field(deck * 6.7);
    float rough = 0.034 * (froth - 0.5) + 0.022 * (grit - 0.5);
    // Full spread: 62 mm lobes + 28 mm roughness + 10 mm feather.
    float reach = grow * (1.2 + 0.062 * lobes + rough + 0.53 * (1.0 - grow) * lobes);
    float edge = reach - r;
    float mask = smoothstep(-0.01, 0.01, edge) * smoothstep(0.0, 0.065, grow);

    vec2 bend = sin(deck.yx * vec2(4.2, 3.7) + TIME * vec2(0.42, -0.32));
    vec2 curl = deck * 2.1 + bend * 0.43;
    float clots = field(curl);
    float oil = field(curl * 1.8 + clots * 1.6);
    float wet = edge - fade * (1.27 + 0.59 * (froth - 0.5) + 0.27 * (grit - 0.5));
    float body = smoothstep(0.0, 0.30, wet);
    float film = mix(0.36, 0.94, smoothstep(0.0, 0.185, wet));
    float flecks = smoothstep(0.57, 0.78, grit);
    float scum = (1.0 - smoothstep(0.008, 0.063, abs(wet - 0.044 - rough)))
                 * smoothstep(0.59, 0.84, froth + (grit - 0.5) * 0.48);
    float pulp = smoothstep(0.18, 0.90, clots * 0.5 + oil * 0.36 + froth * 0.14);
    vec3 slime = mix(vec3(0.166, 0.164, 0.062), vec3(0.302, 0.356, 0.129), pulp);
    slime += vec3(0.032, 0.042, 0.018) * smoothstep(0.05, 0.89, edge);
    slime *= 0.96 + 0.04 * body;
    float sheen = smoothstep(0.62, 0.91, oil) * (1.0 - smoothstep(0.13, 0.34, abs(clots - 0.42)));
    slime += vec3(0.107, 0.103, 0.071) * sheen;
    slime = mix(slime, vec3(0.47, 0.476, 0.244), 0.59 * scum + 0.085 * flecks);

    vec2 cell = deck * 2.15;
    vec2 id = floor(cell);
    float h = hash21(id);
    vec2 jitter = vec2(hash21(id + 5.7), hash21(id - 3.2));
    vec2 q = fract(cell) - 0.21 - 0.58 * jitter;
    float age = fract(TIME * (0.28 + 0.28 * h) + jitter.y * 7.1);
    float size = (0.065 + 0.116 * h) * smoothstep(0.22, 0.92, age);
    float dome = (1.0 - smoothstep(size * 0.65, size + 0.025, length(q)))
                 * smoothstep(0.28, 0.55, age) * (1.0 - smoothstep(0.92, 0.99, age));
    float glint = 1.0 - smoothstep(0.0, size * 0.74 + 0.01, length(q + size * vec2(0.36, 0.39)));
    slime += body * dome * (vec3(0.34, 0.32, 0.18) * glint - vec3(0.068, 0.065, 0.039));
    ALBEDO = slime;
    ALPHA = mask * min(0.96, film + flecks * 0.52 + scum * 0.21)
            * smoothstep(-0.055, 0.0, wet) * (1.0 - smoothstep(0.79, 1.0, fade));
}
