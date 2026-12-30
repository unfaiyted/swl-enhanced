// The way back to the character list could stop the game for good. When a picture or font out of the game's files is opened (0xBC2280), the client orders the file and then sleeps until it is there, without a limit.
// But of all orders it sends off only about 100 at once and parks the rest (0x950450), and what is parked is sent off only by the main thread's own round (0x94A810). If the main thread is the one that sleeps there, nobody ever sends it off.
// So here, whenever somebody sleeps in that wait, parked orders are sent off first, in their order and by the client's own two functions, as its round does. Nothing is loaded that was not ordered, and nothing is finished here. See docs/login.md.
#pragma once
#include "patch.h"
namespace parked {
extern "C" { void *swlpad_parkPop, *swlpad_parkSend; } static void (*g_log)(const char*, ...); static char** g_manager; static patch::U8* g_at; static void** g_was; static bool g_on; static volatile LONG g_sent, g_waits; static LONG g_told;
enum { QUEUE = 0xD0, MOST = 32 }; // MOST: with one sleep
struct Stub { patch::U8 code[8]; void* to; void* self; }; static Stub* g_stub; // the client keeps the address of "sleep" in a register for as long as it waits. So what it holds is a jump in memory that is never given back, and only where that leads changes
__attribute__((naked)) static bool __cdecl send(char* manager) { // takes one parked order and sends it off. The function that takes it writes the order, with one use, into our place; the one that sends it off lets go of that use
    __asm__("pushl %ebp; movl %esp,%ebp; pushl %ebx; pushl %esi; pushl %edi; pushl $0; movl %esp,%ecx; pushl %ecx; movl 8(%ebp),%eax; addl $0xD0,%eax; pushl %eax; call *_swlpad_parkPop; testb %al,%al; je 1f; movl 8(%ebp),%eax; call *_swlpad_parkSend; movl $1,%eax; jmp 2f; 1: xorl %eax,%eax; "
            "2: leal -12(%ebp),%esp; popl %edi; popl %esi; popl %ebx; popl %ebp; ret"); }
__attribute__((force_align_arg_pointer)) static void WINAPI onSleep(DWORD ms) { patch::In in; char* m = *g_manager; int n = 0; while (m && n < MOST && send(m)) n++; if (n) { InterlockedExchangeAdd(&g_sent, n); InterlockedIncrement(&g_waits); } ((void (WINAPI*)(DWORD))*g_was)(ms); }
static bool find(HMODULE m) {
    using namespace patch; U8* w = only(m, "83 B8 90 00 00 00 00 75 3C 8B 35 ?? ?? ?? ?? 90 8B 83 FC 00 00 00 8B 48 68 83 C0 68 83 F9 07 74 24 8B 83 FC 00 00 00 8B 50 68 83 C0 68 83 FA 06 74 13 6A ?? FF D6 8B 83 FC 00 00 00 83 B8 90 00 00 00 00 74 CB"); // the wait. ??: how long it sleeps, which Perf may have changed
    U8* r = only(m, "83 FA 64 7D 6D 8D BE D0 00 00 00 8B FF 8D 44 24 20 50 57 E8 ?? ?? ?? ?? 84 C0 74 49 8B 44 24 20 51 8B CC C7 01 00 00 00 00 85 C0 74 26 89 01 8B 48 08 83 C0 08 81 F9 40 0C AA 3B 74 0B BA 01 00 00 00 F0 0F C1 10 EB 0B 8B 4C 24 24 8B 01 8B 50 0C FF D2 8B C6 E8 ?? ?? ?? ?? 8B 86 8C 00 00 00 83 F8 64 7C A8"); // the round that sends off what is parked
    U8* g = only(m, "83 BB F0 00 00 00 02 75 5A 8D 73 40 8D A4 24 00 00 00 00 E8 ?? ?? ?? ?? F3 0F 7E 43 24 8B 3D ?? ?? ?? ?? 8D 46 50"); if (!w || !r || !g) return false; U8 *pop = target(r + 19), *go = target(r + 85);
    if (!pop || !go || !same(pop, "55 8B EC 83 E4 F8 83 EC 14 53 8B 5D 08 56 8B 73 04 57 8B 06 8B 8E 80 00 00 00 3B C8 76 57") || !same(go, "55 8B EC 83 E4 F8 83 EC 0C 53 56 57 8B F8 8D 87 8C 00 00 00 B9 01 00 00 00 F0 0F C1 08")) return false;
    g_manager = *(char***)(g + 31); g_at = w + 11; g_was = *(void***)g_at; if (!inside(g_manager) || !inside(g_was) || ((DWORD)g_at & 7) > 4) return false; swlpad_parkPop = pop; swlpad_parkSend = go; return true;
}
static bool put(void** v) { DWORD o; if (!VirtualProtect(g_at, 4, PAGE_EXECUTE_READWRITE, &o)) return false; InterlockedExchange((LONG*)g_at, (LONG)v); VirtualProtect(g_at, 4, o, &o); FlushInstructionCache(GetCurrentProcess(), g_at, 4); return true; }
static void begin(void (*log)(const char*, ...), HMODULE client) {
    g_log = log; if (!find(client)) { log("parked: this client is not as expected, nothing changed"); return; } auto s = (Stub*)VirtualAlloc(0, sizeof(Stub), MEM_RESERVE | MEM_COMMIT, PAGE_EXECUTE_READWRITE); if (!s) return;
    s->to = (void*)onSleep; s->self = s; void** p = &s->to; s->code[0] = 0xFF; s->code[1] = 0x25; memcpy(s->code + 2, &p, 4); g_stub = s; if (!put(&s->self)) { log("parked: could not be switched on (%lu)", GetLastError()); s->to = *g_was; return; } g_on = true; log("parked: ready");
}
static void start(void (*log)(const char*, ...)) { begin(log, GetModuleHandleA(0)); }
static void update() { LONG n = g_sent; if (n != g_told) { g_log("parked: the game slept for a file while %ld orders were parked, sent off (%ld times so far); before, it could stand still here for good", n - g_told, g_waits); g_told = n; } } // about once a second
static void stop() { if (!g_on) return; if (!put(g_was)) patch::g_led = true; InterlockedExchangePointer(&g_stub->to, *g_was); g_on = false; }
}
