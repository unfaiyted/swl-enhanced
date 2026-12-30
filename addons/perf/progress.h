// The line at the top while shaders are made (t_ready.h). Apart, so that test/progress.sh can draw it without a game.
#pragma once
#include <stdio.h>
#include "addon.h"
static void progress(const AddonCanvas* c, long done, long all) {
    char s[96]; snprintf(s, sizeof s, "Preparing shaders: %ld of %ld. You can play meanwhile", done, all); float w = 400, x = (c->width - w) / 2, part = (w - 24) * done / all; c->panel(c, x, 24, w, 44); c->box(c, 0, 0, w, 44, 8, 0x90101318); c->text(c, w / 2, 7, 14, 0xffe6edf7, s, 1);
    c->box(c, 12, 32, w - 24, 4, 2, 0xff2a3340); if (part >= 4) c->box(c, 12, 32, part, 4, 2, 0xff9fb2cc);
}
