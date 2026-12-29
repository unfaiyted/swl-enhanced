// checks: the client no longer asks before nearly every step of drawing whether it is on the right thread.
// It does so in some 800 places, always in the same way: there is a guard, it is set to look, this is the thread's number, it is the guard's; if not, it writes a complaint into its log and goes on all the same. The answer has no other effect.
// The first jump of each ("there is no guard") becomes one that is always taken. That is one byte, 74 to EB, so a thread reads either the old or the new; no code of ours runs, and nothing needs to be waited for.
#pragma once
namespace tweak { namespace checks {
using patch::U8; enum { MOST = 1200 }; static U8* g_at[MOST]; static int g_n;
static bool can(char* why, int size) {
    using namespace patch; static bool looked; if (!looked) { looked = true; HMODULE m = client();
        U8* f = only(m, "55 8B EC A1 ?? ?? ?? ?? 81 EC 18 04 00 00 53 56 57 85 C0 74 3B 83 78 74 01 74 35 FF 15 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 39 41 40 74 24 8B F8 E8 ?? ?? ?? ?? 84 C0 75 19 6A 01 68 9A 00 00 00 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 10"); // one of them whole
        if (f && *(DWORD*)(f + 4) == *(DWORD*)(f + 35)) { U8 *ask = f + 27, *other = target(f + 46); DWORD guard = *(DWORD*)(f + 4); U8* say = target(f + 72); Text t[8]; int n = other && say ? texts(m, t, 8) : 0; bool full = false;
            for (int i = 0; i < n; i++) for (U8 *p = t[i].at + 16, *e = t[i].at + t[i].len - 64; p < e && (p = (U8*)memchr(p, 0xFF, e - p)); p++) {
                if (memcmp(p, ask, 6)) continue; bool c = same(p + 6, "8B 0D") && same(p + 12, "39 41 40 74"), d = same(p + 6, "8B 15") && same(p + 12, "39 42 40 74"); if ((!c && !d) || *(DWORD*)(p + 8) != guard) continue; U8 *to = p + 17 + (signed char)p[16], *second = p - 2; if (*second != 0x74 || second + 2 + (signed char)second[1] != to) continue;
                U8 *first = 0, r = 0; if (second[-4] == 0x83 && (second[-3] & 0xF8) == 0x78 && second[-2] == 0x74 && second[-1] == 1) first = second - 6, r = second[-3] & 7; else if (second[-3] == 0x39 && (second[-2] & 0xC0) == 0x40 && (second[-2] & 7) != 4 && second[-1] == 0x74) first = second - 5, r = second[-2] & 7; else continue; // [guard + 74h] against 1, or against a register that holds it
                if (*first != 0x74 || first + 2 + (signed char)first[1] != to) continue; U8* test = first - 2; bool zero = (test[0] == 0x85 && test[1] == (0xC0 | r << 3 | r)) || ((test[0] == 0x3B && (test[1] >> 3 & 7) == r && test[1] >= 0xC0) || (test[0] == 0x39 && (test[1] & 7) == r && test[1] >= 0xC0)); if (!zero) continue; // is there a guard at all?
                U8* q = p + 17; if (!same(q, "8B F8 E8") || target(q + 2) != other || !same(q + 7, "84 C0 75") || q + 11 + (signed char)q[10] != to) continue; U8* call = to - 8; if (*call != 0xE8 || target(call) != say || !same(to - 3, "83 C4 10")) continue; // the complaint is the last thing before the place all of them jump to
                if (g_n == MOST) full = true; else g_at[g_n++] = first; }
            if (full || g_n < 500) g_n = 0; } }
    if (g_n) snprintf(why, size, "%d checks found", g_n); else snprintf(why, size, NOT_FOUND); return g_n != 0;
}
static bool put(U8 from, U8 to) { // a page at a time
    bool ok = true; for (int i = 0; i < g_n;) { U8* page = (U8*)((size_t)g_at[i] & ~(size_t)4095); int e = i; while (e < g_n && g_at[e] < page + 4096) e++; DWORD o; if (!VirtualProtect(page, 4096, PAGE_EXECUTE_READWRITE, &o)) { ok = false; i = e; continue; } for (; i < e; i++) { if (*g_at[i] == from) *(volatile U8*)g_at[i] = to; if (*g_at[i] != to) ok = false; } VirtualProtect(page, 4096, o, &o); FlushInstructionCache(GetCurrentProcess(), page, 4096); } return ok;
}
static bool set(bool on) { bool ok = on ? put(0x74, 0xEB) : put(0xEB, 0x74); if (on && !ok) put(0xEB, 0x74); return ok; }
} }
