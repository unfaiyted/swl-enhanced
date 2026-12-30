// Large pages, and the calls of Linux for them. Wine has no function for these, so they are made directly, which only ever happens after fits() has said yes and a second process of ours (probe) has tried it: if it goes wrong there, the game does not notice.
// `int 0x80` is how 32-bit programs ask Linux. The number is in eax: 20 who am I, 218 mincore, 219 madvise. The answer is 0 or more, or minus an error number.
#pragma once
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
namespace pages {
enum { PIECE = 2 << 20, SMALL = 4096, PARTS = PIECE / SMALL }; enum { NOMEM = -12, BUSY = -16, AGAIN = -11, INVALID = -22 }; enum { GOOD = 71, REFUSED = 72, CAUGHT = 73, BROKEN = 74 }; // the last four: what the second process ends with
__attribute__((noinline)) static int ask(int nr, unsigned a, unsigned b, unsigned c) { int r; __asm__ volatile("int $0x80" : "=a"(r) : "a"(nr), "b"(a), "c"(b), "d"(c) : "memory", "cc"); return r; }
static int me() { return ask(20, 0, 0, 0); }
static int gather(unsigned at) { return ask(219, at, PIECE, 25); } // MADV_COLLAPSE, since Linux 6.1: a copy into one large page. What other threads read and write there stays right, they wait if they come in between
static int split(unsigned at) { int r = ask(219, at + 5 * SMALL, SMALL, 2); ask(219, at + 5 * SMALL, SMALL, 0); return r; } // a hint on one small page inside (MADV_SEQUENTIAL) and taken back (MADV_NORMAL): that alone makes Linux see 512 small ones again. Content and rights stay as they are at every moment
static int here(unsigned at) { unsigned char v[PARTS]; int r = ask(218, at, PIECE, (unsigned)v), n = 0; if (r) return r; for (auto x : v) n += x & 1; return n; } // how many of the 512 are in memory
// May it be tried at all? Everything that is not known to work is a no.
static bool judge(bool wine, const char* system, const char* release, int segment, char* why, int size) {
    if (!wine) { snprintf(why, size, "only under Linux: Windows gives large pages to nobody without a special right"); return false; } if (!system || strcmp(system, "Linux")) { snprintf(why, size, "only under Linux"); return false; }
    int a = 0, b = 0; if (!release || sscanf(release, "%d.%d", &a, &b) != 2 || a < 6 || (a == 6 && b < 1)) { snprintf(why, size, "needs Linux 6.1 or newer"); return false; } if (segment != 0x23) { snprintf(why, size, "this processor mode is not known"); return false; } snprintf(why, size, "tried in a second process first, then at each loading screen"); return true;
}
static bool fits(char* why, int size) {
    HMODULE n = GetModuleHandleA("ntdll.dll"); auto host = n ? (void(__cdecl*)(const char**, const char**))GetProcAddress(n, "wine_get_host_version") : 0; const char *system = 0, *release = 0; bool wine = n && host && GetProcAddress(n, "wine_get_version"); if (wine) host(&system, &release); int cs; __asm__("movl %%cs,%0" : "=r"(cs)); return judge(wine, system, release, cs & 0xFFFF, why, size);
}
// Proton can catch calls of Linux that come from a Windows program and take them for calls of Windows. Whether it does so for this thread right now is a byte in the thread's 64-bit block, 0: it lets them through. The place is Proton's own affair (signal_x86_64.c, syscall_dispatch) and may move; then the second process finds out.
static bool open() { auto t = *(unsigned*)((char*)NtCurrentTeb() + 0xF70); if (!t) return true; MEMORY_BASIC_INFORMATION m; if (t & 0xFFF || !VirtualQuery((void*)t, &m, sizeof m) || m.State != MEM_COMMIT || *(unsigned*)(t + 0x30) != t) return false; return !*(volatile unsigned char*)(t + 0x340); } // no 64-bit block: the older Wine that is 32-bit throughout, which catches nothing
static DWORD WINAPI tryIt(void*) { // on a thread like the one in the game
    if (!open()) return CAUGHT; if (me() <= 0) return REFUSED; auto raw = (unsigned)VirtualAlloc(0, 3 * PIECE, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE); if (!raw) return REFUSED; unsigned at = (raw + PIECE - 1) & ~(PIECE - 1); auto v = (volatile unsigned*)at;
    for (unsigned i = 0; i < PIECE / 4; i++) v[i] = i * 2654435761u; if (here(at) != PARTS) return REFUSED; int r = gather(at); if (r && r != NOMEM && r != BUSY && r != AGAIN) return REFUSED; if (!r && split(at)) return REFUSED; for (unsigned i = 0; i < PIECE / 4; i++) if (v[i] != i * 2654435761u) return BROKEN; return GOOD; // no memory for it just now is no refusal
}
static int probe() { char why[96]; if (!fits(why, sizeof why)) return REFUSED; DWORD r = REFUSED; if (HANDLE t = CreateThread(0, 0, tryIt, 0, 0, 0)) { WaitForSingleObject(t, INFINITE); GetExitCodeThread(t, &r); CloseHandle(t); } return (int)r; }
}
