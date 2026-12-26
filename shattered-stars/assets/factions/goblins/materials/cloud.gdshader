shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

float hash(vec2 p) {
    vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float mist(vec2 p) {
    vec2 cell = floor(p);
    vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
    return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
               mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), f.x), f.y);
}

void vertex() {
    VERTEX.y += 0.31;
}

void fragment() {
    vec2 p = UV - vec2(0.5);
    vec2 drift = vec2(0.073, -0.114) * TIME;
    float billow = mist(p * 6.0 + drift);
    float field = 0.52 * billow + 0.34 * mist(p * 12.0 - drift)
        + 0.14 * mist(p * 29.0 + drift);
    float radius = length(p) + 0.15 * (0.5 - billow) + 0.055 * (0.5 - field);
    float edge = (1.0 - smoothstep(0.36, 0.465, radius))
        * (1.0 - smoothstep(0.455, 0.5, length(p)));
    float rim = smoothstep(0.22, 0.36, radius);
    float spores = 0.0;
    for (int i = 0; i < 8; i++) {
        float k = float(i);
        float phase = 2.4 * k + 0.28 * sin(k * 4.0) + TIME * (0.12 + 0.014 * k);
        vec2 center = vec2(cos(phase), sin(phase)) * (0.11 + 0.026 * k)
            + 0.044 * vec2(sin(phase * 2.0), cos(phase * 3.0));
        spores = max(spores, 1.0 - smoothstep(0.004, 0.024 + 0.0065 * mod(k, 3.0), length(p - center)));
    }
    float swell = smoothstep(0.22, 0.77, field);
    vec3 fog = mix(vec3(0.154, 0.133, 0.139), vec3(0.331, 0.333, 0.198),
        min(1.0, swell + 0.27 * rim));
    ALBEDO = mix(fog, vec3(0.064, 0.054, 0.048), spores);
    ALPHA = edge * min(0.72, 0.39 + 0.19 * swell + 0.12 * rim + 0.25 * spores);
}
