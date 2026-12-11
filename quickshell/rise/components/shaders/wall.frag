#version 440
// rise: wallpaper as an ink wash (dots 1 — kept name: 0 photo … 1 wash), mono — toned between lo (ink) and hi (paper),
// otherwise colour. A new wallpaper bleeds in like ink spreading through wet washi: a ragged front from origin, a dark
// wet rim at the crest. A side without a picture is transparent; the rim still runs across it.
// Uniforms are glyph's, unchanged (Wall.qml, GifDots.qml feed them).
// build: qsb --qt6 -o wall.frag.qsb wall.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;   // px
    vec2 origin; // px, where the bleed starts
    vec2 cropA;  // visible part of the texture (PreserveAspectCrop)
    vec2 cropB;
    vec4 lo;     // ink end of the tone
    vec4 hi;     // paper end
    vec4 bg;
    float pitch;  // grain / brush scale, px
    float dots;   // 0 photo … 1 ink wash
    float mono;   // 0 colour … 1 toned
    float bright; // 0 … 1: from background to picture
    float wave;   // 0 … 1
    float hasA;
    float hasB;
};
layout(binding = 1) uniform sampler2D srcA;
layout(binding = 2) uniform sampler2D srcB;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.02 + 3.1; a *= 0.5; }
    return v;
}

void main() {
    vec2 p = qt_TexCoord0 * size;

    // the bleed: distance from origin, roughened by noise so the front is a ragged ink edge
    float band = max(size.x, size.y) * 0.1;
    float far = length(max(origin, size - origin)) + band * 2.0;
    // never below 0: near the origin the noise could push it negative, and then a ragged dark rim sat in the middle
    // of the picture even at rest (wave 0), like a burn mark left over from the last change
    float dn = max(0.0, distance(p, origin) + (fbm(p / 140.0) - 0.5) * band * 2.2);
    float k = clamp((wave * far - dn) / band, 0.0, 1.0);
    float crest = 1.0 - abs(2.0 * k - 1.0);
    bool isB = k > 0.5;
    float has = isB ? hasB : hasA;

    // wet brush drift, stronger in the wash and at the crest
    float s = max(2.0, pitch);
    vec2 drift = (vec2(fbm(p / (s * 6.0)), fbm(p / (s * 6.0) + 7.3)) - 0.5) * s * (0.3 * dots + 2.0 * crest);
    vec2 uv = (p + drift) / size - 0.5;
    vec4 t = isB ? texture(srcB, uv * cropB + 0.5) : texture(srcA, uv * cropA + 0.5);
    vec3 rgb = t.rgb + bg.rgb * (1.0 - t.a);
    float l = dot(rgb, vec3(0.299, 0.587, 0.114));

    // the wash: six soft tonal steps, then sunk toward ink so text on top stays readable, with fine paper grain
    float n = 6.0;
    float wash = floor(l * n) / n + smoothstep(0.12, 0.88, fract(l * n)) / n;
    float g = fbm(p / max(1.5, s * 0.3));
    float tone = clamp(mix(l, wash, dots) + (g - 0.5) * 0.06 * dots, 0.0, 1.0);
    tone = pow(tone, mix(1.0, 1.55, dots));
    vec3 toned = mix(lo.rgb, hi.rgb, tone);
    vec3 col = has > 0.5 ? mix(bg.rgb, mix(rgb, toned, mono), bright) : bg.rgb;

    // wet rim: ink pools at the crest
    col = mix(col, lo.rgb, 0.55 * crest);
    float a = has > 0.5 ? 1.0 : smoothstep(0.0, 0.6, crest) * 0.85;
    fragColor = vec4(col * a, a) * qt_Opacity;
}
