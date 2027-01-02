// The line at the top while shaders are made (t_ready.h). Apart, so that test/progress.sh can draw it without a game. At the very edge and no higher than 23: on the list of characters and on every page of making one the game's title begins at 26.
#pragma once
#include "addon.h"
#include "count.h"
static void progress(const AddonCanvas* c, long done, long all, long secs) {
    char s[128], a[16], b[16], t[24]; made::about(t, sizeof t, secs); snprintf(s, sizeof s, "Preparing shaders: %s of %s%s%s. You can play meanwhile", made::grouped(a, sizeof a, done), made::grouped(b, sizeof b, all), *t ? ", " : "", t); float w = 560, x = (c->width - w) / 2, part = all > 0 ? (w - 24) * done / all : 0; c->panel(c, x, 0, w, 23); c->box(c, 0, 0, w, 23, 4, 0xb0101318); c->text(c, w / 2, 0, 14, 0xffe6edf7, s, 1);
    c->box(c, 12, 18, w - 24, 3, 1, 0xff2a3340); if (part >= 3) c->box(c, 12, 18, part, 3, 1, 0xff9fb2cc);
}
