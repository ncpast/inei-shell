#version 440
// Coloured icon: a solid tile (dark in dark mode, white in light mode) with the icon's symbol in the
// accent colour, whatever the icon's original colours were.
//
// Built from two parts:
//   - the tile: darkColor / lightColor, lighter at the top and darker at the bottom (`gradient`),
//     with a thin light bevel along the icon's edge (`rim`), like the icon theme's own dark icons
//   - the symbol: found like in tinted_icon.frag, then painted accent instead of the tile's colours
//
// The tile's colours are sampled just inside the icon's edge (any colour seen at 3+ points, so
// gradient and two-tone tiles work); pixels that differ from all of them are the symbol. Icons
// without a full tile (e.g. a folder shape) are treated as all symbol.
//
// Corners: the output is cut to the icon's own alpha, so rounded corners stay as they are. A thin
// band along the icon's outer edge is always tile (icons often have a slightly different coloured /
// soft border there, which would otherwise show as an accent outline), and the bevel follows the
// edge all the way round, corners included.
//
// Detail mode (glyphDetail = 1, per app: Theme.iconOptions "detail"): for icons whose symbol has parts
// of different colours that would otherwise all become the same flat accent (a calculator: dark body,
// a grey screen, orange buttons). The symbol's strength then follows its own colours: darker original
// colours stay full, parts lighter than the body dim down a lot (a screen), saturated colours (orange
// keys) sit mid-way.
//
// Compile after editing:
//   /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o colored_icon.frag.qsb colored_icon.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 tint;          // Theme.accent: the symbol's colour
    vec4 tileColor;     // the tile: Theme.desktop_icon_dark_color, or the light one in light mode
    float lightTile;    // 1: the tile is light (the symbol is not brightened, it would vanish on it)
    float gradient;     // how much lighter the tile is at the top than at the bottom
    float rim;          // 0..1: strength of the light bevel along the tile's edge (0 = none)
    float gloss;        // strength of the sheen across the top (Theme.desktop_icon_gloss)
    float glyphScale;   // < 1 shrinks the symbol towards the centre (for symbols that run off the tile)
    float glyphDetail;  // 1: the symbol's strength follows its colours (see above), 0: flat
    float detailRef;    // detail mode: x (0..1) where the symbol's main body is plain, to compare against
};

layout(binding = 1) uniform sampler2D source;

// alpha at uv, 0 outside the texture (sampling clamps to the edge pixels otherwise, so a shape that
// touches its texture's border would seem to continue past it and get no rim there)
float alphaAt(vec2 uv) {
    if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return 0.0;
    return texture(source, uv).a;
}

vec4 unpremul(vec4 c) { return c.a > 0.0 ? vec4(c.rgb / c.a, c.a) : vec4(0.0); }

// lowest alpha around uv at distance r, in 8 directions (how close the shape's edge is)
float minAlpha(vec2 uv, float r) {
    float m = 1.0;
    for (int k = 0; k < 8; k++) {
        float ang = float(k) * 0.7853982;
        m = min(m, alphaAt(uv + r * vec2(cos(ang), sin(ang))));
    }
    return m;
}

void main() {
    // --- the tile's colours: samples just inside the edge. A colour counts as tile if it shows
    //     up at 3+ of the sample points, so two-tone and gradient tiles are fully covered, while a
    //     symbol that merely touches the edge (one or two points) still counts as symbol.
    const int N = 10;
    // ~13% in from the edges: still on the tile for icons with transparent padding around it
    // (common, ~6-10%), and inside the rounded corners
    vec2 pts[N] = vec2[N](vec2(0.25, 0.14), vec2(0.50, 0.13), vec2(0.75, 0.14),
                          vec2(0.25, 0.86), vec2(0.50, 0.87), vec2(0.75, 0.86),
                          vec2(0.13, 0.35), vec2(0.13, 0.65), vec2(0.87, 0.35), vec2(0.87, 0.65));
    vec4 s[N];
    int opaque = 0;
    for (int i = 0; i < N; i++) {
        s[i] = unpremul(texture(source, pts[i]));
        if (s[i].a > 0.9) opaque++;
    }
    // no full tile (e.g. a folder shape): the whole shape is symbol
    bool hasTile = opaque >= 8;

    // which samples are real tile colours: close to at least two others
    bool ok[N];
    for (int i = 0; i < N; i++) {
        ok[i] = false;
        if (s[i].a <= 0.9) continue;
        int support = 0;
        for (int j = 0; j < N; j++)
            if (j != i && s[j].a > 0.9 && distance(s[i].rgb, s[j].rgb) < 0.18) support++;
        ok[i] = support >= 2;
    }

    // --- this pixel. The tile keeps the icon's own shape (c); the symbol is read from a point
    //     scaled out from the centre (g), so glyphScale < 1 draws it smaller, inside the tile.
    vec4 c = unpremul(texture(source, qt_TexCoord0));
    float glyph = 1.0;
    float level = 1.0;      // strength of the symbol (detail mode)
    if (hasTile) {
        vec2 guv = 0.5 + (qt_TexCoord0 - 0.5) / glyphScale;
        bool inside = all(greaterThanEqual(guv, vec2(0.0))) && all(lessThanEqual(guv, vec2(1.0)));
        vec4 g = inside ? unpremul(texture(source, guv)) : vec4(0.0);
        // symbol amount = how far it is from the nearest tile colour
        float dmin = 1e9;
        for (int i = 0; i < N; i++)
            if (ok[i]) dmin = min(dmin, distance(g.rgb, s[i].rgb));
        // only where the scaled icon is opaque: its soft outer edge would otherwise show as a
        // faint outline when shrunk
        glyph = dmin < 1e8 ? smoothstep(0.14, 0.32, dmin) * smoothstep(0.85, 1.0, g.a) : 0.0;

        // a thin band along the icon's outer edge is always tile (see the top)
        float edgeBand = 1.0 - smoothstep(0.3, 0.9, minAlpha(qt_TexCoord0, 0.03));
        glyph *= 1.0 - edgeBand;

        if (glyphDetail > 0.0) {
            float lum = dot(g.rgb, vec3(0.299, 0.587, 0.114));
            float sat = max(g.rgb.r, max(g.rgb.g, g.rgb.b)) - min(g.rgb.r, min(g.rgb.g, g.rgb.b));
            // dark colours stay full (the body), lighter greys dim a lot (a screen); saturated colours
            // (orange keys) sit in between
            // A body that fades from dark to light (a calculator's) would pass for a screen further
            // down, so a part counts as lighter only against the body at the same height (sampled at
            // x = detailRef): the screen is lighter than the body beside it, the body is not.
            // The brightest of three samples (here and a little above): a thin dark outline along the body's
            // edge (curving up round a corner) would otherwise make a whole row look lighter than the body.
            float refLum = lum;
            float refMax = -1.0;
            for (int k = 0; k < 3; k++) {
                vec4 r = unpremul(texture(source, vec2(detailRef, guv.y - 0.015 * float(k))));
                if (r.a > 0.9) refMax = max(refMax, dot(r.rgb, vec3(0.299, 0.587, 0.114)));
            }
            if (refMax >= 0.0) refLum = refMax;
            float byLum = 0.88 - 0.66 * smoothstep(0.05, 0.12, lum - refLum);

            // Pixels along the symbol's outer edge are a blend of the symbol and the (lighter) tile, so
            // they'd pass for "lighter than the body" and turn into a dark outline. Only a part that's
            // surrounded by symbol (the screen) dims: next to the tile (or outside the icon) it doesn't.
            float edge = 0.0;
            for (int k = 0; k < 4; k++) {
                vec2 d = k == 0 ? vec2(0.012, 0.0) : (k == 1 ? vec2(-0.012, 0.0) : (k == 2 ? vec2(0.0, 0.012) : vec2(0.0, -0.012)));
                vec4 nb = unpremul(texture(source, guv + d));
                float nd = 1e9;
                for (int i = 0; i < N; i++)
                    if (ok[i]) nd = min(nd, distance(nb.rgb, s[i].rgb));
                if (nb.a < 0.5 || nd < 0.2) edge = 1.0;
            }
            byLum = mix(byLum, 0.88, edge);
            float detailLevel = mix(byLum, 0.50, smoothstep(0.35, 0.70, sat));
            level = mix(1.0, detailLevel, glyphDetail);
        }
    }

    // --- the tile: tileColor, lighter at the top and darker at the bottom (like the icon theme's own
    //     dark icons; the original's own shading isn't kept: gradient tiles would come out banded)
    float y = qt_TexCoord0.y;
    // (a light tile is already at the top of the range, so there the gradient runs from the tile's
    // colour down to darker instead of being cut off in its upper half)
    vec3 tile = clamp(tileColor.rgb + mix(0.5 - y, -y, lightTile) * gradient, 0.0, 1.0);

    // --- the symbol: accent, gradient from top to bottom. On a dark tile it's lightened at the top
    //     (lit from above) and the accent at the bottom; on a light tile it goes the other way, from
    //     the accent to slightly deeper, since a lightened accent would wash out on white.
    // (a very light accent, e.g. white in focus mode, is darkened for a light tile: it would vanish)
    vec3 tintLight = tint.rgb * min(1.0, 0.6 / max(dot(tint.rgb, vec3(0.2126, 0.7152, 0.0722)), 0.001));
    vec3 glyphDark  = mix(mix(tint.rgb, vec3(1.0), 0.40), tint.rgb, y);
    vec3 glyphLight = mix(tintLight, tintLight * 0.75, y);
    vec3 glyphCol = mix(glyphDark, glyphLight, lightTile);

    // soft sheen over the top part (as in tinted_icon.frag); on a light tile only the symbol gets it,
    // the tile is already as light as it gets
    float sheen = gloss * (1.0 - smoothstep(0.0, 0.55, y));
    glyphCol += vec3(sheen * 0.5) * (1.0 - lightTile);
    tile += vec3(sheen) * (1.0 - lightTile);

    float gl = glyph * level;
    vec3 rgb = mix(tile, glyphCol, gl);

    // --- bevel: a thin light rim along the icon's outer edge, like the icon theme's own dark icons
    // (e.g. a terminal / Telegram): brightest at the top-left and bottom-right corners (equally),
    // fading along the edges to about half by their middle and to nothing at the top-right and
    // bottom-left corners. The line keeps the same thickness all the way round; only its opacity
    // changes.
    //   - outward direction of the edge: from the alpha gradient (8 directions, smooth)
    //   - thickness: alpha measured straight outward from the pixel (so convex corners don't get a
    //     thicker band), at two distances for a soft inward fade
    //   - strength: by position, distance from the top-left / bottom-right corner along x + y
    vec2 gsum = vec2(0.0);
    for (int k = 0; k < 8; k++) {
        float ang = float(k) * 0.7853982;
        vec2 dir = vec2(cos(ang), sin(ang));
        gsum += dir * alphaAt(qt_TexCoord0 + dir * 0.02);
    }
    if (dot(gsum, gsum) > 1e-4) {
        vec2 n = normalize(-gsum);                                    // points out of the shape
        float onEdge = 0.6 * (1.0 - smoothstep(0.3, 0.95, alphaAt(qt_TexCoord0 + n * 0.012)))
                     + 0.4 * (1.0 - smoothstep(0.3, 0.95, alphaAt(qt_TexCoord0 + n * 0.025)));
        float sPos = qt_TexCoord0.x + qt_TexCoord0.y;                 // 0 top left .. 2 bottom right
        // top left: soft, reaching about to the middle of the edges; bottom right: same strength,
        // but shorter (like the icon theme's terminal icon)
        float tl = 1.0 - smoothstep(0.25, 1.05, sPos);
        float br = 1.0 - smoothstep(0.2, 0.75, 2.0 - sPos);
        float light = max(tl, br);
        // a white tile has nothing lighter to bevel with: the rim shades it darker instead
        vec3 rimCol = mix(vec3(1.0), vec3(0.0), lightTile * 0.35);
        rgb = mix(rgb, rimCol, min(rim * onEdge * light, 1.0));
    }

    fragColor = vec4(rgb, 1.0) * c.a * qt_Opacity;
}
