// "Your graphics driver is outdated": the client asks that before its window is there, and under Wine the answer means nothing. It asks NVIDIA's or AMD's own library for the number of the driver. AMD's has none there, so the number is 0, and the question comes at every start until somebody ticks it away, which on a Steam Deck in gaming mode needs a mouse.
// The client, as read (docs/client/drivers.md): for each start it makes two flags anew from the card and the driver (0xC72710), "outdated" and, with NVIDIA, "very outdated"; then, once its window has its graphics: if (outdated && the value DriverUpdate_VersionToNotShowAgain is not this one) ask; if (not "yes" && very outdated) ask again. One jump past the first "if" leaves out both, which is the client's own way with a new driver. Nothing of its files or of the player's preferences is touched. What it says about a missing or unfit card is elsewhere and stays.
// The loader does it when the client makes its DXGI factory: after Steam's wrapper has started the program, and before the flags are looked at. Test: test/driverask.sh, and test/findchat.cpp with the installed client.
#pragma once
#include "patch.h"
namespace driverask {
enum { PLACE = 0x17F8D /* in the client we know, looked at first */, JUMP = 7, NAME = 10 }; enum Did { NONE /* not found, or not as expected */, FOUND /* and left alone */, SKIPPED };
static const char SIG[] = "80 3D ?? ?? ?? ?? 00 74 36 B8 ?? ?? ?? ?? 8D 75 DC E8 ?? ?? ?? ?? 8B D6 52 C7 45 B8 03 00 00 00 E8 ?? ?? ?? ?? 83 C4 04 8D 7D C0 E8 ?? ?? ?? ?? 8B C8 E8 ?? ?? ?? ?? C6 45 BF 01 84 C0 75 04 C6 45 BF 00 F6 45 B8 02 74 0C 83 65 B8 FD 8D 4D C0 E8 ?? ?? ?? ?? F6 45 B8 01 74 08 8D 4D DC E8 ?? ?? ?? ?? 80 7D BF 00 0F 84";
static const volatile unsigned char* g_old; // the client's flag "outdated"
static patch::U8* find(HMODULE m) {
    using namespace patch; Text t[1]; if (!texts(m, t, 1)) return 0; U8* p = (U8*)m + PLACE; if (!inside(p, sizeof SIG / 3) || !code(p, sizeof SIG / 3) || !same(p, SIG)) p = only(m, SIG); // the search reads 20 MB once: only with a client we do not know
    static const char name[] = "DriverUpdate_VersionToNotShowAgain"; const char* s = p ? *(const char**)(p + NAME) : 0; const U8* f = p ? *(U8**)(p + 2) : 0; return s && inside(s, sizeof name) && !memcmp(s, name, sizeof name) && inside(f, 1) ? p : 0;
}
static Did skip(HMODULE m, bool yes) {
    patch::U8* p = find(m); if (!p) return NONE; g_old = *(patch::U8**)(p + 2); if (!yes) return FOUND; DWORD o; if (!VirtualProtect(p + JUMP, 1, PAGE_EXECUTE_READWRITE, &o)) return FOUND;
    *(volatile patch::U8*)(p + JUMP) = 0xEB; VirtualProtect(p + JUMP, 1, o, &o); FlushInstructionCache(GetCurrentProcess(), p + JUMP, 1); return SKIPPED; // je -> jmp
}
static void start(const char* dir, void (*log)(const char*, ...)) { // once, as the game starts
    static bool done; if (done) return; done = true; if (!GetProcAddress(GetModuleHandleA("ntdll.dll"), "wine_get_version") || GetEnvironmentVariableA("SWLPAD_LIKE_WINDOWS", 0, 0)) return; // on Windows the advice can be right. The variable is for tests
    char i[MAX_PATH + 16]; snprintf(i, sizeof i, "%sswlpad.ini", dir); const bool yes = GetPrivateProfileIntA("Settings", "SkipDriverQuestion", 1, i) != 0; const Did d = skip(GetModuleHandleA(0), yes);
    log(d == SKIPPED ? "the game's question about old graphics drivers: left out, as it means nothing under Wine" : d == FOUND ? yes ? "the game's question about old graphics drivers: could not be left out" : "the game's question about old graphics drivers: left as it is, as SkipDriverQuestion=0 says" : "the game's question about old graphics drivers: not found in this client, left as it is");
}
static void tell(void (*log)(const char*, ...)) { static bool done; if (done || !g_old) return; done = true; log("the game takes the graphics driver for %s", *g_old ? "outdated" : "new enough"); } // once the client has looked
}
