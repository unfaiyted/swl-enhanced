// For test/addons.sh: draws known shapes and reports what it is told.
#include <windows.h>
#include <string.h>
#include "addon.h"
static const AddonHost* H; static char was[64];
static void frame(const AddonCanvas* c) {
    char b[64]; if (H->data(H, "zone", b, sizeof b) >= 0 && strcmp(b, was)) { strcpy(was, b); H->log(H, "zone is %s", b); }
    c->panel(c, 100, 50, 80, 60); c->box(c, 0, 0, 80, 60, 0, 0xff00ff00); c->box(c, 20, 20, 40, 20, 0, 0x80ff0000);
    c->panel(c, 300, 50, 120, 30); c->text(c, 0, 0, 24, 0xffffffff, "Hallo \xc3\xa9", 0);
}
static bool stop() { H->log(H, "goodbye"); return true; }
static const Addon A = {ADDON_ABI, "Test", frame, stop};
SWLPAD_ADDON { H = host; char b[16]; H->setting(H, "Word", "none", b, sizeof b); H->log(H, "hello %s", b); H->save(H, "Runs", "yes"); return &A; }
