// twice: before the picture itself, the client draws the depth and the slopes of everything solid in two goes: one with a list of its own that is mostly empty, and one with figures and other moving things. Each go begins with the same list of large fixed models, so all of these are drawn twice, one right after the other, from the same place.
// The second time changes nothing: every model hides what is behind it and lets through what is just as near, so where a fixed model is the nearest thing it has written the same already, and where something is nearer it fails. We leave out the second. Not the first: a figure behind a wall would be drawn before the wall, and its mark in the stencil would shine through.
// Only if the first go had nothing but these models. Else one of its own at exactly the same depth would lie on top, which until now the second time put right.
#pragma once
namespace tweak { namespace twice {
extern "C" { __attribute__((used)) void* swlpad_twiceWas; __attribute__((used)) volatile unsigned* swlpad_twiceOwn; __attribute__((used)) volatile unsigned swlpad_twiceN[2]; } // how many things the first go had of its own; left out, and drawn as always
__attribute__((naked)) static void on() { __asm__(PATCH_IN "pushl %eax; movl _swlpad_twiceOwn,%eax; cmpl $0,(%eax); popl %eax; jne 1f; incl _swlpad_twiceN; " PATCH_OUT "ret; 1: incl _swlpad_twiceN+4; " PATCH_OUT "jmp *_swlpad_twiceWas"); } // the caller takes its three values off the stack itself and keeps nothing in eax, ecx and edx
static patch::Call g_call; static char *volatile *g_first, *volatile *g_end; static unsigned g_then[2];
static bool can(char* why, int size) {
    using namespace patch; static bool looked, found; if (!looked) { looked = true; HMODULE m = client(); // the two goes, one after the other with nothing between them
        static const char* const go = "C7 44 24 28 ?? ?? ?? ?? 8B 51 04 50 68 ?? ?? ?? ?? 89 15 ?? ?? ?? ?? 89 1D ?? ?? ?? ?? E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? 83 C4 0C 33 FF 89 44 24 3C 3B C3 76 5E 8B FF 8B 0D ?? ?? ?? ?? 8D 34 B9";
        if (U8* p = only(m, "E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? E8 ?? ?? ?? ?? A1 ?? ?? ?? ?? 85 C0 74 09 6A FF 50 FF 15 ?? ?? ?? ?? B9 ?? ?? ?? ?? B8 ?? ?? ?? ?? E8")) { U8 *a = target(p + 5), *b = target(p + 10); enum { LEN = 0x13B, BODY = 0x8A, CALL = BODY + 29 };
            auto word = [](U8* f, int at) { return *(DWORD*)(f + at); }; bool ok = a && b && a != b && inside(a, LEN) && inside(b, LEN) && same(a + BODY, go) && same(b + BODY, go); if (ok) for (int i = 0; i < LEN; i++) { // the same code but for the list they go through, and calls, which count from where they are
                if (i == CALL + 6 || i == BODY + 56) { ok &= word(a, i) != word(b, i); i += 3; } else if (a[i] == 0xE8 && b[i] == 0xE8 && target(a + i) && target(a + i) == target(b + i)) i += 4; else ok &= a[i] == b[i]; }
            U8* f = ok ? target(b + CALL) : 0; if (f && same(f, "55 8B EC 83 E4 F0 81 EC 84 01 00 00 53 8B 5D 0C 56 57 68 ?? ?? ?? ?? B9 ?? ?? ?? ?? 8D B4 24 94 00 00 00 E8 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? A1 ?? ?? ?? ?? 2B C8 C1 F9 02")) {
                swlpad_twiceOwn = (unsigned*)word(a, CALL + 6); g_end = *(char* volatile**)(f + 42); g_first = *(char* volatile**)(f + 47); if (inside((void*)swlpad_twiceOwn) && inside((void*)g_end) && inside((void*)g_first)) { swlpad_twiceWas = f; g_call = {b + CALL, (void*)on, f}; found = true; } } } }
    snprintf(why, size, found ? "both goes were found" : NOT_FOUND); return found;
}
static bool set(bool on) { if (on) { for (int i = 0; i < 2; i++) g_then[i] = swlpad_twiceN[i]; if (patch::lead(g_call)) return true; } bool ok = patch::undo(g_call); return patch::quiet() && ok && !on; }
static int tell(char* o, int size) { // since the last time
    unsigned d[2]; for (int i = 0; i < 2; i++) { unsigned v = swlpad_twiceN[i]; d[i] = v - g_then[i]; g_then[i] = v; } long n = (long)(*g_end - *g_first) / 4; return snprintf(o, size, "left out %u of %u times, %ld large models there now", d[0], d[0] + d[1], n < 0 || n > 1000000 ? 0 : n);
}
} }
