#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <vector>
#include <algorithm>
static double F; static double now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart * 1e3 / F; }
static int sys(int nr, int a, int b, int c) { int r; __asm__ volatile("int $0x80" : "=a"(r) : "a"(nr), "b"(a), "c"(b), "d"(c) : "memory", "cc"); return r; }
enum { M = 1 << 20, P = 2 << 20 };
static char *lo, *hi; static char* volatile g_at; static volatile LONG stop, go; static std::vector<char*> q;
static long large(double* ms = 0) { double t = now(); char p[60], b[4096]; sprintf(p, "Z:\\proc\\%d\\smaps_rollup", sys(20, 0, 0, 0)); HANDLE h = CreateFileA(p, GENERIC_READ, 7, 0, OPEN_EXISTING, 0, 0); DWORD n = 0; if (h == INVALID_HANDLE_VALUE) return -1; ReadFile(h, b, 4095, &n, 0); CloseHandle(h); b[n] = 0; char* l = strstr(b, "AnonHugePages:"); if (ms) *ms = now() - t; return l ? atol(l + 14) / 1024 : -1; }
static void grow(int mb) { lo = (char*)-1; hi = 0; q.clear(); for (int i = 0; i < mb * 16; i++) { char* p = (char*)VirtualAlloc(0, 65536, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE); for (int k = 0; k < 65536; k += 4096) p[k] = 1; q.push_back(p); lo = std::min(lo, p); hi = std::max(hi, p + 65536); } }
static std::vector<char*> pieces() { std::vector<char*> v; std::sort(q.begin(), q.end()); size_t i = 0; while (i < q.size()) { size_t j = i; while (j + 1 < q.size() && q[j + 1] == q[j] + 65536) j++; for (char* p = (char*)(((unsigned)q[i] + P - 1) & ~(P - 1)); p + P <= q[j] + 65536; p += P) v.push_back(p); i = j + 1; } return v; }
struct W { const char* name; int kind; double most = 0, sum = 0; int n = 0, slow = 0; };
static DWORD WINAPI work(void* a) { auto& w = *(W*)a; unsigned x = 12345 + w.kind; size_t f = 0; char* fresh = 0; 
    while (!stop) { x ^= x << 13; x ^= x >> 17; x ^= x << 5; if (!go) { Sleep(0); continue; } double t = now();
        if (w.kind == 0) *(volatile char*)(q[x % q.size()] + (x >> 20 & 15) * 4096) += 0; // anywhere in the heap
        else if (w.kind == 1) { char* p = g_at; if (p) *(volatile char*)(p + (x & 511) * 4096) += 0; } // in the piece being gathered
        else if (w.kind == 2) { if (!fresh || f == 1024) { if (fresh) VirtualFree(fresh, 0, MEM_RELEASE); fresh = (char*)VirtualAlloc(0, 4 * M, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE); f = 0; t = now(); } fresh[f++ * 4096] = 1; } // a page never touched
        else { char* p = (char*)VirtualAlloc(0, 65536, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE); p[0] = 1; VirtualFree(p, 0, MEM_RELEASE); }
        t = now() - t; w.n++; w.sum += t; w.most = std::max(w.most, t); w.slow += t > .3; if (w.kind >= 2) for (int i = 0; i < 2000; i++) __asm__ volatile("pause"); } return 0; }
int main() { LARGE_INTEGER f; QueryPerformanceFrequency(&f); F = f.QuadPart; char* teb = (char*)NtCurrentTeb(); unsigned t64 = *(unsigned*)(teb + 0xf70); printf("teb64 %s, byte %d\n", t64 && *(unsigned*)((char*)t64 + 0x30) == t64 ? "right" : "wrong", t64 ? *(unsigned char*)(t64 + 0x340) : -1);
    W w[4] = {{"touches the heap anywhere", 0}, {"touches the piece itself", 1}, {"touches new pages", 2}, {"VirtualAlloc and Free of 64 KB", 3}}; grow(128); auto v = pieces(); HANDLE t[4]; for (int i = 0; i < 4; i++) t[i] = CreateThread(0, 0, work, &w[i], 0, 0);
    for (int round = 0; round < 3; round++) { for (auto& x : w) x.most = x.sum = x.n = x.slow = 0; std::vector<double> d; int bad = 0; long was = large(); go = 1; double t0 = now(); if (round == 1 || round == 2) for (char* p : v) { g_at = p; double a = now(); if (sys(219, (int)p, P, 25)) bad++; d.push_back(now() - a); Sleep(5); } else { g_at = v[0]; Sleep(700); } go = 0; double all = now() - t0; Sleep(20); g_at = 0; std::sort(d.begin(), d.end());
        printf("%s: %.0f ms, large %ld -> %ld MB", round == 0 ? "nothing gathered" : round == 1 ? "gathering" : "asked again, all large already", all, was, large()); if (d.size()) printf(", %d pieces, %d refused, a call middle %.3f longest %.3f ms", (int)d.size(), bad, d[d.size() / 2], d.back()); printf("\n"); for (auto& x : w) printf("    %-32s longest %.3f ms, over 0.3 ms %d of %d\n", x.name, x.most, x.slow, x.n); fflush(stdout); }
    stop = 1; WaitForMultipleObjects(4, t, TRUE, INFINITE); double ms; long a = large(&ms); printf("reading the sum: %.2f ms\n", ms);
    char* p = v[1]; DWORD o; int r1 = sys(219, (int)(p + 4096 * 5), 4096, 2), r2 = sys(219, (int)(p + 4096 * 5), 4096, 0); printf("one page MADV_SEQUENTIAL and back (%d %d): %ld -> %ld MB, ", r1, r2, a, large()); a = large(); p = v[2]; VirtualProtect(p + 4096 * 5, 4096, PAGE_EXECUTE_READWRITE, &o); VirtualProtect(p + 4096 * 5, 4096, o, &o); printf("one page made executable and back: %ld -> %ld MB\n", a, large());
    double s = now(); int k = 0; for (char* x : v) { k += !sys(219, (int)(x + 4096 * 5), 4096, 2); sys(219, (int)(x + 4096 * 5), 4096, 0); } printf("all %d split in %.2f ms: %ld MB; ", k, now() - s, large()); s = now(); k = 0; for (char* x : v) k += !sys(219, (int)x, P, 25); printf("%d gathered again in %.2f ms: %ld MB\n", k, now() - s, large());
    a = large(); char* one = v[3]; bool own = false; for (char* x : q) if (x == one + 65536 * 3) { own = VirtualFree(x, 0, MEM_RELEASE); break; } printf("64 KB inside a large page given back (%d): %ld -> %ld MB, neighbour %d; gathering it again: %d\n", own, a, large(), one[65536 * 4], sys(219, (int)one, P, 25)); unsigned char m[512]; int r = sys(218, (int)v[4], P, (int)m), in = 0; for (auto c : m) in += c & 1; printf("mincore %d: %d of 512; uname-like call getpid %d\n", r, in, sys(20, 0, 0, 0)); }
