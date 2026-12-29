// hash: the check value of a render state worked out faster, with the same result (state_hash.h). So it can be switched at any time, also with states about that have the client's value.
// The five places that ask for it lead here. What the client does before that, putting the slots of the state in order, is still its own.
#pragma once
#include "patch.h"
#include "state_hash.h"
namespace hash {
static patch::Call g_calls[5]; extern "C" { void* swlpad_hashOrder; unsigned swlpad_hashValue(unsigned char*) __asm__("_swlpad_hashValue"); }
extern "C" __attribute__((used, target("general-regs-only"))) unsigned swlpad_hashValue(unsigned char* s) { return state::value(s); }
__attribute__((naked)) static void ours() { __asm__(PATCH_IN "pushl %edi; pushl $12; movl %esi,%edi; call *_swlpad_hashOrder; pushl %esi; call _swlpad_hashValue; addl $4,%esp; movl %eax,0x34(%esi); movl $12,0x30(%esi); popl %edi; " PATCH_OUT "leal 0x34(%esi),%eax; ret"); } // state in esi, answer in eax: where the value is
// Mostly the state has its value already. Counting a thread in and out for that would cost more than all of this gains, so this short piece lies outside the DLL and is never taken away: a thread may be in it whenever it likes.
static void* stub() { static patch::U8* p; if (!p && (p = (patch::U8*)VirtualAlloc(0, 4096, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE))) { static const patch::U8 c[] = {0x83, 0x7E, 0x30, 12, 0x75, 4, 0x8D, 0x46, 0x34, 0xC3, 0xE9}; memcpy(p, c, sizeof c); *(int*)(p + 11) = (int)((char*)ours - (char*)(p + 15)); FlushInstructionCache(GetCurrentProcess(), p, 16); } return p; }
static bool can(char* why, int size) {
    using namespace patch; static bool looked, found; if (!looked) { looked = true; HMODULE m = tweak::client();
        U8* f = only(m, "55 8B EC 83 EC 08 83 7E 30 0C 53 57 0F 84 7E 02 00 00 6A 0C 8B FE E8 ?? ?? ?? ?? 8D 86 F0 01 00 00 8D 7D FC C7 45 FC C5 9D 1C 81 E8 ?? ?? ?? ?? 8D 4E 5C 8D 51 54 B8 C5 9D 1C 81 3B CA");
        static const struct { int at; const char* sig; } parts[] = {{0x8F, "8D 86 B0 00 00 00"}, {0x95, "8D 78 54 BA C5 9D 1C 81"}, {0xEB, "8D 8E 04 01 00 00"}, {0xF3, "8D 79 38 BA C5 9D 1C 81"}, {0x148, "8D 86 3C 01 00 00"}, {0x150, "8D 78 38 BA C5 9D 1C 81"}, {0x1AA, "8D 8E 74 01 00 00"}, {0x1B2, "8D 79 28 BA C5 9D 1C 81"}, {0x208, "8D 86 9C 01 00 00"}, {0x210, "8D 78 28 BA C5 9D 1C 81"}, {0x26C, "80 BE C7 01 00 00 00 89 45 FC 74 0E 8B 4E 58 8D 45 FC E8 ?? ?? ?? ?? 8B 45 FC 89 46 34 C7 46 30 0C 00 00 00 5F 8D 46 34 5B 8B E5 5D C3"}}; bool ok = f && inside(f, 0x2A0); for (auto& p : parts) ok = ok && same(f + p.at, p.sig); // the six blocks, where they are and how long
        U8 *order = ok ? target(f + 22) : 0, *list = ok ? target(f + 43) : 0; if (order && list && same(order, "55 8B EC 51 8B 55 08 8B C2 23 47 2C") && same(list, "55 8B EC 83 E4 F8 51 8B 0F 69 C9 93 01 00 01 56 8B F0 8B 46 08 0F B6 D0 33 CA")) {
            Text t[8]; int n = texts(m, t, 8), k = 0; for (int i = 0; i < n; i++) for (U8 *p = t[i].at + 5, *e = t[i].at + t[i].len - 5; p < e && (p = (U8*)memchr(p, 0xE8, e - p)); p++) if (p + 5 + *(int*)(p + 1) == f && same(p - 5, "10 EB 02 33 F6")) { if (k < 5) g_calls[k] = {p, stub(), f}; k++; } // "lea esi,[..+10h]; jmp; xor esi,esi" stands before each
            swlpad_hashOrder = order; found = k == 5 && g_calls[0].to; } }
    snprintf(why, size, found ? "same value, three blocks at a time" : "this client is not as expected"); return found;
}
static bool set(bool on) { if (!on) { for (auto& c : g_calls) patch::undo(c); return patch::quiet(); } for (auto& c : g_calls) if (!patch::lead(c)) { for (auto& d : g_calls) patch::undo(d); return false; } return true; }
}
