// steps: when the client's heap is full it takes 64 KB more from Windows, again and again. Linux can give one large page for 2 MB, but only if the whole 2 MB, beginning at a multiple of 2 MB, is there when it is touched first; so all that memory lies in small pages. This lets the heap grow by such pieces.
//  - Two places of the client: the call of VirtualAlloc in the function by which a heap grows (0x8B51C4), where the size is in a register and may still become larger, and the call by which it gives back its unused end (0x8B567B). Both under the client's own lock.
//  - Each piece is an allocation of its own, for the client gives memory back one allocation at a time and only from its beginning. The unused end is a multiple of 64 KB for the client and would nearly never begin where a piece does: it is made smaller until it does. One piece of it stays: the client gives its end back by itself as soon as more than 2 MB of it are unused, and would else return a piece and take it again each time a single block goes and comes. While addresses are short nothing stays, for then it grows by its own steps.
//  - The next piece goes right behind the area with the unused end, so that both become one.
//  - Only the large heap. The sound and others use the same function and stay as they are; so do single blocks from 256 KB on, which have their own way.
//  - What it costs: up to 2 MB at the end which nothing uses yet. When the largest free piece of addresses falls under 256 MB the client's own steps are used, until it is over 384 again; and for any single one for which there is no place.
//  - Under Windows there are no large pages for this. What is left there is that it asks 32 times less often.
// The first 100 MB, which the client takes at once, and the pools for small blocks are not changed by this: those are for `gather`.
#pragma once
#include "t_trim.h"
extern "C" { void* swlpad_stepsBack; }
namespace tweak { namespace steps {
using patch::U8; typedef unsigned U; enum : U { PIECE = 2 << 20, STEP = 65536 }; enum { STOP = 256, GO = 384, TRIES = 4 };
typedef void*(WINAPI* Alloc)(void*, SIZE_T, DWORD, DWORD);
static void** g_at; static void** g_was; static void* g_to; static patch::Call g_back; // the operand of the call; where it pointed: the client's import of VirtualAlloc; ours
static volatile bool g_short; // addresses are short
static double g_small, g_large; // ms for 64 KB as the client takes it and for a piece of ours, both with the first touch of each page, measured once
static struct { U pieces, beside, large, plain, none, refused, ends; U slow[2]; double ms, longest[2]; unsigned long long bytes, aside; } g_did; // beside: right after the one before; large: came as one large page; none: no place for a piece; ends: times the unused end was given back from the beginning of a piece; longest, and slow, times over 1 ms: finding the place, and the first touch
static double ms(LONGLONG t) { static LARGE_INTEGER f; if (!f.QuadPart) QueryPerformanceFrequency(&f); return t * 1e3 / f.QuadPart; } static LONGLONG clock() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static void keep(bool on) { trimming::g_keep = on && !g_short ? PIECE : 0; trimming::g_whole = on; }
static void room(unsigned mb) { if (mb < STOP) g_short = true; else if (mb >= GO) g_short = false; if (trimming::g_whole) keep(true); }
static bool ours(U8* h) { U8* o = *(U8* volatile*)trimming::g_heap; return o && trimming::at<U8*>(o, 0x10) == h; }
static char* place(Alloc get, char* next, U n, U* aside) { // n bytes from a multiple of 2 MB on, 0: none found
    if (next) if (void* p = get(next, n, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE)) { if (p == next) return (char*)p; VirtualFree(p, 0, MEM_RELEASE); }
    for (int i = 0; i < TRIES; i++) { auto raw = (char*)VirtualAlloc(0, n + PIECE - STEP, MEM_RESERVE, PAGE_NOACCESS); if (!raw) return 0; auto at = (char*)(((U)raw + PIECE - 1) & ~(PIECE - 1)); VirtualFree(raw, 0, MEM_RELEASE); void* p = get(at, n, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE); if (p == at) { *aside = at - raw; return at; } if (p) VirtualFree(p, 0, MEM_RELEASE); } return 0; // somebody else may take the place in between
}
extern "C" __attribute__((force_align_arg_pointer, used)) void* __cdecl swlpad_stepsGrow(U8* h, U* size) { // the client holds the lock of this heap, so there is only one of us for the large one
    auto get = (Alloc)*g_was; U n = *size; bool mine = ours(h);
    if (mine && !g_short && n && n < 1u << 30) { LONGLONG t = clock(); U all = (n + PIECE - 1) & ~(PIECE - 1), aside = 0; char* top = trimming::at<char*>(h, 0x18); U behind = top ? (U)top + trimming::at<U>(h, 0xC) + 0x28 : 0; if (behind & (PIECE - 1)) behind = 0; if (char* p = place(get, (char*)behind, all, &aside)) { // the area with the unused end stops 0x28 after it
        LONGLONG u = clock(); *(volatile char*)p = 0; double took[2] = {ms(u - t), ms(clock() - u)}; g_did.pieces += all / PIECE; g_did.beside += p == (char*)behind; g_did.large += took[1] > .01 ? 1 : 0; g_did.aside += aside; g_did.bytes += all; for (int i = 0; i < 2; i++) { g_did.ms += took[i]; g_did.slow[i] += took[i] > 1; g_did.longest[i] = std::max(g_did.longest[i], took[i]); } *size = all; return p; } g_did.none++; } // a small page is there in about 1 us, a large one has to be emptied first
    void* p = get(0, n, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE); if (mine) { g_did.plain++; g_did.refused += !p; } return p;
}
extern "C" __attribute__((force_align_arg_pointer, used)) char* __cdecl swlpad_stepsEnd(U8* h, char* p, U* size) { // the end is to go from p on: from the next beginning of a piece on instead, one piece later. 0: there is none
    if (!ours(h)) return p; U n = *size; p = (char*)trimming::whole(p, n); if (!p) return 0; if (n != *size) g_did.ends++; *size = n; return p;
}
__attribute__((naked)) static void onGrow() { __asm__(PATCH_IN "pushl %edi; movl %esp,%eax; pushl %eax; pushl %esi; call _swlpad_stepsGrow; addl $8,%esp; popl %edi; " PATCH_OUT "ret $16"); } // in the place of VirtualAlloc: the heap in esi, the size in edi, from which the client goes on
__attribute__((naked)) static void onBack() { __asm__(PATCH_IN "pushl %edi; movl %esp,%eax; pushl %eax; pushl %ecx; pushl %ebx; call _swlpad_stepsEnd; addl $12,%esp; popl %edi; " PATCH_OUT "testl %eax,%eax; je 1f; movl %eax,%ecx; movl %edi,%eax; jmp *_swlpad_stepsBack; 1: orl $-1,%eax; ret"); } // from ecx on, eax bytes, the same number in edi, the heap in ebx
static bool find() {
    using namespace patch; if (!trimming::found()) return false; HMODULE m = client();
    U8* p = only(m, "A1 ?? ?? ?? ?? 8D 7C 18 29 48 F7 D0 23 F8 3B FB 0F 86 7F 01 00 00 6A 04 68 00 30 00 00 57 6A 00 FF 15 ?? ?? ?? ?? 85 C0 0F 84 67 01 00 00 83 F8 FF 0F 84 5E 01 00 00 01 BE AC 01 00 00 8B 8E AC 01 00 00 3B 8E B0 01 00 00"); if (!p || *(U**)(p + 1) != trimming::g_step) return false;
    if (!same(p + 0xFC, "03 CF 89 4A 04 8B 56 0C 8B 4E 18 03 D7 E8") || !same(p + 0x137, "6A 01 57 50 8B C6 E8") || !same(p + 0x17B, "8B 11 01 79 04 52 89 01 56")) return false; // the size is taken from edi wherever it is used
    g_at = (void**)(p + 0x22); g_was = *(void***)g_at; if (!inside(g_was)) return false; U8* call = (U8*)swlpad_trimCall + 0x9B; g_back.at = call; g_back.to = (void*)onBack; g_back.was = swlpad_stepsBack = target(call); g_to = (void*)onGrow; return g_back.was != 0;
}
static bool found() { static bool looked, ok; if (!looked) { looked = true; ok = find(); } return ok; }
static bool can(char* why, int size) { if (!found()) { snprintf(why, size, "this client is not as expected"); return false; } snprintf(why, size, "from now on the heap grows by pieces of 2 MB"); return true; }
static bool put(void* v) { DWORD o; if (!VirtualProtect(g_at, 4, PAGE_EXECUTE_READWRITE, &o)) return false; InterlockedExchange((LONG*)g_at, (LONG)v); VirtualProtect(g_at, 4, o, &o); FlushInstructionCache(GetCurrentProcess(), g_at, 4); return true; }
static void weigh() { // what both ways cost here, some tenths of a ms
    auto touch = [](char* p, U n) { for (U i = 0; i < n; i += 4096) ((volatile char*)p)[i] = 0; }; g_small = g_large = 1e9; for (int r = 0; r < 3; r++) {
        char* v[16]; LONGLONG t = clock(); for (auto& p : v) if ((p = (char*)VirtualAlloc(0, STEP, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE))) touch(p, STEP); g_small = std::min(g_small, ms(clock() - t) / 16); for (auto p : v) if (p) VirtualFree(p, 0, MEM_RELEASE);
        U aside; t = clock(); char* p = place((Alloc)VirtualAlloc, 0, PIECE, &aside); if (p) { touch(p, PIECE); g_large = std::min(g_large, ms(clock() - t)); VirtualFree(p, 0, MEM_RELEASE); } } if (g_large > 1e8) g_large = g_small * 32;
}
static bool set(bool on) {
    if (on) { weigh(); if (!patch::lead(g_back)) return false; keep(true); if (put(&g_to)) return true; keep(false); patch::undo(g_back); return false; }
    bool ok = put(g_was); if (!ok) patch::g_led = true; ok = patch::undo(g_back) && ok; keep(false); return ok; // the pieces stay with the client, which gives them back like any other
}
static int tell(char* o, int size) {
    auto& d = g_did; U8* h = trimming::heap(); double end = h ? trimming::at<volatile U>(h, 0xC) / 1048576. : 0; if (!d.pieces && !d.plain) return snprintf(o, size, "the heap has not grown yet");
    return snprintf(o, size, "%llu MB in %u pieces of 2 MB, %u times right after the one before; %u times it came as a large page; %u steps as the client has them, %u of these because there was no place%s; costs: %.1f MB of the end unused now, %.0f MB skipped for a round address (open to others); %.1f ms for all: finding the place %.2f at most, %u times over 1 ms, the first touch %.2f and %u; taking memory was about %.0f ms shorter in all (64 KB: %.3f ms, 2 MB: %.3f). What the quicker finding gains only the frame rate shows",
        d.bytes >> 20, d.pieces, d.beside, d.large, d.plain, d.none, g_short ? "; addresses are short, so it rests" : "", end, d.aside / 1048576., d.ms, d.longest[0], d.slow[0], d.longest[1], d.slow[1], d.pieces * (g_small * 32 - g_large), g_small, g_large);
}
} }
