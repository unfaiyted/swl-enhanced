// jobstacks: the client's job system (Intel's TBB) has a worker for each processor but one, and asks for 2 MB of stack for each. This makes it 1 MB, which is also the least Wine gives. The most seen in use was 132 KB, and up to 64 of that is a gap that TBB leaves on purpose at the top.
//  - Only when the game starts: the size is noted once, by whichever of three places asks first (0x465B42, 0x465D9F, 0xE4729B). If it is noted already we change nothing and say so.
//  - Is 1 MB enough? A thread of the client that waits for jobs runs them itself meanwhile, and all these threads have 1 MB (the EXE asks for no more). TBB takes no further job on top of others once half of the stack is used. The deepest chain of calls we could follow from any job needs 34 KB, or about 120 with a failed assert.
//    What is called through tables cannot be followed in full, so tell looks how deep the workers really went.
#pragma once
#include <tlhelp32.h>
namespace tweak { namespace jobstacks {
using patch::U8; static U8* g_at[3]; static U8** g_market; static DWORD g_mark; // the third byte of the size, three times; TBB's one object that has it, null before; what lies on the stack of each worker: where its loop returns to
static bool find() {
    using namespace patch; HMODULE m = client(); U8* one = only(m, "68 00 00 20 00 8D 4E FF E8 ?? ?? ?? ?? 83 C4 04 8B F8"); U8* arena = one ? target(one + 8) : 0; U8* loop = only(m, "55 8B EC 83 EC 08 A1 ?? ?? ?? ?? 33 C5 89 45 FC 56 8B 75 08 8B 4E 0C 69 C9 C9 61 00 00 B8 37 9E FF FF 2B C1 25 FF FF 00 00 E8 ?? ?? ?? ?? 89 65 F8 8B 55 F8 56 E8 ?? ?? ?? ?? 33 C0");
    if (!arena || !loop || !code(arena, 0x40) || !same(arena, "55 8B EC 83 E4 F8 6A FF 68") || !only(m, "83 E2 04 81 CA 00 00 01 00 52 50 8B 45 0C 68")) return false; // the last: the number is what is set aside for the stack
    U8* open = target(arena + 0x32); if (!open || !code(open, 0x110) || !same(open + 0x45, "8B 35 ?? ?? ?? ?? 85 F6 74 21 8B 45 08 FF 46 04 39 46 10 0F 83") || !same(open + 0xF3, "8B F0 A3") || *(U8**)(open + 0x47) != *(U8**)(open + 0xF6)) return false; g_market = *(U8***)(open + 0x47); if (!inside(g_market)) return false;
    int n = 0; Text t[8]; for (int i = 0, k = texts(m, t, 8); i < k; i++) for (U8 *p = t[i].at + 8, *e = t[i].at + t[i].len - 5; p < e && (p = (U8*)memchr(p, 0xE8, e - p)); p++) if (p + 5 + *(int*)(p + 1) == arena) { if (n == 3 || !same(p - 8, "68 00 00 20 00 8D") || p[-1] != 0xFF) return false; g_at[n++] = p - 5; } // every place that asks
    g_mark = (DWORD)loop + 0x3A; return n == 3;
}
static bool found() { static bool looked, ok; if (!looked) { looked = true; ok = find(); } return ok; }
static DWORD now() { U8* k = *g_market; DWORD n = 0; SIZE_T got; return k && ReadProcessMemory(GetCurrentProcess(), k + 0x10, &n, 4, &got) ? n : 0; } // the object goes when the last thread that used it ends
static bool can(char* why, int size) { if (!found()) { snprintf(why, size, "this client is not as expected"); return false; } if (DWORD n = now()) { snprintf(why, size, "the workers run already, with %lu KB each", n >> 10); return false; } snprintf(why, size, "the workers do not run yet"); return true; }
static bool set(bool on) { bool ok = true; for (auto p : g_at) ok = byte(p, on ? 0x10 : 0x20) && ok; if (on && !ok) set(false); return ok; }
struct Used { int workers, most, room; }; // KB
template <class Each> static void each(Each f) { // f(id, from, to of its stack, what is read of it) for each worker. Only reads, and with a function that fails instead of crashing when a thread ends meanwhile
    HANDLE me = GetCurrentProcess(), s = CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0); auto ask = (LONG(WINAPI*)(HANDLE, int, void*, ULONG, ULONG*))GetProcAddress(GetModuleHandleA("ntdll.dll"), "NtQueryInformationThread"); if (s == INVALID_HANDLE_VALUE || !ask) return; std::vector<DWORD> b(16384); THREADENTRY32 t = {sizeof t}; SIZE_T got;
    for (BOOL is = Thread32First(s, &t); is; is = Thread32Next(s, &t)) { if (t.th32OwnerProcessID != GetCurrentProcessId()) continue; HANDLE h = OpenThread(THREAD_QUERY_INFORMATION, FALSE, t.th32ThreadID); if (!h) continue; struct { LONG a; U8* teb; DWORD b[5]; } i = {}; U8 *top = 0, *low = 0; bool ok = ask(h, 0, &i, sizeof i, 0) >= 0 && i.teb && ReadProcessMemory(me, i.teb + 4, &top, 4, &got) && ReadProcessMemory(me, i.teb + 0xE0C, &low, 4, &got) && low < top; CloseHandle(h); if (!ok) continue;
        U8* from = top - low > 0x12000 ? top - 0x12000 : low; bool worker = false; for (U8* p = from; p < top && !worker; p += 0x10000) { SIZE_T n = std::min<SIZE_T>(0x10000, top - p); if (!ReadProcessMemory(me, p, b.data(), n, &got)) break; for (SIZE_T k = 0; k < n / 4; k++) worker |= b[k] == g_mark; } if (worker) f(t.th32ThreadID, low, top, b); }
    CloseHandle(s);
}
static std::vector<DWORD> workers() { std::vector<DWORD> v; each([&](DWORD id, U8*, U8*, std::vector<DWORD>&) { v.push_back(id); }); return v; }
static Used used() {
    Used r = {}; HANDLE me = GetCurrentProcess(); SIZE_T got; each([&](DWORD, U8* low, U8* top, std::vector<DWORD>& b) {
        r.workers++; r.room = std::max<int>(r.room, (top - low) >> 10); MEMORY_BASIC_INFORMATION q; U8* deep = 0; for (U8* p = low; p < top && !deep && VirtualQuery(p, &q, sizeof q); p = (U8*)q.BaseAddress + q.RegionSize) { if (q.State != MEM_COMMIT || q.Protect != PAGE_READWRITE) continue; U8* e = std::min(top, (U8*)q.BaseAddress + q.RegionSize); for (U8* a = p; a < e && !deep; a += 0x10000) { SIZE_T n = std::min<SIZE_T>(0x10000, e - a); if (!ReadProcessMemory(me, a, b.data(), n, &got)) break; for (SIZE_T k = 0; k < n / 4 && !deep; k++) if (b[k]) deep = a + k * 4; } } // never used is still 0
        if (deep) r.most = std::max<int>(r.most, (top - deep + 1023) >> 10); });
    return r;
}
static int tell(char* o, int size) {
    DWORD n = now(); if (!n) return snprintf(o, size, "the workers do not run yet"); if (n != 1 << 20) return snprintf(o, size, "came too late: the workers have %lu KB each", n >> 10);
    Used u = used(); return snprintf(o, size, "%d workers with 1 MB of stack instead of 2, so %d MB of addresses came back; the deepest used %d KB so far", u.workers, u.workers, u.most);
}
} }
