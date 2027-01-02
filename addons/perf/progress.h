// The line at the top while shaders are made (t_ready.h). Apart, so that test/progress.sh can draw it without a game. At the very edge and no higher than 23 real pixels: on the list of characters and on every page of making one the game's title begins at 26, at every resolution, as the game does not enlarge these pages.
#pragma once
#include <dxgi.h>
#include "addon.h"
#include "count.h"
static float pixel(const AddonCanvas* c) { DXGI_SWAP_CHAIN_DESC d; auto s = (IDXGISwapChain*)c->swapChain; return s && SUCCEEDED(s->GetDesc(&d)) && d.BufferDesc.Height && c->height > 0 ? c->height / d.BufferDesc.Height : 1; } // one pixel of the screen in units of the canvas, which grows with the screen
static void progress(const AddonCanvas* c, long done, long all, long secs) {
    char s[128], a[16], b[16], t[24]; made::about(t, sizeof t, secs); snprintf(s, sizeof s, "Preparing shaders: %s of %s%s%s. You can play meanwhile", made::grouped(a, sizeof a, done), made::grouped(b, sizeof b, all), *t ? ", " : "", t); const float u = pixel(c), w = 560, part = all > 0 ? (w - 24) * done / all : 0;
    c->panel(c, (int)((c->width / u - w) / 2 + .5f) * u, 0, w * u, 23 * u); c->box(c, 0, 0, w * u, 23 * u, 4 * u, 0xb0101318); c->text(c, w / 2 * u, 0, 14 * u, 0xffe6edf7, s, 1);
    c->box(c, 12 * u, 18 * u, (w - 24) * u, 3 * u, u, 0xff2a3340); if (part >= 3) c->box(c, 12 * u, 18 * u, part * u, 3 * u, u, 0xff9fb2cc);
}
