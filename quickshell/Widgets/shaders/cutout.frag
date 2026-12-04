#version 440
// Cut-out: `source` with a hole under `mask`, sized so that nothing shows through at the icon's edge.
// The dock's background and rim are cut out under the icons, whose glass blurs a copy of them. The icons'
// stack (glass + tile) is translucent: alpha G inside, fading out at its edge in proportion to its shape
// s = m / G. Layered over the dock with "over", it covers the dock by s * G at an edge pixel, so to keep the
// total coverage the same as everywhere else (dock alpha * (1 - s) + glass alpha * s, a plain blend of the
// two), the dock is kept at (1 - s) / (1 - m). Without that the edge pixels' total alpha dips, and what's
// behind the dock (blurred by Hyprland, light behind a white window) shows as a faint glow along every
// icon's outline.
//
// G isn't constant: the glass blurs a copy of the dock, which fades out towards the dock's edge, and that's
// where the rim is. So G is read from the mask itself, as the highest alpha a few pixels around (inside the
// icon), capped at `glassAlphaMax` (what a plain stretch of the stack reaches), since a glyph on the icon
// is more opaque than the glass and would make the hole too small around it.
//
// Compile after editing:
//   /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o cutout.frag.qsb cutout.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float glassAlphaMax;    // the most alpha a plain stretch of an icon's stack has; 0: nothing is cut
    vec2 reach;             // how far around to look for G, in texture coordinates (a few px)
};

layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D mask;

void main() {
    float m = texture(mask, qt_TexCoord0).a;
    float keep = 1.0;
    if (glassAlphaMax > 0.0) {
        float g = m;
        for (int k = 0; k < 8; k++) {
            float ang = float(k) * 0.7853982;
            g = max(g, texture(mask, qt_TexCoord0 + reach * vec2(cos(ang), sin(ang))).a);
        }
        g = min(g, glassAlphaMax);
        float sh = clamp(m / (0.95 * g), 0.0, 1.0);                  // the icon's shape here (the 0.95: inside, m == g)
        keep = sh >= 1.0 ? 0.0 : clamp((1.0 - sh) / max(1.0 - m, 1e-4), 0.0, 1.0);
    }
    fragColor = texture(source, qt_TexCoord0) * keep * qt_Opacity;
}
