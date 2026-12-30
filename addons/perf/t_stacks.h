// stacks: Wine gives each thread of a 32-bit game three stacks, and at least 1 MB of addresses for each. The second one is for 64-bit code, which such a game does not have here: of its 1 MB only the last 4 KB are used, for a record Wine keeps there. This gives back all but the last 64 KB. See docs/client/addresses.md, 2.
//  - Each new thread does it for itself, when Windows tells our DLL that it has begun, so it cannot end meanwhile. Threads that were there before keep theirs. Nothing is put back when the switch goes off: only the next threads keep all of it again.
//  - It is Wine's own memory, so it is only touched if everything looks exactly as in the Wine this was read in; anything else is left alone and counted. Under Windows itself there is no such stack, and the switch says so.
//  - And only in a Wine that is in the list below. Which one it is says a sum over the machine code of its ntdll.so, where the stacks are made; a name or a version would not notice another build. After an update of Proton the switch stays off until test/stacks.sh has passed with it and its line is in the list.
//  - And not where Proton runs 32-bit programs in its other way, see sixtyFour(). Each of these checks must hold: the way, the list, and the shape and emptiness of each single stack.
//  - DLL_THREAD_ATTACH runs under the lock of the loader: no log, no memory taken, no waiting here.
#pragma once
namespace tweak { namespace stacks {
typedef unsigned char U8; typedef unsigned long long U64; enum { WHOLE = 1 << 20, KEEP = 1 << 16, PAGE = 4096 }; enum { DONE, OTHER, USED, REFUSED, KINDS };
static volatile LONG g_on, g_count[KINDS]; typedef LONG(WINAPI* Free)(HANDLE, void**, SIZE_T*, ULONG); static Free g_free;
static U8* wide() { U8* t = (U8*)NtCurrentTeb(); int off = *(int*)(t + 0xFDC); return off && off > -0x10000 && off < 0x10000 ? t + off : 0; } // Wine's 64-bit block of this thread, beside the one of 32 bit
static U64& at(U8* b, int o) { return *(U64*)(b + o); }
static U8* mine() { // the start of this thread's second stack, or 0 if anything is not as expected
    enum { BASE = 8, LIMIT = 0x10, SELF = 0x30, START = 0x1478, RECORD = 0x1488 }; U8* t = (U8*)NtCurrentTeb(); U8* w = wide(); MEMORY_BASIC_INFORMATION m; if (!w || !VirtualQuery(w, &m, sizeof m) || m.State != MEM_COMMIT || at(w, SELF) != (DWORD)w) return 0;
    U64 d = at(w, START), top = d + WHOLE; if (!d || d & 0xFFFF || top > 0xFFFF0000u || at(w, LIMIT) != d + 2 * PAGE || at(w, BASE) <= top - PAGE || at(w, BASE) >= top || at(w, RECORD) != at(w, BASE)) return 0; U8 *a = (U8*)(DWORD)d, *here = (U8*)__builtin_frame_address(0);
    if ((here >= a && here < a + WHOLE) || *(U8**)(t + 0xE0C) == a || !(*(DWORD*)(t + 4) <= d || *(DWORD*)(t + 0xE0C) >= top)) return 0; // not the stack we stand on
    struct { DWORD off, size, state, protect; } want[] = {{0, PAGE, MEM_RESERVE, 0}, {PAGE, PAGE, MEM_COMMIT, PAGE_READWRITE | PAGE_GUARD}, {2 * PAGE, WHOLE - 2 * PAGE, MEM_COMMIT, PAGE_READWRITE}}; for (auto& x : want) if (!VirtualQuery(a + x.off, &m, sizeof m) || m.BaseAddress != a + x.off || m.AllocationBase != a || m.RegionSize != x.size || m.State != x.state || m.Protect != x.protect || m.Type != MEM_PRIVATE) return 0;
    if (VirtualQuery(a + WHOLE, &m, sizeof m) && m.AllocationBase == a) return 0; return ((WORD*)(DWORD)at(w, RECORD))[1] == 0x14C ? a : 0; // the record says: a 32-bit program
}
static bool unused(const U8* a) { for (auto p = (const DWORD*)(a + 2 * PAGE), e = (const DWORD*)(a + WHOLE - PAGE); p < e; p += 8) if (p[0] | p[1] | p[2] | p[3] | p[4] | p[5] | p[6] | p[7]) return false; return true; } // never written to: reading it costs no memory
static int give() { // for the thread that calls. First the new start, then the memory: Wine frees what the start says when the thread ends. If somebody ends this thread in between, 1 MB stays behind; the other way round Wine would free what may be somebody else's by then
    U8* a = mine(); if (!a) return OTHER; if (!unused(a)) return USED; U8* w = wide(); volatile U64 &start = at(w, 0x1478), &limit = at(w, 0x10); U64 was = start, end = limit; start = limit = (DWORD)a + WHOLE - KEEP;
    void* from = a; SIZE_T size = WHOLE - KEEP; if (g_free(GetCurrentProcess(), &from, &size, MEM_RELEASE) >= 0) return DONE; limit = end; start = was; return REFUSED;
}
static volatile LONG g_live; // threads that live now and have given theirs back. One that others end is still counted
static void begun() { if (!g_on) return; int r = give(); InterlockedIncrement(&g_count[r]); if (r == DONE) InterlockedIncrement(&g_live); }
static void ended() { if (!g_count[DONE]) return; U8* w = wide(); if (w && at(w, 0x10) == at(w, 0x1478) && at(w, 0x10)) InterlockedDecrement(&g_live); } // Wine leaves two pages between the two, only we make them the same
// ---------- which Wine ----------
struct Known { U64 sum; unsigned size; const char* name; }; static const Known g_known[] = { // the machine code of ntdll.so (32 bit): test/stacks.sh prints the line for the installed one, once all its checks have passed
    {0xD45865DB41E2601Cull, 0x75EEC, "Proton Experimental 11.0-20261221"},
    {0xA5FDA3445D9B42B4ull, 0x76A0C, "Proton-CachyOS 11.0-20261204"},
};
static Known g_this; static bool g_any; // g_any: only test/stacks.cpp
static Known which() { // the Wine we run in; size 0 if its code was not found. Read with a function that fails instead of crashing: Wine does not list its own files among the memory
    Known k = {}; HMODULE n = GetModuleHandleA("ntdll.dll"); static char name[64]; auto id = (const char*(__cdecl*)())GetProcAddress(n, "wine_get_build_id"); if (!id) id = (const char*(__cdecl*)())GetProcAddress(n, "wine_get_version"); if (id) lstrcpynA(name, id(), sizeof name); k.name = name;
    auto way = (U8**)GetProcAddress(n, "__wine_syscall_dispatcher"); if (!way) way = (U8**)GetProcAddress(n, "__wine_unix_call_dispatcher"); if (!way || !*way) return k; HANDLE me = GetCurrentProcess(); SIZE_T got; static U8 b[PAGE]; struct Head { DWORD type, off, at, phys, file, size, flags, align; };
    U8* a = (U8*)((DWORD)*way & ~(PAGE - 1u)); int i = 0; for (; i < 1024; i++, a -= PAGE) if (!ReadProcessMemory(me, a, b, PAGE, &got)) return k; else if (!memcmp(b, "\x7f" "ELF\1\1", 6)) break; // the start of the file it lies in
    DWORD from = *(DWORD*)(b + 28), each = *(WORD*)(b + 42), many = *(WORD*)(b + 44); if (i == 1024 || each != sizeof(Head) || many > 32 || from + many * each > PAGE) return k; Head code = {}; for (DWORD j = 0; j < many; j++) { auto h = (Head*)(b + from + j * each); if (h->type == 1 && h->flags & 1) { if (code.size) return k; code = *h; } }
    if (!code.size || code.size > 16 << 20 || (DWORD)*way - (DWORD)a - code.at >= code.size) return k; U64 sum = 0xCBF29CE484222325ull; for (DWORD o = 0; o < code.size;) { DWORD l = code.size - o < PAGE ? code.size - o : PAGE; if (!ReadProcessMemory(me, a + code.at + o, b, l, &got) || got != l) return k; for (DWORD j = 0; j < l; j++) sum = (sum ^ b[j]) * 0x100000001B3ull; o += l; }
    k.sum = sum; k.size = code.size; return k;
}
static bool sixtyFour() { // Proton can also run 32-bit programs with its 64-bit side alone (WINEARCH=wow64), with the same ntdll.dll. There this stack is in real use. Then calls into Wine go where Windows itself has its way over to 64 bit; else they go straight into ntdll.so. Not to be told: yes
    HMODULE n = GetModuleHandleA("ntdll.dll"); auto call = (void**)GetProcAddress(n, "__wine_syscall_dispatcher"), over = (void**)GetProcAddress(n, "Wow64Transition"); return !call || !over || !*call || *call == *over;
}
static bool known(const Known& k) { if (k.size) for (auto& x : g_known) if (x.sum == k.sum && x.size == k.size) return true; return false; }
static bool look(char* why, int size) {
    HMODULE n = GetModuleHandleA("ntdll.dll"); g_free = (Free)GetProcAddress(n, "NtFreeVirtualMemory"); if (!GetProcAddress(n, "wine_get_version") || !g_free) { snprintf(why, size, "it is for Linux: Windows has no such stacks"); return false; }
    g_this = which(); if (!g_any && sixtyFour()) { snprintf(why, size, "this Proton runs the game in the 64-bit way, which needs these stacks"); return false; } if (!g_any && !known(g_this)) { snprintf(why, size, "this Proton is not known yet (%.40s)", g_this.name); return false; }
    bool ok = false; HANDLE t = CreateThread(0, 0, [](void* r) WINAPI -> DWORD { U8* a = mine(); *(bool*)r = a && unused(a); return 0; }, &ok, 0, 0); if (t) { WaitForSingleObject(t, INFINITE); CloseHandle(t); } snprintf(why, size, ok ? "this Proton is known" : "this Proton is known, but its threads are not as expected"); return ok; // looked at on a new thread
}
static bool can(char* why, int size) { static char said[96]; static bool looked, ok; if (!looked) { looked = true; ok = look(said, sizeof said); } snprintf(why, size, "%s", said); return ok; } // once: with the switch on a new thread no longer looks like this
static bool set(bool on) { if (on) for (auto& c : g_count) c = 0; InterlockedExchange(&g_on, on); return true; }
static int tell(char* o, int size) { LONG* c = (LONG*)g_count; LONG live = g_live < 0 ? 0 : g_live; return snprintf(o, size, "%.0f MB of addresses given back now, by %ld threads with 960 KB each; %ld did so since the start. Left alone: %ld not as expected, %ld in use, %ld refused", live * 15 / 16., live, c[DONE], c[OTHER], c[USED], c[REFUSED]); }
} }
