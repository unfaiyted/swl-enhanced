// The frame and the line of hints in Funcom's launcher, painted into a copy of its picture (32 bit, premultiplied, first line on top). No Windows calls.
#pragma once
#include "launch.h"
namespace launch {
struct Ink { uint8_t r, g, b; };
inline void dot(uint32_t* px, int x, int y, Ink c, float a) {
    if (x < 0 || y < 0 || x >= W || y >= H || a <= 0) return; if (a > 1) a = 1; uint32_t& p = px[y * W + x]; const float k = 1 - a;
    auto mix = [&](int s, float v) { return (uint32_t)(((p >> s) & 255) * k + v * a + .5f) << s; }; p = mix(24, 255) | mix(16, c.r) | mix(8, c.g) | mix(0, c.b);
}
inline float cover(float d) { return d < -.5f ? 1 : d > .5f ? 0 : .5f - d; }
inline float roundBox(float x, float y, const Box& b, float r) { float qx = fabsf(x - b.cx()) - (b.x1 - b.x0) / 2 + r, qy = fabsf(y - b.cy()) - (b.y1 - b.y0) / 2 + r; float ox = fmaxf(qx, 0), oy = fmaxf(qy, 0); return sqrtf(ox * ox + oy * oy) + fminf(fmaxf(qx, qy), 0) - r; }
// One light line a little outside the button, with a soft dark one on both sides, so that it also shows on the white page of the options. No glow and no colour: the launcher itself lights the button up.
inline void frame(uint32_t* px, const Box& at) {
    Box b = {at.x0 - 3, at.y0 - 3, at.x1 + 3, at.y1 + 3}; for (int y = (int)b.y0 - 4; y <= (int)b.y1 + 4; y++) for (int x = (int)b.x0 - 4; x <= (int)b.x1 + 4; x++) { float d = fabsf(roundBox(x + .5f, y + .5f, b, 5));
        dot(px, x, y, {20, 20, 20}, .5f * cover(d - 1.6f)); dot(px, x, y, {240, 240, 240}, cover(d - .6f)); }
}
enum Sign { S_CROSS, S_CIRCLE, S_SQUARE, S_STICK, S_SIDE, S_A, S_B, S_X };
inline float seg(float x, float y, float ax, float ay, float bx, float by) { float ux = bx - ax, uy = by - ay, t = ((x - ax) * ux + (y - ay) * uy) / (ux * ux + uy * uy); t = t < 0 ? 0 : t > 1 ? 1 : t; return hypotf(x - ax - ux * t, y - ay - uy * t); }
inline void sign(uint32_t* px, Sign s, float cx, float cy) { // a dark disc of 18 with the sign in white
    for (int y = (int)cy - 11; y <= (int)cy + 11; y++) for (int x = (int)cx - 11; x <= (int)cx + 11; x++) { float u = x + .5f - cx, v = y + .5f - cy, d = 99; dot(px, x, y, {38, 38, 38}, cover(hypotf(u, v) - 9));
        switch (s) {
        case S_CROSS: d = fminf(seg(u, v, -3.4f, -3.4f, 3.4f, 3.4f), seg(u, v, -3.4f, 3.4f, 3.4f, -3.4f)); break;
        case S_CIRCLE: d = fabsf(hypotf(u, v) - 4.4f); break;
        case S_SQUARE: d = fabsf(roundBox(u, v, {-3.8f, -3.8f, 3.8f, 3.8f}, .5f)); break;
        case S_STICK: d = fminf(fminf(seg(u, v, 0, -6, -2.6f, -3.6f), seg(u, v, 0, -6, 2.6f, -3.6f)), fminf(seg(u, v, 0, 6, -2.6f, 3.6f), seg(u, v, 0, 6, 2.6f, 3.6f))); d = fminf(d, fmaxf(hypotf(u, v) - 1.2f, 0)); break;
        case S_SIDE: d = fminf(fminf(seg(u, v, -6, 0, -3.6f, -2.6f), seg(u, v, -6, 0, -3.6f, 2.6f)), fminf(seg(u, v, 6, 0, 3.6f, -2.6f), seg(u, v, 6, 0, 3.6f, 2.6f))); d = fminf(d, fmaxf(hypotf(u, v) - 1.2f, 0)); break;
        case S_A: d = fminf(fminf(seg(u, v, -3.4f, 4.2f, 0, -4.4f), seg(u, v, 3.4f, 4.2f, 0, -4.4f)), seg(u, v, -2.2f, 1.6f, 2.2f, 1.6f)); break;
        case S_X: d = fminf(seg(u, v, -3.1f, -4.2f, 3.1f, 4.2f), seg(u, v, -3.1f, 4.2f, 3.1f, -4.2f)); break;
        case S_B: { float up = fabsf(roundBox(u, v, {-2.8f, -4.2f, 2.4f, 0, }, 1.8f)), low = fabsf(roundBox(u, v, {-2.8f, 0, 3, 4.2f}, 1.8f)); d = fminf(fminf(up, low), seg(u, v, -2.8f, -4.2f, -2.8f, 4.2f)); break; } }
        dot(px, x, y, {245, 245, 245}, cover(d - .8f)); }
}
struct Mask { const uint8_t* a; int w, h; }; // a word, painted elsewhere: how much of each point is ink
inline void word(uint32_t* px, const Mask& m, int x0, int y0) { for (int y = 0; y < m.h; y++) for (int x = 0; x < m.w; x++) dot(px, x0 + x, y0 + y, {38, 38, 38}, m.a[y * m.w + x] / 255.f); }
// The words, and the line they make: in the grey strip under the field for the news, from the left
enum Word { T_CHOOSE, T_NO, T_CLOSE, T_OPTIONS, T_SCROLL, T_ADJUST, T_QUIT, WORDS };
static const char* const words[WORDS] = {"Choose", "No", "Close", "Options", "Scroll", "Change", "Quit"};
inline void hints(uint32_t* px, int h, bool shapes, const Mask* m, const Map& at) {
    int x = (int)roundf(at.x(36)); const int mid = (int)roundf(at.y(664)); auto put = [&](Sign s, Word w) { sign(px, s, x + 9.f, (float)mid); word(px, m[w], x + 23, mid - m[w].h / 2); x += 23 + m[w].w + 18; };
    if (h & H_PICK) put(S_SIDE, T_CHOOSE); if (h & H_CHOOSE) put(shapes ? S_CROSS : S_A, T_CHOOSE); if (h & H_ADJUST) put(S_SIDE, T_ADJUST); if (h & H_NO) put(shapes ? S_CIRCLE : S_B, T_NO); if (h & H_BACK) put(shapes ? S_CIRCLE : S_B, T_CLOSE); if (h & H_OPTIONS) put(shapes ? S_SQUARE : S_X, T_OPTIONS); if (h & H_SCROLL) put(S_STICK, T_SCROLL); if (h & H_QUIT) put(shapes ? S_CIRCLE : S_B, T_QUIT);
}
}
