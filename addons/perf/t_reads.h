// reads: only counts. Files that the client's main thread reads from the disk itself, instead of a loader: what kind, how long, and how many of them while somebody is being made (seen by `arrive`, if that is on).
// All files of the game come through one function (0x968FF0). We stand at its call that reads (0x96916A) and note the time. The request is in ebx: its number at +0x10, its kind at +0x14 (with flags above the lowest 21 bits), as 0x94EAAA and 0x927F16 read it.
#pragma once
namespace tweak { namespace reads {
static patch::Call g_call; struct Kind { DWORD type; unsigned n; double ms; }; static Kind g_kind[16]; struct Sum { unsigned n, slow, making; double ms, makingMs, worst, frame, frameMost; DWORD worstType, worstNumber; }; static Sum g_sum; static unsigned g_lastFrame; // frame: together within 50 ms of each other
extern "C" { __attribute__((used)) void* swlpad_rdWas; __attribute__((used)) volatile LONG swlpad_rdIn; void __cdecl swlpad_rdNote(const patch::U8* request, unsigned from) __asm__("_swlpad_rdNote"); unsigned __cdecl swlpad_rdNow() __asm__("_swlpad_rdNow"); }
extern "C" __attribute__((used, force_align_arg_pointer)) unsigned __cdecl swlpad_rdNow() { if (!g_main || GetCurrentThreadId() != g_main) return 0; LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.LowPart | 1; }
extern "C" __attribute__((used, force_align_arg_pointer)) void __cdecl swlpad_rdNote(const patch::U8* request, unsigned from) {
    if (!from) return; static LARGE_INTEGER f; if (!f.QuadPart) QueryPerformanceFrequency(&f); LARGE_INTEGER t; QueryPerformanceCounter(&t); double ms = (t.LowPart - from) * 1000. / f.QuadPart; Sum& s = g_sum; DWORD type = *(DWORD*)(request + 0x14) & 0x1FFFFF; s.n++; s.ms += ms; s.slow += ms >= 1;
    if (arriving::g_making) { s.making++; s.makingMs += ms; } if (ms > s.worst) { s.worst = ms; s.worstType = type; s.worstNumber = *(DWORD*)(request + 0x10); } unsigned now = GetTickCount(); if (now - g_lastFrame > 50) s.frame = 0; g_lastFrame = now; s.frame += ms; s.frameMost = std::max(s.frameMost, s.frame);
    for (auto& k : g_kind) if (!k.n || k.type == type) { k.type = type; k.n++; k.ms += ms; break; }
}
// Five arguments, taken away by the callee; eax is the file, and ebx, esi, edi are the caller's
__attribute__((naked)) static void onRead() { __asm__("lock; incl _swlpad_rdIn; pushl %ebp; movl %esp,%ebp; pushl %eax; call _swlpad_rdNow; pushl %eax; pushl 24(%ebp); pushl 20(%ebp); pushl 16(%ebp); pushl 12(%ebp); pushl 8(%ebp); movl -4(%ebp),%eax; call *_swlpad_rdWas; movl %eax,-4(%ebp); pushl -8(%ebp); pushl %ebx; call _swlpad_rdNote; movl -4(%ebp),%eax; movl %ebp,%esp; popl %ebp; lock; decl _swlpad_rdIn; ret $20"); }
static bool find() {
    using namespace patch; HMODULE m = client(); void** t = m ? vtable(m, ".?AVLocalRDBSource_c@@") : 0; if (!t) return false; U8* f = (U8*)t[5]; if (!code(f, 0x188) || !same(f, "55 8B EC 83 E4 F0 81 EC F4 05 00 00 53 8B 5D 08 56 57") || !same(f + 0xA9, "8B 43 10 8B 4B 14") || !same(f + 0x173, "8D 84 96 00 01 00 00 E8 ?? ?? ?? ?? 84 C0 0F 84")) return false; // the request, its number and kind; the read
    U8* g = target(f + 0x17A); if (!g || !same(g, "55 8B EC 53 8B 5D 08 56 8B F0 83 7E 24 00 57 74") || !same(g + 0x5E, "5F 5E 5B 5D C2 14 00")) return false; swlpad_rdWas = g; g_call = {f + 0x17A, (void*)onRead, g}; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); } snprintf(why, size, "%s", ok ? "the place was found" : NOT_FOUND); return ok; }
static bool set(bool on) { if (on) { g_sum = {}; for (auto& k : g_kind) k = {}; if (patch::lead(g_call)) return true; } bool ok = patch::undo(g_call); return patch::quiet(swlpad_rdIn) && patch::quiet() && ok && !on; }
static int tell(char* o, int size) { // since the last time
    Sum s = g_sum; g_sum = {}; Kind k[16]; memcpy(k, g_kind, sizeof k); for (auto& x : g_kind) x = {}; std::sort(k, k + 16, [](const Kind& a, const Kind& b) { return a.ms > b.ms; });
    int n = snprintf(o, size, "%u files read by the main thread itself, %.0f ms, %u of them took 1 ms or more, the longest %.1f (%lu:%lu); most in a row %.0f ms; while somebody was made: %u, %.0f ms", s.n, s.ms, s.slow, s.worst, s.worstType, s.worstNumber, s.frameMost, s.making, s.makingMs); bool any = false; for (auto& x : k) if (x.n && n < size - 1) { n += snprintf(o + n, size - n, "%s %lu %u in %.0f ms", any ? "," : "; kinds:", x.type, x.n, x.ms); any = true; } return std::min(n, size - 1);
}
} }
