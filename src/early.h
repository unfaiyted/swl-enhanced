// The client before the world. Two things are read or changed here, both only on this computer and in memory; see docs/login.md.
// 1. While its login screens are up the client switches off every added UI module, whatever its criteria says (`if (added && guimode & LAUNCHER) active = false`). That is why SwlPadLogin never came.
//    The one call in that check is led through here, and for a module of ours, and no other, the answer is "no login screen". That check keeps foreign code away from the password field, so with LoginClip=2 it is so answered for SwlPadLogin in login state 6 (character list) only.
//    SwlPadLogon, the same clip on the other screens (see Modules.xml), comes with LoginClip=1 alone. Neither may ever look at a text field.
// 2. Which screen it is: the client's own login state, and whether it was started through Steam, which changes the login screen's buttons.
#pragma once
#include "patch.h"
#include "due.h"
namespace early {
static void (*g_log)(const char*, ...); static bool g_on, g_found, g_tried; static patch::Call g_call; static const unsigned char* g_steam; enum { STATE = 0x24, STATES = 16 };
extern "C" { void* swlpad_guardWas; volatile LONG swlpad_let, swlpad_clip; char** swlpad_session; } static char**& g_session = swlpad_session; // clip: 1 all screens, 2 the character list
// esi: the module, with its name (length 11) at 0x24. The caller only looks at eax and edx.
__attribute__((naked)) static void onGuard() { __asm__(PATCH_IN "cmpl $11,0x34(%esi); jne 1f; cmpl $0x506C7753,0x24(%esi); jne 1f; cmpl $0x6F4C6461,0x28(%esi); jne 1f; movl 0x2C(%esi),%eax; cmpl $0x006E6967,%eax; je 2f; cmpl $0x006E6F67,%eax; jne 1f; cmpl $1,_swlpad_clip; jne 1f; jmp 3f; "
    "2: cmpl $1,_swlpad_clip; je 3f; cmpl $2,_swlpad_clip; jne 1f; movl _swlpad_session,%eax; testl %eax,%eax; jz 1f; movl (%eax),%eax; testl %eax,%eax; jz 1f; cmpl $6,0x24(%eax); jne 1f; 3: lock; incl _swlpad_let; xorl %eax,%eax; xorl %edx,%edx; " PATCH_OUT "ret; 1: " PATCH_OUT "jmp *_swlpad_guardWas"); }
static bool findGuard(HMODULE m) {
    using namespace patch; U8* p = only(m, "80 7E 4D 00 74 12 E8 ?? ?? ?? ?? 83 E0 04 33 D2 0B C2 74 04 32 DB EB 3E 84 DB 74"); U8* f = p ? target(p + 6) : 0;
    if (!f || !same(f, "55 8B EC 83 E4 F8 83 EC 28 A1 ?? ?? ?? ?? 33 C4 89 44 24 24 56 57 6A 00 6A 00 8D 4C 24 18 E8 ?? ?? ?? ?? 6A 07 68")) return false;
    const char* s = *(const char**)(f + 38); if (!inside(s, 8) || memcmp(s, "guimode", 8)) return false; g_call = {p + 6, (void*)onGuard, f}; swlpad_guardWas = f; return true;
}
static bool findState(HMODULE m) { // if (!session) session = new Session; if (session->state == 12) ...
    using namespace patch; U8* p = only(m, "A1 ?? ?? ?? ?? 85 C0 75 24 50 6A 08 68 B0 01 00 00 E8 ?? ?? ?? ?? 83 C4 0C 85 C0 74 09 8B F0 E8 ?? ?? ?? ?? EB 02 33 C0 A3 ?? ?? ?? ?? 8B 40 24 83 F8 0C 75");
    char** s = p ? *(char***)(p + 1) : 0; if (!s || !inside(s) || *(char***)(p + 41) != s) return false; g_session = s; return true;
}
static bool findSteam(HMODULE m) { // mov edi, function; call; push 13; push "IsSteamClient". The function: mov al,[flag]; ret
    using namespace patch; Text t[8]; int n = texts(m, t, 8);
    for (int i = 0; i < n; i++) for (U8 *p = t[i].at, *e = p + t[i].len - 18; p < e && (p = (U8*)memchr(p, 0xBF, e - p)); p++) if (same(p, "BF ?? ?? ?? ?? E8 ?? ?? ?? ?? 6A 0D 68")) {
        const char* s = *(const char**)(p + 13); U8* f = *(U8**)(p + 1); if (!inside(s, 14) || memcmp(s, "IsSteamClient", 14) || !inside(f, 6) || !same(f, "A0 ?? ?? ?? ?? C3")) continue;
        g_steam = *(U8**)(f + 1); if (inside(g_steam, 1)) return true; g_steam = 0; }
    return false;
}
static int state() { // -1: not known. 1 login, 6 character list, 2 to 5 and 7 on the way, 12 in play, which character creation counts as too
    char* s = g_session ? *(char* volatile*)g_session : 0; if (!s || IsBadReadPtr(s + STATE, 4)) return -1; int v = *(volatile int*)(s + STATE); return v >= 0 && v < STATES ? v : -1;
}
static int (*g_files)(char* o, int size); // ahead.h: behind them, and then always three first, how many MB of the missing clothes, weapons and figures are here, of how many, the minutes left and 1, how it goes (ahead::How), and the files here and in all
// How far Perf is with its shaders ("done all seconds"), as it says it in the environment of our own process; empty if nothing is left. Only on the character list, where the clip can wait for it. Digits and spaces only, as it goes into state.xml.
static const char* shaders(DWORD tick) {
    static char b[128]; static DWORD next; if (!due::at(tick, next)) return b; next = tick + 200; DWORD n = state() == 6 ? GetEnvironmentVariableA("SWLPAD_SHADERS", b, 48) : 0; if (n >= 48) n = 0; b[n] = 0; for (char* p = b; *p; p++) if (*p != ' ' && (*p < '0' || *p > '9')) { *b = 0; break; } if (char f[72]; g_files && state() == 6 && g_files(f, sizeof f)) { if (!*b) strcpy(b, "0 0 0"); strcat(b, f); } return b;
}
static bool steam() { return !g_steam || *g_steam; }
static void update(bool front, int clip) { // about once a second. The first time is seconds before the client reads its modules
    swlpad_clip = clip == 1 || clip == 2 ? clip : 0; bool on = front && swlpad_clip; if (front && !g_tried) { g_tried = true; HMODULE m = GetModuleHandleA(0); g_found = findGuard(m); if (!g_found) g_log("login way 1, our own clip: refused, the client's check of added clips is not as expected");
        if (!findState(m)) g_log("login way 2, d-pad to the game's buttons: refused, the client's login state was not found"); else g_log("login way 2, d-pad to the game's buttons: possible%s", findSteam(m) ? "" : ", taking it for the Steam version");
        if (clip == 2 && !g_session) g_log("login way 1, our own clip: refused, only for the character list, and the login state is not known"); }
    if (swlpad_clip == 2 && !g_session) on = false;
    static LONG told; if (LONG n = swlpad_let; n && !told) { told = n; g_log("login way 1, our own clip: the client has asked, and was told to let it in"); }
    if (on == g_on || !g_found) return; if (on) { if (!patch::lead(g_call)) { g_found = false; g_log("login way 1, our own clip: refused, no access to the client's check (%lu)", GetLastError()); return; } } else patch::undo(g_call);
    g_on = on; g_log(on ? swlpad_clip == 2 ? "login way 1, our own clip: ready for the character list, waiting for the client to ask" : "login way 1, our own clip: ready, waiting for the client to ask" : "login way 1, our own clip: switched off");
}
static void start(void (*log)(const char*, ...)) { g_log = log; }
static void stop() { if (g_on) { patch::undo(g_call); g_on = false; } g_session = 0; }
}
