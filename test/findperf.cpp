// Do the switches of addons/perf find their places in the installed client, and does each put every byte back? The file is mapped, none of its code runs. usage: findperf.exe <client>
#include <windows.h>
#include <stdio.h>
#include <string>
#include "../addons/perf/tweaks.h"
#include "../addons/perf/flash.h"
typedef unsigned char B; extern "C" { void* g_f __asm__("_g_f"); B* g_s __asm__("_g_s"); }
static unsigned ask(void* f, B* s) { g_f = f; g_s = s; __asm__ volatile("pushal; movl _g_s,%%esi; call *_g_f; popal" ::: "memory", "cc"); return *(unsigned*)(s + 0x34); } // as the client calls it: the state in esi
int main(int c, char** v) {
    char* b = c > 1 ? (char*)LoadLibraryExA(v[1], 0, DONT_RESOLVE_DLL_REFERENCES) : 0; if (!b) { printf("cannot map it: %lu\n", GetLastError()); return 1; }
    auto nt = (IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew); auto& d = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_BASERELOC]; DWORD by = (DWORD)b - 0x400000, o; auto s = IMAGE_FIRST_SECTION(nt); // mapped this way its addresses are left as built, so adjust them here
    for (int i = 0; i < nt->FileHeader.NumberOfSections; i++) VirtualProtect(b + s[i].VirtualAddress, s[i].Misc.VirtualSize, PAGE_EXECUTE_READWRITE, &o);
    for (char *p = b + d.VirtualAddress, *e = p + d.Size; p < e;) { auto r = (IMAGE_BASE_RELOCATION*)p; if (!r->SizeOfBlock) break; WORD* w = (WORD*)(r + 1); for (DWORD i = 0; i < (r->SizeOfBlock - 8) / 2; i++) if (w[i] >> 12 == IMAGE_REL_BASED_HIGHLOW) *(DWORD*)(b + r->VirtualAddress + (w[i] & 0xFFF)) += by; p += r->SizeOfBlock; }
    tweak::g_client = (HMODULE)b; std::string was(b + s[0].VirtualAddress, s[0].Misc.VirtualSize); int bad = 0, seen = 0; char* text = b + s[0].VirtualAddress; auto same = [&] { return !memcmp(was.data(), text, was.size()); };
    auto ck = [&](const char* n, bool found, const char* why, auto on, auto off) { if (!found) { printf("FAIL %s: %s\n", n, why); bad = 1; return; } if (!same()) { printf("FAIL %s: looking for it changed something\n", n); bad = 1; } bool ok = on(); int k = 0; size_t first = 0; for (size_t i = 0; i < was.size(); i++) if (was[i] != text[i]) { if (!k++) first = i; } bool back = off(); if (!ok || !back || !same()) { printf("FAIL %s: on %d, off %d, bytes put back %d\n", n, ok, back, same()); bad = 1; } else printf("ok   %s: %d bytes from %08lx on, and put back\n", n, k, 0x400000 + (unsigned long)(text - b + first)); seen++; };
    for (auto& t : tweak::g_all) if (strcmp(t.name, "cores") && strcmp(t.name, "limit") && strcmp(t.name, "views") && strcmp(t.name, "calls")) { bool f = t.can(t.why, sizeof t.why); ck(t.name, f, t.why, [&] { return t.set(true); }, [&] { return t.set(false); }); } // the first two need nothing of the client, the others a device: test/finddraw.sh
    if (hash::g_calls[4].at) { // the client's own function on made-up states against ours. The states say that they are in order already, so only its arithmetic runs
        static B a[0x400], b[0x400]; srand(7); int n = 0, k = 200000; for (int r = 0; r < k; r++) { for (auto& v : a) v = (B)rand(); auto w = (DWORD*)(a + 0x1F0); w[2] = rand() % 8; w[3] = w[2] + rand() % 9; w[0] = (DWORD)(a + 0x210); w[1] = rand() % 2 ? w[0] + rand() % 64 : 0; if (rand() % 2) a[0x1C7] = 0; *(DWORD*)(a + 0x2C) = 0xC; *(DWORD*)(a + 0x30) = 0; memcpy(b, a, sizeof b); ask(hash::g_calls[0].was, a); ask((void*)hash::ours, b); n += memcmp(a, b, sizeof a) != 0; }
        printf(n ? "FAIL hash: %d of %d states differ\n" : "ok   hash: %d of %d states differ from the client's own\n", n, k); bad |= n != 0; LARGE_INTEGER t[3]; for (int i = 0; i < 2; i++) { QueryPerformanceCounter(t + i); for (int r = 0; r < 500000; r++) { *(DWORD*)(a + 0x30) = 0; a[0x60] = (B)r; ask(i ? (void*)hash::ours : hash::g_calls[0].was, a); } } QueryPerformanceCounter(t + 2); printf("     time against the client's: %.2f\n", (double)(t[2].QuadPart - t[1].QuadPart) / (t[1].QuadPart - t[0].QuadPart)); if (patch::g_in) { puts("FAIL hash: still counted as inside"); bad = 1; } }
    if (DWORD* at = tweak::renderPlace()) printf("ok   the render thread's id: %08lx\n", 0x400000 + (unsigned long)((char*)at - b)); else { puts("FAIL the render thread's id: not found"); bad = 1; }
    ck("lists", true, "", [] { return flash::start(); }, [] { return flash::stop(); }); puts(bad ? "FAIL findperf" : "PASS findperf"); return bad;
}
