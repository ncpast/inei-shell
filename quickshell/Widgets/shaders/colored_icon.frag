#version 440
// Coloured icon: a solid tile (dark in dark mode, white in light mode) with the icon's symbol in the
// accent colour, whatever the icon's original colours were.
//
// Built from two parts:
//   - the tile: darkColor / lightColor, lighter at the top and darker at the bottom (`gradient`),
//     with a thin light bevel along the icon's edge (`rim`), like the icon theme's own dark icons
//   - the symbol: found like in tinted_icon.frag, then painted accent instead of the tile's colours
// No sheen: the dark icons the tile stands in for already have their own gloss.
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
// Own colours (ownColor = 1, neutral dark mode): same dark tile, but the symbol is painted with two colours taken
// from the icon itself (top and bottom, one fade between them; palTop / palBot below), instead of `tint`.
// Telegram's white plane stays white; Steam's and Discord's (white on a coloured tile) take the tile's colours.
// The symbol's shape is found exactly as in coloured mode; only its colours differ.
//
// Compile after editing:
//   /usr/lib/qt6/bin/qsb --glsl "100 es,300 es,120,150" --hlsl 50 --msl 12 -o colored_icon.frag.qsb colored_icon.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 tint;          // Theme.colored_icon_color: the symbol's colour
    vec4 tileColor;     // the tile: Theme.desktop_icon_dark_color, or the light one in light mode
    float lightTile;    // 1: the tile is light (the symbol is not brightened, it would vanish on it)
    float gradient;     // how much lighter the tile is at the top than at the bottom
    float rim;          // 0..1: strength of the light bevel along the tile's edge (0 = none)
    float glyphScale;   // < 1 shrinks the symbol towards the centre (for symbols that run off the tile)
    float glyphDetail;  // 1: the symbol's strength follows its colours (see above), 0: flat
    float detailRef;    // detail mode: x (0..1) where the symbol's main body is plain, to compare against
    float ownColor;     // 1: neutral dark mode: the symbol takes two colours from the icon (see above) instead of `tint`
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

// The tile's sample colours and which of them count as tile, filled in main(). Kept at module level
// instead of passed as array arguments: those get copied with array initializers, which GLSL ES 1.00
// does not have (NVIDIA rejects them).
vec3 tileCols[10];
bool tileOk[10];

// How much of the symbol a colour is: 0 = tile, 1 = symbol (the distance to the nearest tile colour).
float symbolAmount(vec3 col) {
    float d = 1e9;
    for (int i = 0; i < 10; i++)
        if (tileOk[i]) d = min(d, distance(col, tileCols[i]));
    if (d > 1e8) return 1.0;
    return smoothstep(0.14, 0.32, d);
}

void main() {
    // --- the tile's colours: samples just inside the edge. A colour counts as tile if it shows
    //     up at 3+ of the sample points, so two-tone and gradient tiles are fully covered, while a
    //     symbol that merely touches the edge (one or two points) still counts as symbol.
    const int N = 10;
    const float COMPLEX_CELLS = 4.0;      // this many distinct colours in the symbol (Chrome 6, GIMP 4; Brave, Steam, a calculator 1-2): white
    // ~13% in from the edges: still on the tile for icons with transparent padding around it
    // (common, ~6-10%), and inside the rounded corners
    // filled one by one: GLSL ES 1.00 / GLSL 1.20 have no array constructors (NVIDIA rejects them)
    vec2 pts[N];
    pts[0] = vec2(0.25, 0.14); pts[1] = vec2(0.50, 0.13); pts[2] = vec2(0.75, 0.14);
    pts[3] = vec2(0.25, 0.86); pts[4] = vec2(0.50, 0.87); pts[5] = vec2(0.75, 0.86);
    pts[6] = vec2(0.13, 0.35); pts[7] = vec2(0.13, 0.65); pts[8] = vec2(0.87, 0.35); pts[9] = vec2(0.87, 0.65);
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
    float tileLum = 0.0, nTile = 0.0;
    for (int i = 0; i < N; i++)
        if (ok[i]) { tileLum += dot(s[i].rgb, vec3(0.299, 0.587, 0.114)); nTile += 1.0; }
    tileLum = nTile > 0.0 ? tileLum / nTile : 0.0;
    // the original tile's colour at the top and at the bottom (ownColor: a coloured tile with a white symbol,
    // like Steam's or Discord's, hands its colours to the symbol)
    vec3 tTop = vec3(0.0), tBot = vec3(0.0);
    float nTop = 0.0, nBot = 0.0, tileChroma = 0.0;
    for (int i = 0; i < N; i++) {
        if (!ok[i]) continue;
        tileChroma += max(s[i].r, max(s[i].g, s[i].b)) - min(s[i].r, min(s[i].g, s[i].b));
        if (i < 3) { tTop += s[i].rgb; nTop += 1.0; }
        else if (i < 6) { tBot += s[i].rgb; nBot += 1.0; }
    }
    tileChroma = nTile > 0.0 ? tileChroma / nTile : 0.0;
    for (int i = 0; i < N; i++) { tileCols[i] = s[i].rgb; tileOk[i] = ok[i]; }
    tTop = nTop > 0.0 ? tTop / nTop : tBot / max(nBot, 1.0);
    tBot = nBot > 0.0 ? tBot / nBot : tTop;
    // ownColor: the symbol's two colours (top, bottom), read from the icon's own pixels on a 16 x 16 grid: the opaque
    // points that aren't tile vote, closer to the top / the bottom counting more for that
    // colour. The symbol is then one flat shape with a single fade between the two colours:
    //   - a symbol with one dominant hue: that hue's colour (weighted by chroma; Chrome's red, green, yellow and blue
    //     would average to mud, so only the strongest hue and its neighbours count)
    //   - a mostly grey symbol (a calculator, with a few orange keys): the grey
    //   - a complex icon (many distinct colours, e.g. Chrome's, GIMP's): white
    //   - a white / grey symbol on a coloured tile (Steam, Discord, Spotify): the tile's top and bottom colours
    vec3 palTop = tint.rgb, palBot = tint.rgb;
    if (ownColor > 0.5) {
        vec3 sumT = vec3(0.0), sumB = vec3(0.0), plainT = vec3(0.0), plainB = vec3(0.0);
        float nT = 0.0, nB = 0.0, pT = 0.0, pB = 0.0, gch = 0.0, gn = 0.0;
        float nAll = 0.0, nChrom = 0.0;
        float mass[12];
        float cells[27];
        for (int b = 0; b < 12; b++) mass[b] = 0.0;
        for (int b = 0; b < 27; b++) cells[b] = 0.0;
        for (int pass = 0; pass < 2; pass++) {
            int bestBin = 0;
            if (pass == 1) {
                float best = -1.0;
                for (int b = 0; b < 12; b++) {
                    // neighbours wrap around the hue circle (no integer % in GLSL ES 1.00 / GLSL 1.20)
                    float sc = mass[b] + 0.5 * (mass[b == 0 ? 11 : b - 1] + mass[b == 11 ? 0 : b + 1]);
                    if (sc > best) { best = sc; bestBin = b; }
                }
            }
            for (int i = 0; i < 256; i++) {
                vec2 uv = (vec2(mod(float(i), 16.0), floor(float(i) / 16.0)) + 0.5) / 16.0;
                vec4 q = unpremul(texture(source, uv));
                if (q.a < 0.9) continue;
                if (symbolAmount(q.rgb) < 0.5) continue;
                float qmx = max(q.r, max(q.g, q.b)), qch = qmx - min(q.r, min(q.g, q.b));
                float qh = qch < 1e-4 ? 0.0 : (qmx == q.r ? mod((q.g - q.b) / qch, 6.0) : (qmx == q.g ? (q.b - q.r) / qch + 2.0 : (q.r - q.g) / qch + 4.0)) / 6.0;
                int bin = int(mod(floor(qh * 12.0), 12.0));
                if (pass == 0) {
                    nAll += 1.0;
                    float ql = dot(q.rgb, vec3(0.299, 0.587, 0.114));
                    int cell = qch > 0.15 ? bin * 2 + (qmx < 0.6 ? 0 : 1) : 24 + (ql < 0.3 ? 0 : (ql < 0.7 ? 1 : 2));
                    if (qch > 0.15) {
                        nChrom += 1.0;
                        for (int b = 0; b < 12; b++)
                            if (b == bin) mass[b] += qch * qch + 0.01;
                    }
                    for (int b = 0; b < 27; b++)
                        if (b == cell) cells[b] += 1.0;
                    continue;
                }
                float wt0 = (1.0 - uv.y) * (1.0 - uv.y), wb0 = uv.y * uv.y;
                plainT += q.rgb * wt0; pT += wt0;
                plainB += q.rgb * wb0; pB += wb0;
                int dist = bin > bestBin ? bin - bestBin : bestBin - bin; // no integer abs() in GLSL 1.20
                if (dist > 1 && 12 - dist > 1) continue; // hue-circle distance > 1 bin, without integer min()
                float wc = 0.05 + qch;
                sumT += q.rgb * wt0 * wc; nT += wt0 * wc;
                sumB += q.rgb * wb0 * wc; nB += wb0 * wc;
                gch += qch; gn += 1.0;
            }
        }
        // how many distinct colours (hue x light / dark, or grey level) take up 4%+ of the symbol
        float nCells = 0.0;
        for (int b = 0; b < 27; b++)
            if (cells[b] >= 0.04 * nAll) nCells += 1.0;
        float chromFrac = nAll > 0.0 ? nChrom / nAll : 0.0;


        if (nAll > 0.0) {
            bool coloured = chromFrac >= 0.6 && gn > 0.0;
            vec3 a = coloured ? (nT > 0.0 ? sumT / nT : sumB / max(nB, 0.001)) : (pT > 0.0 ? plainT / pT : plainB / max(pB, 0.001));
            vec3 b2 = coloured ? (nB > 0.0 ? sumB / nB : a) : (pB > 0.0 ? plainB / pB : a);
            palTop = a; palBot = b2;
        }
        float topMax = max(palTop.r, max(palTop.g, palTop.b)), botMax = max(palBot.r, max(palBot.g, palBot.b));
        if (nAll > 0.0 && gn > 0.0 && gch / gn < 0.15 && tileChroma > 0.25 && chromFrac < 0.6) {
            // the tile's colours: bright at the top, deeper at the bottom
            palTop = tTop * (0.92 / max(max(tTop.r, max(tTop.g, tTop.b)), 0.001));
            palBot = tBot * (0.62 / max(max(tBot.r, max(tBot.g, tBot.b)), 0.001));
        } else {
            // a mostly grey symbol (a calculator: grey body, a few orange keys) is plain grey, with no cast from the keys
            if (chromFrac < 0.6) {
                palTop = vec3(dot(palTop, vec3(0.299, 0.587, 0.114)));
                palBot = vec3(dot(palBot, vec3(0.299, 0.587, 0.114)));
                topMax = palTop.r; botMax = palBot.r;
            }
            // dark colours are lifted so they don't vanish on the dark tile (a grey symbol more: light grey, not murky)
            float liftT = chromFrac < 0.6 ? 0.80 : 0.65, liftB = chromFrac < 0.6 ? 0.58 : 0.50;
            palTop *= max(topMax, liftT) / max(topMax, 0.001);
            palBot *= max(botMax, liftB) / max(botMax, 0.001);
            float lt = dot(palTop, vec3(0.299, 0.587, 0.114)), lb = dot(palBot, vec3(0.299, 0.587, 0.114));
            float satBoost = chromFrac >= 0.6 ? 1.25 : 1.0;
            palTop = clamp(vec3(lt) + (palTop - lt) * satBoost, 0.0, 1.0);
            palBot = clamp(vec3(lb) + (palBot - lb) * satBoost, 0.0, 1.0);
            if (nCells >= COMPLEX_CELLS) { palTop = vec3(0.97); palBot = vec3(0.72); }
        }
    }
    float ownDim = 1.0;     // ownColor + detail: lighter-than-body neutral parts (a screen) go dark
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
            // (coloured parts, a calculator's orange keys, go dark as well: in a one-colour symbol they'd otherwise
            // vanish into the body, while its white keys show as holes)
            ownDim = mix(byLum / 0.88, 0.2, smoothstep(0.35, 0.70, sat));
            float detailLevel = mix(byLum, 0.50, smoothstep(0.35, 0.70, sat));
            level = mix(1.0, detailLevel, glyphDetail * (1.0 - ownColor));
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
    if (ownColor > 0.5)
        glyphCol = mix(palTop, palBot, y) * mix(1.0, ownDim, glyphDetail);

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
