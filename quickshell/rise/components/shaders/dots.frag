#version 440
// rise: the element as a sumi-e wash — luminance falls into soft ink tones between `ink` and `paper`, the sample
// drifts a little like a wet brush, and paper fibre grain sits on top. circ — keep only a circle with a ragged,
// hand-painted edge (album covers). pitch — scale of the grain and the brush drift, px.
// build: qsb --qt6 -o dots.frag.qsb dots.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;   // px
    float pitch; // grain / drift scale, px
    float circ;  // 1 — circle with a brushed edge
    vec4 ink;    // darkest tone
    vec4 paper;  // lightest tone
};
layout(binding = 1) uniform sampler2D source;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 1.7; a *= 0.5; }
    return v;
}

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec2 drift = (vec2(fbm(p / (pitch * 7.0)), fbm(p / (pitch * 7.0) + 7.3)) - 0.5) * pitch * 0.4;
    vec4 t = texture(source, (p + drift) / size);
    float l = dot(t.rgb, vec3(0.299, 0.587, 0.114));

    // five washes, blended softly at their borders
    float n = 5.0;
    float tone = floor(l * n) / n + smoothstep(0.15, 0.85, fract(l * n)) / n;
    // paper fibres: fine grain plus a few long streaks along x
    float g = fbm(p / max(1.5, pitch * 0.5)) * 0.7 + fbm(vec2(p.x / (pitch * 6.0), p.y / max(1.0, pitch * 0.4))) * 0.3;
    tone = clamp(tone + (g - 0.5) * 0.08, 0.0, 1.0);

    float a = t.a;
    if (circ > 0.5) {
        vec2 c = p - size * 0.5;
        float r = min(size.x, size.y) * 0.5;
        float ang = atan(c.y, c.x);
        float edge = r * (0.94 + 0.05 * fbm(vec2(ang * 2.5, 3.1)) + 0.012 * sin(ang * 23.0));
        a *= 1.0 - smoothstep(edge - 1.2, edge + 1.2, length(c));
    }
    fragColor = vec4(mix(ink.rgb, paper.rgb, tone) * a, a) * qt_Opacity;
}
