#version 440
// The dock's background (and the cut-out of its shadow): `mask` holds a shape rendered at several times the
// screen's resolution (the dock's union frame: the bar and the icons' silhouettes). Each output pixel
// averages a 4x4 grid of that mask over one pixel, so the shape's edge is anti-aliased whatever the
// texture's own filtering does (a plain linear read of a 4x texture only picks 2x2 of the 16 texels).
//   inv = 0: the shape in `color`  (the fill)
//   inv = 1: `source` with the shape cut out of it  (the shadow, cut out under the dock)
//
// Compile after editing:
//   /usr/lib/qt6/bin/qsb --glsl "100 es,300 es,120,150" --hlsl 50 --msl 12 -o union_fill.frag.qsb union_fill.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 color;         // the fill, not premultiplied
    vec2 texel;         // one pixel of the item, in texture coordinates (1 / width, 1 / height)
    float inv;
};

layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D mask;

void main() {
    float m = 0.0;
    for (int j = 0; j < 4; j++)
        for (int i = 0; i < 4; i++)
            m += texture(mask, qt_TexCoord0 + (vec2(float(i), float(j)) + 0.5 - 2.0) * 0.25 * texel).a;
    m /= 16.0;

    if (inv > 0.5)
        fragColor = texture(source, qt_TexCoord0) * (1.0 - m) * qt_Opacity;
    else
        fragColor = vec4(color.rgb * color.a, color.a) * m * qt_Opacity;
}
