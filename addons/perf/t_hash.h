// hash: the check value of a render state worked out faster, with the same result (state_hash.h). So it can be switched at any time, also with states about that have the client's value.
// The five places that ask for it lead here. What the client does before that, putting the slots of the state in order, is still its own.
// Most states share their parts with the one before. So on the render thread the values of parts seen lately are kept; every byte is compared each time. The same goes for the three tables in which the client looks up finished states (blending, depth, rasterizer) for every draw.
#pragma once
#include "patch.h"
#include "state_hash.h"
namespace hash {
static patch::Call g_calls[8]; static state::Memory g_memory; // the last three: the tables
#define PLAIN_CODE __attribute__((used, target("general-regs-only"))) // the client keeps values in the others across these calls
extern "C" { void* swlpad_hashOrder; volatile LONG swlpad_hashOwner, swlpad_hashIn; // the render thread, and whether it is in here: it counts without a lock, as nobody else writes that number
PLAIN_CODE unsigned swlpad_hashValue(unsigned char* s, int own) { return own ? state::value(s, g_memory) : state::value(s); }
PLAIN_CODE void swlpad_hashFind(const state::Table* t, state::Node** out, const unsigned* key, int own, int kind) {
    state::Plain p{kind == 0 ? 84 : kind == 1 ? 56 : 40}; auto& m = g_memory;
    *out = !own ? state::entry(t, key, p.bytes / 4, p) : kind == 0 ? state::entry(t, key, 21, m.blend) : kind == 1 ? state::entry(t, key, 14, m.depth) : state::entry(t, key, 10, m.raster); } }
#define OWN_OR(work) "movl %fs:0x24,%ecx; cmpl _swlpad_hashOwner,%ecx; jne 2f; incl _swlpad_hashIn; movl $1,%ecx; " work "decl _swlpad_hashIn; jmp 1f; 2: " PATCH_IN "xorl %ecx,%ecx; " work PATCH_OUT "1: "
#define VALUE "pushl %edi; pushl %ecx; pushl $12; movl %esi,%edi; call *_swlpad_hashOrder; pushl %esi; call _swlpad_hashValue; addl $8,%esp; movl %eax,0x34(%esi); movl $12,0x30(%esi); popl %edi; " // the first call takes its number off the stack
__attribute__((naked)) static void ours() { __asm__(OWN_OR(VALUE) "leal 0x34(%esi),%eax; ret"); } // state in esi, answer in eax: where the value is
#define FIND(k) __attribute__((naked)) static void find##k() { __asm__(OWN_OR("pushl $" #k "; pushl %ecx; pushl 16(%esp); pushl 16(%esp); pushl %eax; call _swlpad_hashFind; movl 4(%esp),%eax; addl $20,%esp; ") "ret $8"); }
FIND(0) FIND(1) FIND(2) // table in eax, on the stack where the answer goes and what is wanted; answers with the first
// Mostly the state has its value already. Counting a thread in and out for that would cost more than all of this gains, so this short piece lies outside the DLL and is never taken away: a thread may be in it whenever it likes.
static void* stub() { static patch::U8* p; if (!p && (p = (patch::U8*)VirtualAlloc(0, 4096, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE))) { static const patch::U8 c[] = {0x83, 0x7E, 0x30, 12, 0x75, 4, 0x8D, 0x46, 0x34, 0xC3, 0xE9}; memcpy(p, c, sizeof c); *(int*)(p + 11) = (int)((char*)ours - (char*)(p + 15)); FlushInstructionCache(GetCurrentProcess(), p, 16); } return p; }
static bool can(char* why, int size) {
    using namespace patch; static bool looked, found; if (!looked) { looked = true; HMODULE m = tweak::client();
        U8* f = only(m, "55 8B EC 83 EC 08 83 7E 30 0C 53 57 0F 84 7E 02 00 00 6A 0C 8B FE E8 ?? ?? ?? ?? 8D 86 F0 01 00 00 8D 7D FC C7 45 FC C5 9D 1C 81 E8 ?? ?? ?? ?? 8D 4E 5C 8D 51 54 B8 C5 9D 1C 81 3B CA");
        static const struct { int at; const char* sig; } parts[] = {{0x8F, "8D 86 B0 00 00 00"}, {0x95, "8D 78 54 BA C5 9D 1C 81"}, {0xEB, "8D 8E 04 01 00 00"}, {0xF3, "8D 79 38 BA C5 9D 1C 81"}, {0x148, "8D 86 3C 01 00 00"}, {0x150, "8D 78 38 BA C5 9D 1C 81"}, {0x1AA, "8D 8E 74 01 00 00"}, {0x1B2, "8D 79 28 BA C5 9D 1C 81"}, {0x208, "8D 86 9C 01 00 00"}, {0x210, "8D 78 28 BA C5 9D 1C 81"}, {0x26C, "80 BE C7 01 00 00 00 89 45 FC 74 0E 8B 4E 58 8D 45 FC E8 ?? ?? ?? ?? 8B 45 FC 89 46 34 C7 46 30 0C 00 00 00 5F 8D 46 34 5B 8B E5 5D C3"}}; bool ok = f && inside(f, 0x2A0); for (auto& p : parts) ok = ok && same(f + p.at, p.sig); // the six blocks, where they are and how long
        U8 *order = ok ? target(f + 22) : 0, *list = ok ? target(f + 43) : 0; if (order && list && same(order, "55 8B EC 51 8B 55 08 8B C2 23 47 2C") && same(list, "55 8B EC 83 E4 F8 51 8B 0F 69 C9 93 01 00 01 56 8B F0 8B 46 08 0F B6 D0 33 CA")) {
            Text t[8]; int n = texts(m, t, 8), k = 0; for (int i = 0; i < n; i++) for (U8 *p = t[i].at + 5, *e = t[i].at + t[i].len - 5; p < e && (p = (U8*)memchr(p, 0xE8, e - p)); p++) if (p + 5 + *(int*)(p + 1) == f && same(p - 5, "10 EB 02 33 F6")) { if (k < 5) g_calls[k] = {p, stub(), f}; k++; } // "lea esi,[..+10h]; jmp; xor esi,esi" stands before each
            swlpad_hashOrder = order; found = k == 5 && g_calls[0].to; }
        static const char* const bytes[] = {"54", "38", "28"}; void* to[] = {(void*)find0, (void*)find1, (void*)find2}; for (int j = 0; found && j < 3; j++) { char sig[600]; snprintf(sig, sizeof sig, "55 8B EC 83 E4 F8 83 EC 0C 53 56 8B F0 8B 45 0C 8D 50 %s 57 B9 C5 9D 1C 81 3B C2 74 13 8D 49 00 0F B6 38 69 C9 93 01 00 01 40 33 CF 3B C2 75 F0 8B 56 20 8B C2 23 C1 39 46 24 77 09 D1 EA 83 C9 FF 2B CA 03 C1 8B 56 10 8B 3C C2 8B 76 04 8D 1C C2 89 7C 24 10 39 33 75 04 8B C6 EB 05 8B 43 04 8B 00 3B F8 74 52 8B 4D 0C 8D 57 08 E8", bytes[j]);
            U8 *g = only(m, sig), *less = g ? target(g + strlen(sig) / 3) : 0; found = less && less[0] == 0xB8 && less[1] == g[18] && same(less + 2, "00 00 00 56 8B 32 3B 31 75 17 83 E8 04 83 C1 04 83 C2 04 83 F8 04 73 EC 33 C0 85 C0 0F 98 C0 5E C3"); /* they compare bytes */ Text t[8]; int n = found ? texts(m, t, 8) : 0, k = 0; for (int i = 0; i < n; i++) for (U8 *p = t[i].at, *e = t[i].at + t[i].len - 5; p < e && (p = (U8*)memchr(p, 0xE8, e - p)); p++) if (p + 5 + *(int*)(p + 1) == g) { g_calls[5 + j] = {p, to[j], g}; k++; } found = found && k == 1; } }
    snprintf(why, size, found ? "same values, kept for what comes again" : "this client is not as expected"); return found;
}
static bool set(bool on) {
    if (!on) { for (auto& c : g_calls) patch::undo(c); bool ok = patch::quiet(); for (int i = 0; i < 200 && swlpad_hashIn; i++) Sleep(5); Sleep(20); /* counted out, it still has a jump of ours to do */ if (swlpad_hashIn) patch::g_stayed = true; return ok && !swlpad_hashIn; }
    swlpad_hashIn = 0; swlpad_hashOwner = (LONG)tweak::g_render; for (auto& c : g_calls) if (!patch::lead(c)) { set(false); return false; } return true;
}
static int tell(char* o, int size) { auto& m = g_memory; const char* r = " (resting)"; return snprintf(o, size, "seen again: blocks %d%%%s, slots %d%%%s, tables %d%%%s %d%%%s %d%%%s", m.blocks.share, m.blocks.rest ? r : "", m.lists.j.share, m.lists.j.rest ? r : "", m.blend.j.share, m.blend.j.rest ? r : "", m.depth.j.share, m.depth.j.rest ? r : "", m.raster.j.share, m.raster.j.rest ? r : ""); }
}
