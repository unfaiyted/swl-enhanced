// latent: what a wall hides is asked in one frame and answered in the next, so the drawing thread does not stand and wait for the graphics card.
// The client has this mode itself and switches it on when it finds more than one graphics card. It is one bit of a word it reads anew for every frame; nothing of its code changes and no other thread is involved.
// Questions still open at the end of a pass are carried into the next one, and the client works off that same list in either mode, so the bit may change between any two frames.
// Something that has just come into view is drawn once its answer is there: a frame late in a fast turn, and after a cut of the camera things may be missing for a frame.
// It breaks the rule about who is seen (docs/performance.md, test/findseen.h): the game's crosshair asks what this search found. One frame late into view, and longer seen behind a wall than in the client alone.
#pragma once
namespace tweak { namespace latent {
enum { BIT = 0x400 }; static volatile LONG* g_word; static bool g_was;
static bool can(char* why, int size) {
    using namespace patch; static bool looked; if (!looked) { looked = true; HMODULE m = client();
        U8 *set = only(m, "84 C0 74 0C 81 0D ?? ?? ?? ?? 00 04 00 00 EB 0A 81 25 ?? ?? ?? ?? FF FB FF FF F3 0F 10 05"), *use = only(m, "F3 0F 10 05 ?? ?? ?? ?? A1 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 8B 15 ?? ?? ?? ?? 83 EC 08 F3 0F 11 44 24 04 F3 0F 11 04 24 50 51 8B 0D"); // the client's own switch, and where each frame reads it
        if (set && use) { U8* w = *(U8**)(set + 6); if (w == *(U8**)(set + 18) && w == *(U8**)(use + 9) && inside(w) && !((size_t)w & 3) && (*(DWORD*)w & ~0x682u) == 1) g_word = (volatile LONG*)w; } } // only bits we know, and the one that is always there
    if (g_word && !g_was && *g_word & BIT) { snprintf(why, size, "the client does this already"); return false; }
    snprintf(why, size, g_word ? "the client's own switch was found" : "this client is not as expected"); return g_word != 0;
}
static bool set(bool on) { if (on) InterlockedOr(g_word, BIT); else InterlockedAnd(g_word, ~BIT); g_was = on; return true; }
} }
