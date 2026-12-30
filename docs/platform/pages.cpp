#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static double now() { LARGE_INTEGER t, f; QueryPerformanceCounter(&t); QueryPerformanceFrequency(&f); return t.QuadPart * 1e3 / f.QuadPart; }
static char buf[8 << 20];
static int sys(int nr, int a, int b, int c) { int r; __asm__ volatile("int $0x80" : "=a"(r) : "a"(nr), "b"(a), "c"(b), "d"(c) : "memory", "cc"); return r; }
static void huge(const char* what, char* lo, char* hi, double ms) { // sums over the areas that lie in [lo,hi)
    char path[60]; sprintf(path, "Z:\\proc\\%d\\smaps", sys(20, 0, 0, 0)); HANDLE h = CreateFileA(path, GENERIC_READ, 7, 0, OPEN_EXISTING, 0, 0); DWORD n, all = 0; while (ReadFile(h, buf + all, sizeof buf - 1 - all, &n, 0) && n) all += n; CloseHandle(h); buf[all] = 0;
    unsigned long long a = 0, b = 0; int in = 0, areas = 0; long rss = 0, big = 0, sw = 0; for (char* l = strtok(buf, "\n"); l; l = strtok(0, "\n")) { unsigned long long x, y; char p[8]; long v; if (sscanf(l, "%llx-%llx %4s", &x, &y, p) == 3) { a = x; b = y; in = a < (unsigned)hi && b > (unsigned)lo; areas += in; } else if (in && sscanf(l, "Rss: %ld", &v) == 1) rss += v; else if (in && sscanf(l, "AnonHugePages: %ld", &v) == 1) big += v; else if (in && sscanf(l, "Swap: %ld", &v) == 1) sw += v; }
    printf("%-44s %3d areas of Linux, resident %6.1f MB, large %6.1f MB, %.1f ms\n", what, areas, rss / 1024., big / 1024., ms); fflush(stdout);
}
static int sys_(int nr, int a, int b, int c) { int r; __asm__ volatile("int $0x80" : "=a"(r) : "a"(nr), "b"(a), "c"(b), "d"(c) : "memory", "cc"); return r; }
int main() {
    const int M = 1 << 20; static char* q[4096]; double t; char *lo, *hi; SYSTEM_INFO si; GetSystemInfo(&si);
    auto run = [&](const char* what, int step, int total, int mode) { int n = total / step; lo = (char*)-1; hi = 0; t = now(); char* base = 0; if (mode == 2) base = (char*)VirtualAlloc(0, total, MEM_RESERVE, PAGE_READWRITE);
        for (int i = 0; i < n; i++) { char* p; if (mode == 2) p = (char*)VirtualAlloc(base + i * step, step, MEM_COMMIT, PAGE_READWRITE); else if (mode == 1) { p = 0; for (int k = 0; k < 9 && !p; k++) { char* r = (char*)VirtualAlloc(0, step + 2 * M, MEM_RESERVE, PAGE_NOACCESS); VirtualFree(r, 0, MEM_RELEASE); p = (char*)VirtualAlloc((void*)(((unsigned)r + 2 * M - 1) & ~(2 * M - 1)), step, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE); } } else p = (char*)VirtualAlloc(0, step, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE);
            if (!p) { printf("no memory\n"); return; } q[i] = p; for (int k = 0; k < step; k += 4096) p[k] = 1; if (p < lo) lo = p; if (p + step > hi) hi = p + step; } t = now() - t; huge(what, lo, hi, t); };
    auto drop = [&](int n, bool one) { if (one) VirtualFree(q[0], 0, MEM_RELEASE); else for (int i = 0; i < n; i++) VirtualFree(q[i], 0, MEM_RELEASE); };
    run("warm-up: 64 KB steps", 65536, 32 * M, 0); drop(512, 0);
    run("2 MB steps, anywhere", 2 * M, 64 * M, 0); drop(32, 0);
    run("2 MB steps, at multiples of 2 MB", 2 * M, 64 * M, 1); drop(32, 0);
    run("16 MB steps, anywhere", 16 * M, 64 * M, 0); drop(4, 0);
    run("64 MB set aside, committed by 64 KB", 65536, 64 * M, 2); drop(1024, 1);
    run("64 KB steps (as the client)", 65536, 64 * M, 0);
    char* a = (char*)(((unsigned)lo + 2 * M - 1) & ~(2 * M - 1)); int len = ((unsigned)hi & ~(2 * M - 1)) - (unsigned)a; char* teb = (char*)NtCurrentTeb(); unsigned teb64 = *(unsigned*)(teb + 0xf70); unsigned char* sel = teb64 ? (unsigned char*)teb64 + 0x340 : 0; 
    printf("64-bit TEB %s, dispatch byte %d\n", teb64 ? "found" : "none", sel ? *sel : -1); fflush(stdout); unsigned char was = sel ? *sel : 0; if (sel) *sel = 0;
    double worst = 0; int r = 0, bad = 0; t = now(); for (int o = 0; o < len; o += 2 * M) { double u = now(); r = sys(219, (int)(a + o), 2 * M, 25); u = now() - u; if (u > worst) worst = u; if (r) { bad++; printf("  piece %d refused: %d\n", o / (2 * M), r); } } t = now() - t; if (sel) *sel = was;
    printf("MADV_COLLAPSE: %d pieces, %d refused (last answer %d), longest %.2f ms\n", len / (2 * M), bad, r, worst); huge("64 KB steps after gathering", lo, hi, t); int good = 1; for (int i = 0; i < 1024; i++) if (q[i][4096] != 1) good = 0; printf("content %s\n", good ? "kept" : "LOST");
    t = now(); int ok = VirtualLock(a, len); printf("VirtualLock %d MB: %d, error %lu\n", len / M, ok, GetLastError()); if (ok) VirtualUnlock(a, len);
    typedef struct { void* p; SIZE_T n; } R; auto pf = (BOOL(WINAPI*)(HANDLE, ULONG_PTR, R*, ULONG))GetProcAddress(GetModuleHandleA("kernel32.dll"), "PrefetchVirtualMemory"); R x = {a, (SIZE_T)len}; printf("PrefetchVirtualMemory: %d\n", pf ? pf(GetCurrentProcess(), 1, &x, 0) : -1);
    void* l = VirtualAlloc(0, 2 * M, MEM_RESERVE | MEM_COMMIT | MEM_LARGE_PAGES, PAGE_READWRITE); printf("MEM_LARGE_PAGES: %p error %lu, GetLargePageMinimum %lu\n", l, l ? 0 : GetLastError(), (unsigned long)GetLargePageMinimum());
}
