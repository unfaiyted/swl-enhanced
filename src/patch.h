// Finds places in the client by their exact bytes and leads single calls through our own code. A site is only touched if everything around it is as expected, and is put back on stop.
#pragma once
#include <windows.h>
#include <string.h>
#include "quiet.h"
namespace patch {
typedef unsigned char U8;
struct Text { U8* at; size_t len; }; static U8 *g_base, *g_end;
static int texts(HMODULE m, Text* t, int most) {
    g_base = (U8*)m; auto nt = (IMAGE_NT_HEADERS*)(g_base + ((IMAGE_DOS_HEADER*)g_base)->e_lfanew); auto s = IMAGE_FIRST_SECTION(nt); g_end = g_base + nt->OptionalHeader.SizeOfImage; int n = 0;
    for (int i = 0; i < nt->FileHeader.NumberOfSections && n < most; i++) if (s[i].Characteristics & IMAGE_SCN_MEM_EXECUTE) t[n++] = {g_base + s[i].VirtualAddress, s[i].Misc.VirtualSize < s[i].SizeOfRawData ? s[i].Misc.VirtualSize : s[i].SizeOfRawData};
    return n;
}
static bool inside(const void* p, size_t n = 4) { return (U8*)p >= g_base && (U8*)p + n <= g_end; }
static int hex(char c) { return c <= '9' ? c - '0' : c - 'A' + 10; }
static bool same(const U8* p, const char* sig) { // "8B ?? 24": two characters a byte
    for (; *sig; sig += sig[2] ? 3 : 2, p++) if (*sig != '?' && *p != hex(sig[0]) * 16 + hex(sig[1])) return false; return true;
}
static U8* only(HMODULE m, const char* sig) { // the one place with these bytes; 0 if there is none or more than one
    Text t[8]; int n = texts(m, t, 8); size_t l = (strlen(sig) + 1) / 3; U8 first = (U8)(hex(sig[0]) * 16 + hex(sig[1])), *hit = 0;
    for (int i = 0; i < n; i++) for (U8 *p = t[i].at, *e = p + t[i].len - l; p < e && (p = (U8*)memchr(p, first, e - p)); p++) if (same(p, sig)) { if (hit) return 0; hit = p; }
    return hit;
}
static U8* target(U8* call) { U8* t = call + 5 + *(int*)(call + 1); return *call == 0xE8 && inside(t, 16) ? t : 0; }
static void** vtable(HMODULE m, const char* cls) { // of a class of the client, by the name its compiler left in the program: name -> type -> locator (of the whole object) -> table
    char* b = (char*)m; auto nt = (IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew); auto s = IMAGE_FIRST_SECTION(nt); size_t l = strlen(cls) + 1; g_base = (U8*)b; g_end = g_base + nt->OptionalHeader.SizeOfImage;
    auto each = [&](auto f) { for (int i = 0; i < nt->FileHeader.NumberOfSections; i++) if (!(s[i].Characteristics & IMAGE_SCN_MEM_EXECUTE) && s[i].Characteristics & IMAGE_SCN_MEM_READ && s[i].SizeOfRawData) if (char* r = f(b + s[i].VirtualAddress, (size_t)(s[i].Misc.VirtualSize < s[i].SizeOfRawData ? s[i].Misc.VirtualSize : s[i].SizeOfRawData))) return r; return (char*)0; };
    auto word = [&](DWORD v, bool loc) { return each([&](char* p, size_t n) { for (size_t i = 12; i + 16 <= n; i += 4) if (*(DWORD*)(p + i) == v && (!loc || (!*(DWORD*)(p + i - 12) && !*(DWORD*)(p + i - 8)))) return p + i; return (char*)0; }); };
    char* name = each([&](char* p, size_t n) { for (size_t i = 0; i + l <= n; i += 4) if (*(DWORD*)(p + i) == *(DWORD*)cls && !memcmp(p + i, cls, l)) return p + i; return (char*)0; }); if (!name) return 0;
    char* loc = word((DWORD)(name - 8), true); char* ref = loc ? word((DWORD)(loc - 12), false) : 0; return ref ? (void**)(ref + 4) : 0;
}
static bool code(const void* p, size_t n) { Text t[8]; for (int i = 0, k = texts((HMODULE)g_base, t, 8); i < k; i++) if ((U8*)p >= t[i].at && (U8*)p + n < t[i].at + t[i].len) return true; return false; }
struct Call { U8* at; void* to; void* was; }; // `was` is set before the call can reach us
static bool write(U8* at, LONG rel) { DWORD o; if (!VirtualProtect(at, 5, PAGE_EXECUTE_READWRITE, &o)) return false; InterlockedExchange((LONG*)(at + 1), rel); VirtualProtect(at, 5, o, &o); FlushInstructionCache(GetCurrentProcess(), at, 5); return true; } // in one go: the game may be running this very line
static bool lead(Call& c) { return write(c.at, (LONG)((U8*)c.to - c.at - 5)); }
static bool g_led; // a call could not be put back and still leads to us: from then on quiet() never says that we may go
static bool undo(Call& c) { if (c.at + 5 + *(int*)(c.at + 1) != c.to || write(c.at, (LONG)((U8*)c.was - c.at - 5))) return true; g_led = true; return false; }
extern "C" { volatile LONG swlpad_in; } static volatile LONG& g_in = swlpad_in; // game threads inside our code right now. Only for what is over in a moment: whoever calls something of the client from inside that takes long (a file, a shader), on several threads, needs a count of its own, or this one is hardly ever 0 and no other switch comes out. A piece of assembly counts itself with the two below, which change nothing but the flags
#define PATCH_IN "lock; incl _swlpad_in; "
#define PATCH_OUT "lock; decl _swlpad_in; "
static bool g_stayed; // somebody was still in our code when quiet() gave up: for a switch that fails while it goes on, see turn() of Perf
static bool quiet(volatile LONG& n = g_in) { bool still = settled([&] { return n; }, [](int ms) { Sleep(ms); }); if (!still) g_stayed = true; return still && !g_led; } // after the calls are put back. false: our code must stay in memory
struct In { In() { InterlockedIncrement(&g_in); } ~In() { InterlockedDecrement(&g_in); } };
// What our code must not disturb: the client's compiler keeps values in any register across its own small functions
#define PATCH_SAVE "pushal; subl $128,%esp; movups %xmm0,(%esp); movups %xmm1,16(%esp); movups %xmm2,32(%esp); movups %xmm3,48(%esp); movups %xmm4,64(%esp); movups %xmm5,80(%esp); movups %xmm6,96(%esp); movups %xmm7,112(%esp);"
#define PATCH_LOAD "movups (%esp),%xmm0; movups 16(%esp),%xmm1; movups 32(%esp),%xmm2; movups 48(%esp),%xmm3; movups 64(%esp),%xmm4; movups 80(%esp),%xmm5; movups 96(%esp),%xmm6; movups 112(%esp),%xmm7; leal 128(%esp),%esp; popal;" // keeps the flags
}
