// The frame around what is chosen and our own panel in Funcom's launcher, painted into a copy of its picture (32 bit, premultiplied, first line on top). No Windows calls.
#pragma once
#include "launch.h"
namespace launch {
struct Ink { uint8_t r, g, b; };
inline void dot(uint32_t* px, int x, int y, Ink c, float a) {
    if (x < 0 || y < 0 || x >= W || y >= H || a <= 0) return; if (a > 1) a = 1; uint32_t& p = px[y * W + x]; const float k = 1 - a;
    auto mix = [&](int s, float v) { return (uint32_t)(((p >> s) & 255) * k + v * a + .5f) << s; }; p = mix(24, 255) | mix(16, c.r) | mix(8, c.g) | mix(0, c.b);
}
inline float soft(float d) { return d < -.5f ? 1 : d > .5f ? 0 : .5f - d; }
inline float roundBox(float x, float y, const Box& b, float r) { float qx = fabsf(x - b.cx()) - (b.x1 - b.x0) / 2 + r, qy = fabsf(y - b.cy()) - (b.y1 - b.y0) / 2 + r; float ox = fmaxf(qx, 0), oy = fmaxf(qy, 0); return sqrtf(ox * ox + oy * oy) + fminf(fmaxf(qx, qy), 0) - r; }
// One light line a little outside the button, with a soft dark one on both sides, so that it also shows on the white page of the options. No glow and no colour: the launcher itself lights the button up.
inline void frame(uint32_t* px, const Box& at) {
    Box b = {at.x0 - 3.5f, at.y0 - 3.5f, at.x1 + 3.5f, at.y1 + 3.5f}; for (int y = (int)b.y0 - 4; y <= (int)b.y1 + 4; y++) for (int x = (int)b.x0 - 4; x <= (int)b.x1 + 4; x++) { float d = fabsf(roundBox(x + .5f, y + .5f, b, 5));
        dot(px, x, y, {20, 20, 20}, .5f * soft(d - 1.6f)); dot(px, x, y, {240, 240, 240}, soft(d - .6f)); }
}
enum Sign { S_CROSS, S_CIRCLE, S_SQUARE, S_STICK, S_SIDE, S_A, S_B, S_X };
inline float seg(float x, float y, float ax, float ay, float bx, float by) { float ux = bx - ax, uy = by - ay, t = ((x - ax) * ux + (y - ay) * uy) / (ux * ux + uy * uy); t = t < 0 ? 0 : t > 1 ? 1 : t; return hypotf(x - ax - ux * t, y - ay - uy * t); }
inline void sign(uint32_t* px, Sign s, float cx, float cy) { // a grey disc of 18 with the sign in white
    for (int y = (int)cy - 11; y <= (int)cy + 11; y++) for (int x = (int)cx - 11; x <= (int)cx + 11; x++) { float u = x + .5f - cx, v = y + .5f - cy, d = 99; dot(px, x, y, {82, 82, 82}, soft(hypotf(u, v) - 9));
        switch (s) {
        case S_CROSS: d = fminf(seg(u, v, -3.4f, -3.4f, 3.4f, 3.4f), seg(u, v, -3.4f, 3.4f, 3.4f, -3.4f)); break;
        case S_CIRCLE: d = fabsf(hypotf(u, v) - 4.4f); break;
        case S_SQUARE: d = fabsf(roundBox(u, v, {-3.8f, -3.8f, 3.8f, 3.8f}, .5f)); break;
        case S_STICK: d = fminf(fminf(seg(u, v, 0, -6, -2.6f, -3.6f), seg(u, v, 0, -6, 2.6f, -3.6f)), fminf(seg(u, v, 0, 6, -2.6f, 3.6f), seg(u, v, 0, 6, 2.6f, 3.6f))); d = fminf(d, fmaxf(hypotf(u, v) - 1.2f, 0)); break;
        case S_SIDE: d = fminf(fminf(seg(u, v, -6, 0, -3.6f, -2.6f), seg(u, v, -6, 0, -3.6f, 2.6f)), fminf(seg(u, v, 6, 0, 3.6f, -2.6f), seg(u, v, 6, 0, 3.6f, 2.6f))); d = fminf(d, fmaxf(hypotf(u, v) - 1.2f, 0)); break;
        case S_A: d = fminf(fminf(seg(u, v, -3.4f, 4.2f, 0, -4.4f), seg(u, v, 3.4f, 4.2f, 0, -4.4f)), seg(u, v, -2.2f, 1.6f, 2.2f, 1.6f)); break;
        case S_X: d = fminf(seg(u, v, -3.1f, -4.2f, 3.1f, 4.2f), seg(u, v, -3.1f, 4.2f, 3.1f, -4.2f)); break;
        case S_B: { float up = fabsf(roundBox(u, v, {-2.8f, -4.2f, 2.4f, 0, }, 1.8f)), low = fabsf(roundBox(u, v, {-2.8f, 0, 3, 4.2f}, 1.8f)); d = fminf(fminf(up, low), seg(u, v, -2.8f, -4.2f, -2.8f, 4.2f)); break; } }
        dot(px, x, y, {245, 245, 245}, soft(d - .8f)); }
}
struct Mask { const uint8_t* a; int w, h; }; // a word, painted elsewhere: how much of each point is ink
inline void word(uint32_t* px, const Mask& m, int x0, int y0, Ink c) { for (int y = 0; y < m.h; y++) for (int x = 0; x < m.w; x++) dot(px, x0 + x, y0 + y, c, m.a[y * m.w + x] / 255.f); }
enum Word { T_CHOOSE, T_NO, T_CLOSE, T_OPTIONS, T_SCROLL, T_ADJUST, T_QUIT, T_NAME, T_BUILT, T_DUALSENSE, T_XINPUT, T_NOPAD, T_NATIVE, T_DX9, T_NOFILE, T_ASLEEP, T_PAD, T_GAME, T_NEWS, T_SHOW, T_OPENED, T_NOWEB, T_UPDATE, T_BUSY, T_AUTO, T_PAGE, T_START, T_WAITS, T_IN3, T_IN2, T_IN1, T_IN0, T_KEEP, T_STAYS, T_BRIEF, T_NEXT, T_NOTNEXT, T_HOLD, T_ORSHIFT, T_SHIFT, T_L1, T_LB, T_REPORT, T_ASKS, T_YES, T_NOTNOW, T_NEVER, T_NOREPORT, T_HOLDING, T_PAUSE, T_PLAY, T_WITHOUT, T_EXTRAS, T_FETCH, T_DONT, WORDS };
#ifndef SWLPAD_VERSION
#define SWLPAD_VERSION "built " __DATE__
#endif
static const char* const words[WORDS] = {"Choose", "No", "Close", "Options", "Scroll", "Change", "Quit", "SWL Enhanced", SWLPAD_VERSION, "DualSense connected", "Controller connected", "No controller found, connect one at any time",
    "In the game, the controls of this mod are off", "DirectX 9 is chosen in the options, this mod needs 11", "Not saved: swlpad.ini could not be changed", "Press a button on the controller to use it here", "Play with: controller", "Play with: the game's own controls", "" /* Update to 1.2.3 is there: written when it is known */, "What is new", "It is on the page in your browser", "No browser opened: github.com/unfaiyted/swl-enhanced", "Update now", "Updating, see the other window", "Update automatically", "Show news", "Start by itself",
    "Starts by itself when ready", "The game starts in 3", "The game starts in 2", "The game starts in 1", "The game starts now", "Keep holding to stay here", "This time it does not start by itself", "The last game ended at once, so press Start yourself", "On: the next time the launcher opens, the game starts", "Off: the game starts when you press Start", "Hold", "or Shift to stay here", "Hold Shift to stay here", "L1", "LB", "Report a problem", "The game did not close properly. Make a report?", "Yes", "Not now", "Never ask", "swlpad_update.exe did not start, so no report was made",
    "" /* Downloading clothes, weapons and figures: 410 of 910 MB */, "Pause", "Play now anyway", "The picture can stop for a moment in the game until all is there", "" /* both sizes, or why it stopped */, "Fetch now", "Do not fetch"};
inline int widest(int w, bool alone = false /* no "Fetch now" beside it */) { return w == T_EXTRAS && alone ? 560 : w == T_HOLDING ? 660 : w == T_WITHOUT ? 450 : 430; } // in points; what is wider is left out, so nothing ever lies over something else
inline int sizeOf(int w) { return w == T_NAME ? 18 : w == T_L1 || w == T_LB ? 12 : 14; }
// What the panel says. The same again means the same picture, so it is only painted when something in here changes.
struct Panel { Map map; int state = T_NOPAD, button = T_PAD, hints = 0; bool shapes = false, able = false, over = false, asleep = false, slim = false; int news = 0; unsigned newsId = 0; int overNews = 0, update = T_UPDATE; bool tick = false, overAuto = false, only = false, page = false, overPage = false, start = false, overStart = false, overReport = false; int asks = 0, overAsk = 0; /* asks: the question about the last game stands in the place of the newer version, 2: what came of it; overAsk: 1 to 3 */ int hold = 0, extras = 0 /* clothes, weapons and figures: M_FETCH and M_DONT for the buttons, 8 for the words */, overExtras = 0 /* 1 the first, 2 the second */; unsigned extrasId = 0; /* start: "Start by itself" is on; hold: how to stop that stands behind the state, 1 with Shift, 2 with the controller as well; tick: "Update automatically" is on, page: "Show news" is; only: without the button to update; news: 0 none, else the word about a newer version; overNews: 1 the button to update, 2 the other; update: what the first says; slim: an advertisement is there after all, only the line with the hints */
    bool operator==(const Panel& b) const { return map.sx == b.map.sx && map.tx == b.map.tx && map.sy == b.map.sy && map.ty == b.map.ty && state == b.state && button == b.button && hints == b.hints && shapes == b.shapes && able == b.able && over == b.over && asleep == b.asleep && slim == b.slim && news == b.news && newsId == b.newsId && overNews == b.overNews && update == b.update && tick == b.tick && overAuto == b.overAuto && only == b.only && page == b.page && overPage == b.overPage && start == b.start && overStart == b.overStart && overReport == b.overReport && asks == b.asks && overAsk == b.overAsk && hold == b.hold && extras == b.extras && overExtras == b.overExtras && extrasId == b.extrasId; } };
static const Ink WHITE = {255, 255, 255}, SOFT = {229, 229, 229}, FAINT = {170, 170, 170}, WARN = {255, 158, 140}, NEW = {255, 214, 120};
inline Box groundOf(const Panel& p) { Box b = ourPanel; if (p.slim) b.y0 = adField.y1; return p.map.box(b); }
inline void hints(uint32_t* px, const Panel& p, const Mask* m) {
    int x = (int)roundf(p.map.x(34)); const int mid = (int)roundf(p.map.y(655)), h = p.hints; const bool shapes = p.shapes; auto put = [&](Sign s, Word w) { sign(px, s, x + 9.f, (float)mid); word(px, m[w], x + 23, mid - m[w].h / 2, SOFT); x += 23 + m[w].w + 18; };
    if (h & H_PICK) put(S_SIDE, T_CHOOSE);
    if (h & H_CHOOSE) put(shapes ? S_CROSS : S_A, T_CHOOSE);
    if (h & H_ADJUST) put(S_SIDE, T_ADJUST);
    if (h & H_NO) put(shapes ? S_CIRCLE : S_B, T_NO);
    if (h & H_BACK) put(shapes ? S_CIRCLE : S_B, T_CLOSE);
    if (h & H_OPTIONS) put(shapes ? S_SQUARE : S_X, T_OPTIONS);
    if (h & H_SCROLL) put(S_STICK, T_SCROLL);
    if (h & H_QUIT) put(shapes ? S_CIRCLE : S_B, T_QUIT);
    if (!h && p.asleep) word(px, m[T_ASLEEP], x, mid - m[T_ASLEEP].h / 2, FAINT);
}
// The panel by itself, on nothing. Its ground is nearly solid: behind the launcher's window is the desktop, bright or dark.
inline void paint(uint32_t* px, const Panel& p, const Mask* m) {
    memset(px, 0, W * H * 4); const Box g = groundOf(p); for (int y = (int)g.y0; y < (int)g.y1; y++) { const float t = (y - g.y0) / (g.y1 - g.y0); const uint8_t c = (uint8_t)(38 - 14 * t); for (int x = (int)g.x0; x < (int)g.x1; x++) { Box b = g; if (!p.slim) b.y0 -= 20; dot(px, x, y, {c, c, c}, .95f * soft(roundBox(x + .5f, y + .5f, b, 9))); } } // square at the top, where it goes under the launcher's box
    if (!p.slim) {
        const int x = (int)roundf(p.map.x(34)), name = (int)roundf(p.map.y(576)), line = (int)roundf(p.map.y(600)); word(px, m[T_NAME], x, name - m[T_NAME].h / 2, WHITE); word(px, m[T_BUILT], x + m[T_NAME].w + 10, name + m[T_NAME].h / 2 - m[T_BUILT].h - 1, FAINT);
        word(px, m[p.state], x, line - m[p.state].h / 2, p.state == T_DX9 || p.state == T_NOFILE ? WARN : (p.state >= T_IN3 && p.state <= T_KEEP) || p.state == T_NEXT ? NEW : SOFT);
        if (p.hold) { int at = x + m[p.state].w + 16; auto put = [&](Word w) { word(px, m[w], at, line - m[w].h / 2, SOFT); at += m[w].w; }; if (p.hold == 1) put(T_SHIFT); else { put(T_HOLD); at += 6; const Mask& k = m[p.shapes ? T_L1 : T_LB]; const Box b = {(float)at, line - 8.f, (float)at + k.w + 12, line + 8.f}; for (int y = line - 9; y <= line + 9; y++) for (int i = at - 1; i <= (int)b.x1 + 1; i++) dot(px, i, y, {82, 82, 82}, soft(roundBox(i + .5f, y + .5f, b, 4))); word(px, k, at + 6, line - k.h / 2, WHITE); at = (int)b.x1 + 6; put(T_ORSHIFT); } }
        if (p.hints || p.asleep) for (int i = (int)roundf(p.map.x(34)), e = (int)roundf(p.map.x(757)), y = (int)roundf(p.map.y(638)); i < e; i++) dot(px, i, y, WHITE, .22f);
        auto button = [&](const Box& at, int w, bool over) { const Box b = p.map.box(at); const float mid = b.cy(); for (int y = (int)b.y0; y < (int)b.y1; y++) for (int i = (int)b.x0; i < (int)b.x1; i++) { int c = (y < mid ? 0x5C : 0x47) + (over && p.able ? 20 : 0); if (!p.able) c = 0x34; dot(px, i, y, {(uint8_t)c, (uint8_t)c, (uint8_t)c}, soft(roundBox(i + .5f, y + .5f, b, 3))); }
            word(px, m[w], (int)(b.cx() - m[w].w / 2.f), (int)roundf(mid) - m[w].h / 2, p.able ? WHITE : FAINT); };
        button(ourButton, p.button, p.over); button(reportButton, T_REPORT, p.overReport);
        if (p.asks) { const Word w = p.asks == 1 ? T_ASKS : T_NOREPORT; word(px, m[w], x, (int)roundf(p.map.y(624.5f)) - m[w].h / 2, w == T_ASKS ? NEW : WARN); if (p.asks == 1) for (int k = 0; k < 3; k++) button(askButtons[k], T_YES + k, p.overAsk == k + 1); }
        else if (p.news) { word(px, m[p.news], x, (int)roundf(p.map.y(624.5f)) - m[p.news].h / 2, p.news == T_NEWS ? NEW : SOFT); if (!p.only) button(newsButton, p.update, p.overNews == 1); button(whatsButton, T_SHOW, p.overNews == 2); }
        else if (p.extras) { word(px, m[T_EXTRAS], x, (int)roundf(p.map.y(624.5f)) - m[T_EXTRAS].h / 2, SOFT); if (p.extras & M_FETCH) button(newsButton, T_FETCH, p.overExtras == 1); if (p.extras & M_DONT) button(whatsButton, T_DONT, p.overExtras == 2); }
        for (int k = 0; k < 3; k++) { const bool tick = k == 2 ? p.start : k ? p.page : p.tick, over = k == 2 ? p.overStart : k ? p.overPage : p.overAuto; const Word text = k == 2 ? T_START : k ? T_PAGE : T_AUTO; const Box b = p.map.box(k == 2 ? startButton : k ? pageButton : autoButton); const float cy = b.cy(), l = b.x0 + 6; const Box q = {l, cy - 6.5f, l + 13, cy + 6.5f}; const Ink c = p.able && over ? WHITE : p.able ? SOFT : FAINT; // a box with a tick, as the launcher's own options have them
            for (int y = (int)q.y0 - 1; y <= (int)q.y1 + 1; y++) for (int i = (int)q.x0 - 1; i <= (int)q.x1 + 1; i++) { const float u = i + .5f, v = y + .5f, d = roundBox(u, v, q, 2); dot(px, i, y, c, soft(fabsf(d + .7f) - .7f)); if (tick) dot(px, i, y, WHITE, soft(fminf(seg(u, v, l + 3, cy, l + 5.7f, cy + 3), seg(u, v, l + 5.7f, cy + 3, l + 10.2f, cy - 3.2f)) - 1)); }
            word(px, m[text], (int)l + 19, (int)roundf(cy) - m[text].h / 2, c); }
    }
    hints(px, p, m);
}
// What lies over Start while it is held back. Painted only when something in it changes, and as solid as it can be: what is under it must not look as if it could be pressed
struct Cover { Map map; unsigned id = 0; int percent = 0, over = 0 /* 1 pause, 2 play now */; bool operator==(const Cover& b) const { return map.sx == b.map.sx && map.tx == b.map.tx && map.sy == b.map.sy && map.ty == b.map.ty && id == b.id && percent == b.percent && over == b.over; } };
inline void paintCover(uint32_t* px, const Cover& c, const Mask* m) {
    memset(px, 0, W * H * 4); const Box g = c.map.box(cover); auto fill = [&](const Box& b, float r, Ink top, Ink low) { for (int y = (int)b.y0; y < (int)b.y1; y++) for (int x = (int)b.x0; x < (int)b.x1; x++) dot(px, x, y, y < b.cy() ? top : low, soft(roundBox(x + .5f, y + .5f, b, r))); };
    fill(g, 6, {34, 34, 34}, {30, 30, 30}); const int x = (int)roundf(c.map.x(57)); word(px, m[T_HOLDING], x, (int)roundf(c.map.y(457)) - m[T_HOLDING].h / 2, WHITE);
    Box bar = c.map.box({57, 467, 733, 470}); fill(bar, 1.5f, {82, 82, 82}, {82, 82, 82}); if (c.percent > 0) { bar.x1 = roundf(bar.x0 + (bar.x1 - bar.x0) * (c.percent > 100 ? 100 : c.percent) / 100); if (bar.x1 - bar.x0 >= 3) fill(bar, 1.5f, NEW, NEW); }
    for (int k = 0; k < 2; k++) { const Box b = c.map.box(k ? playButton : pauseButton); const uint8_t up = c.over == k + 1 ? 20 : 0; const Mask& w = m[k ? T_PLAY : T_PAUSE]; fill(b, 3, {(uint8_t)(0x5C + up), (uint8_t)(0x5C + up), (uint8_t)(0x5C + up)}, {(uint8_t)(0x47 + up), (uint8_t)(0x47 + up), (uint8_t)(0x47 + up)}); word(px, w, (int)(b.cx() - w.w / 2.f), (int)roundf(b.cy()) - w.h / 2, WHITE); }
    word(px, m[T_WITHOUT], (int)roundf(c.map.x(279)), (int)roundf(c.map.y(486)) - m[T_WITHOUT].h / 2, FAINT);
}
inline void layCover(uint32_t* px, const uint32_t* from, const Map& map) { const Box g = map.box(cover); for (int y = (int)fmaxf(g.y0, 0); y < (int)g.y1 && y < H; y++) for (int x = (int)fmaxf(g.x0, 0); x < (int)g.x1 && x < W; x++) { const uint32_t f = from[y * W + x], k = 255 - (f >> 24); uint32_t& to = px[y * W + x]; if (!k) { to = f; continue; } uint32_t o = 0; for (int s = 0; s < 32; s += 8) o |= (((to >> s & 255) * k + 127) / 255 + (f >> s & 255)) << s; to = o; } }
// The panel into the launcher's picture. The dead field there is a black veil, 20 % (51) at its edge: that goes, only the shadow and the edge of the launcher's box lie over the panel.
inline void lay(uint32_t* px, const uint32_t* panel, const Panel& p) {
    const Box g = groundOf(p); const int under = p.slim ? 0 : (int)roundf(p.map.y(adField.y0 - 1)); for (int y = (int)g.y0; y < (int)g.y1; y++) for (int x = (int)g.x0; x < (int)g.x1; x++) { if (x < 0 || y < 0 || x >= W || y >= H) continue; uint32_t& to = px[y * W + x]; const uint32_t from = panel[y * W + x]; if (y >= under) { to = from; continue; }
        float a = ((to >> 24) - 51.f) / 204; if (a < 0) a = 0; auto mix = [&](int s) { uint32_t c = (uint32_t)((s == 24 ? a * 255 : ((to >> s) & 255) * (a > 0 ? 1.f : 0.f)) + ((from >> s) & 255) * (1 - a) + .5f); return (c > 255 ? 255 : c) << s; }; to = mix(24) | mix(16) | mix(8) | mix(0); }
}
// Is there an advertisement after all? Then the field is solid in most places, and not only a veil (91 of 255).
inline bool advert(const uint32_t* px, const Map& map) { int solid = 0, all = 0; const Box b = map.box(adField); for (int j = 1; j < 6; j++) for (int i = 1; i < 24; i++) { int x = (int)(b.x0 + (b.x1 - b.x0) * i / 24), y = (int)(b.y0 + (b.y1 - b.y0) * j / 6); if (x < 0 || y < 0 || x >= W || y >= H) continue; all++; solid += (px[y * W + x] >> 24) > 180; } return all && solid * 2 > all; }
}
