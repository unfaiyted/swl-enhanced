// margin: the client works out in every frame how much detail a fixed thing needs at its distance, and never asks what it has now. So a thing near such a border may change with a few steps to and fro, and each time its meshes are exchanged, and perhaps read anew.
// With this a thing keeps its detail until it is some percent farther away than where the client would take it. More detail comes exactly where it does without us. What it costs: a little more is drawn and held in memory at the far side of each border.
//  - Only from one step of detail to another. A thing that comes, or goes altogether, does so in the same frame as in the client alone: treasures and other things to click on come this way too, and no switch may change when something counts as seen (docs/performance.md).
//  - The client is asked once more, for the same thing a little nearer (lumped::onOne). If it would still have at least what it has now there, it stays as it is; if not, the client's first answer counts. So the client's own borders and settings hold, whatever they are.
//  - Only what is in the picture already is held. While a thing is still being read for the first time a change asked for later than the client does could make it appear later.
//  - Characters do not come this way (t_lumps.h), nor does what the game itself removes.
//  - When addresses run short (g_short, the same sign as for store and texkeep) the margin is gone at the next look, until there is room again.
// Worth it only if lumps has shown that many things do go to and fro: more than a fifth of all changes "back within 10 s to the step before" (docs/client/models.md, 4).
#pragma once
namespace tweak { namespace margin {
static int g_percent = 5; static bool g_on; static unsigned g_shorts; // from the settings; how often there was no room for it
static void look() { float f = !g_on || g_short ? 1.f : 1 + g_percent / 100.f; if (g_on && f == 1 && lumped::g_margin > 1) g_shorts++; lumped::g_margin = f; }
static bool can(char* why, int size) { bool ok = lumped::can(why, size); if (ok) snprintf(why, size, "the look at all things was found, %d percent", g_percent); return ok; }
static bool set(bool on) {
    if (on) { lumped::g_kept = lumped::g_spared = lumped::g_let = g_shorts = 0; g_on = true; look(); if (lumped::hold()) return true; g_on = false; look(); return false; }
    g_on = false; look(); return lumped::drop();
}
static void tick() { look(); }
static int tell(char* o, int size) { // since the last time
    using namespace lumped; int n = snprintf(o, size, "%d percent%s: at most %u things held beyond their border at once; %u came back into it and were spared changing twice, %u changed or went after all", g_percent, g_margin > 1 ? "" : ", but addresses are short, so none now", g_kept, g_spared, g_let);
    if (g_shorts && n < size) n += snprintf(o + n, size - n, "; given up %u times as addresses were short", g_shorts); g_kept = g_spared = g_let = 0; g_shorts = 0; return n;
}
} }
