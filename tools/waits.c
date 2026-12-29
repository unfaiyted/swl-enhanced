// What do the game's two main threads wait in when both stand still? Reads from outside, changes nothing and stops nobody. Started by tools/waits.
// Every 10 ms it reads how long each has worked. Only when both did next to nothing for 40 ms it looks closer, until one works again: what they and all others wait in, and the way they came, as return addresses inside the client.
// Never written down: the command line, names of files outside the game, or anything else from the game's memory.
#define _GNU_SOURCE
#include <ctype.h>
#include <dirent.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/uio.h>
#include <time.h>
#include <unistd.h>
enum { TEXT = 0x401000, TEXT_END = 0x177F000, STEP = 10, STILL = 40, MOST = 400, WAYS = 24, EVENTS = 100 };
static int g_pid; static char g_dir[4096]; static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e3 + t.tv_nsec / 1e6; }
static int slurp(const char* p, char* b, int n) { int f = open(p, O_RDONLY | O_CLOEXEC); if (f < 0) { *b = 0; return 0; } int r = read(f, b, n - 1); close(f); if (r < 0) r = 0; b[r] = 0; return r; }
static int of(int tid, const char* what, char* b, int n) { char p[96]; snprintf(p, sizeof p, "/proc/%d/task/%d/%s", g_pid, tid, what); int r = slurp(p, b, n); while (r && b[r - 1] == '\n') b[--r] = 0; return r; }
static double fd_ms(int f) { char b[96]; int r = pread(f, b, sizeof b - 1, 0); if (r <= 0) return -1; b[r] = 0; return strtoull(b, 0, 10) / 1e6; } // schedstat: time worked so far
static double worked(int tid) { char b[96]; return of(tid, "schedstat", b, sizeof b) ? strtoull(b, 0, 10) / 1e6 : 0; }
static int peek(uint32_t at, void* to, int n) { struct iovec l = {to, n}, r = {(void*)(uintptr_t)at, n}; int k = process_vm_readv(g_pid, &l, 1, &r, 1, 0); return k < 0 ? 0 : k; }
static int peekAll(uint32_t at, char* to, int n) { int have = 0; while (have < n) { int page = 4096 - ((at + have) & 4095), k = peek(at + have, to + have, page < n - have ? page : n - have); if (k <= 0) break; have += k; } return have; }
static int called(uint32_t a) { unsigned char c[7]; if (a < TEXT + 7 || a >= TEXT_END || peek(a - 7, c, 7) != 7) return 0; // is there a call right before it?
    if (c[2] == 0xE8) { int32_t d; memcpy(&d, c + 3, 4); uint32_t t = a + d; return t >= TEXT && t < TEXT_END; } return (c[5] == 0xFF && (c[6] & 0x38) == 0x10) || (c[4] == 0xFF && (c[5] & 0xF8) == 0x50) || (c[1] == 0xFF && (c[2] & 0x38) == 0x10) || (c[3] == 0xFF && c[4] == 0x54); }
static const struct { uint32_t from, to; const char* what; } KNOWN[] = {{0x96B7E0, 0x96BD50, "writes RDB/le.idx, holds the lock of the local files"}, {0x96DA90, 0x96E360, "puts a downloaded file into RDB, holds the lock"}, {0x96E550, 0x96E640, "looks a file up in RDB, wants the lock"}, {0x969830, 0x969980, "looks a file up in RDB, wants the lock"},
    {0x95CAF0, 0x95D300, "talks to the file server"}, {0x94AF80, 0x94B9A0, "waits for a file"}, {0x9763F0, 0x976B00, "takes a request for a file"}, {0x94A810, 0x94AE10, "round of the file manager"}, {0xCCCD00, 0xCCCD80, "waits for the ground, 50 ms at a time"}, {0xD11080, 0xD11250, "waits for working memory"}, {0xAC71E0, 0xAC7770, "picture for a teleport"}, {0xC5FB98, 0xC5FB99, "waits for the drawing thread"}, {0xC600D9, 0xC600DA, "waits for the drawing thread"}, {0xC60874, 0xC60875, "waits for the main thread"}};
static const char* known(uint32_t a) { for (unsigned i = 0; i < sizeof KNOWN / sizeof *KNOWN; i++) if (a >= KNOWN[i].from && a < KNOWN[i].to) return KNOWN[i].what; return 0; }
// The way a waiting thread came. Wine keeps the registers of the Windows side at the end of its own stack while it is in the system; there is the Windows stack. Some of the addresses may be left from an earlier call: the first ones and those that fit together count.
static void way(int tid, char* o, int size) {
    char b[256], *p; static uint32_t own[16384], st[4096]; *o = 0; if (!of(tid, "syscall", b, sizeof b) || !(p = strrchr(b, ' '))) return; *p = 0; if (!(p = strrchr(b, ' '))) return; uint32_t sp = strtoul(p + 1, 0, 16), esp = 0;
    int n = peekAll(sp & ~3u, (char*)own, sizeof own) / 4; for (int i = 2; i + 12 < n; i++) if (own[i] == 0x002B0023 && own[i + 1] == 0x002B002B && own[i - 1] > 0x10000 && !(own[i - 1] & 3)) { esp = own[i - 1]; break; }
    if (!esp) { snprintf(o, size, " (no Windows stack found)"); return; } n = peekAll(esp, (char*)st, sizeof st) / 4; int k = 0, len = 0; const char* w = 0; for (int i = 0; i < n && k < WAYS; i++) { if (st[i] < TEXT || st[i] >= TEXT_END || !called(st[i])) continue; const char* x = known(st[i]); if (x && !w) w = x; len += snprintf(o + len, size - len, " %x", st[i]); k++; }
    if (w) snprintf(o + len, size - len, "  [%s]", w);
}
struct T { int tid; double was, at; char name[20]; }; static struct T g_t[MOST]; static int g_n;
static void all(void) { char p[64]; snprintf(p, sizeof p, "/proc/%d/task", g_pid); DIR* d = opendir(p); g_n = 0; if (!d) return; struct dirent* e; while ((e = readdir(d)) && g_n < MOST) if (isdigit(*e->d_name)) { struct T* t = g_t + g_n++; t->tid = atoi(e->d_name); of(t->tid, "comm", t->name, sizeof t->name); t->was = worked(t->tid); } closedir(d); }
static int busiest(const char* name) { double m = -1; int r = 0; for (int i = 0; i < g_n; i++) if (!strcmp(g_t[i].name, name)) { double w = worked(g_t[i].tid) - g_t[i].was; if (w > m) { m = w; r = g_t[i].tid; } } return r; }
static void line(int tid, const char* name, char* o, int size) { char st[512], wc[64], sc[256], w[600], c = '?', *p; if (of(tid, "stat", st, sizeof st) && (p = strrchr(st, ')'))) c = p[2]; of(tid, "wchan", wc, sizeof wc); of(tid, "syscall", sc, sizeof sc); sc[strcspn(sc, " ")] = 0; way(tid, w, sizeof w); snprintf(o, size, "%-15s %c %-20s call %-7s%s", name, c, wc, sc, w); }
static void files(FILE* f) { static const char* n[] = {"RDB/le.idx", "shader.cache.dx11.local3"}; for (int i = 0; i < 2; i++) { char p[4200]; struct stat s; struct timespec t; snprintf(p, sizeof p, "%s/%s", g_dir, n[i]); clock_gettime(CLOCK_REALTIME, &t); if (!stat(p, &s)) fprintf(f, "    %s was last written %.1f s ago\n", n[i], t.tv_sec - s.st_mtim.tv_sec + (t.tv_nsec - s.st_mtim.tv_nsec) / 1e9); } }
int main(int c, char** v) { // waits <pid> <seconds> <game folder>
    if (c < 4) return 2; g_pid = atoi(v[1]); double secs = atof(v[2]); if (secs > 300) secs = 300; snprintf(g_dir, sizeof g_dir, "%s", v[3]); setvbuf(stdout, 0, _IOLBF, 0); all(); usleep(700000); int main_ = busiest("Main Thread"), draw = busiest("Cheetah - Rende"); if (!main_ || !draw) { puts("the two threads were not found: is a character in the world?"); return 1; }
    char p[96]; int f[2]; for (int i = 0; i < 2; i++) { snprintf(p, sizeof p, "/proc/%d/task/%d/schedstat", g_pid, i ? draw : main_); f[i] = open(p, O_RDONLY | O_CLOEXEC); if (f[i] < 0) return 1; }
    enum { RING = STILL / STEP + 1 }; double ring[RING][3] = {{0}}, from = now(), longest = 0; int n = 0, events = 0; { char w[600]; line(main_, "main", w, sizeof w); struct timespec t; clock_gettime(CLOCK_REALTIME, &t); printf("watching for %.0f s, from %.8s\n", secs, ctime(&t.tv_sec) + 11); if (getenv("WAITS_TRY")) { puts(w); line(draw, "drawing", w, sizeof w); puts(w); } }
    while (now() - from < secs * 1e3 && events < EVENTS) {
        double t = now(), a = fd_ms(f[0]), b = fd_ms(f[1]); if (a < 0 || b < 0) { puts("the game has ended"); break; } double* r = ring[n++ % RING]; r[0] = t; r[1] = a; r[2] = b; double* o = ring[n % RING];
        if (n > RING && t - o[0] >= STILL && t - o[0] < 4 * STILL && a - o[1] < (t - o[0]) * .1 && b - o[2] < (t - o[0]) * .1) {
            events++; double begin = o[0], a0 = o[1], b0 = o[2]; time_t w = time(0); printf("\n%.8s both stand still\n", ctime(&w) + 11); all(); double look = t, la = a, lb = b; char last[2][900] = {{0}}, l[900]; int first = 1;
            for (;;) { for (int i = 0; i < 2; i++) { line(i ? draw : main_, i ? "drawing" : "main", l, sizeof l); if (strcmp(l, last[i])) { printf("  +%4.0f ms  %s\n", now() - begin, l); strcpy(last[i], l); } }
                if (first) for (int i = 0; i < g_n; i++) { char s[600]; if (g_t[i].tid == main_ || g_t[i].tid == draw) continue; way(g_t[i].tid, s, sizeof s); char st[512], *z; int d = of(g_t[i].tid, "stat", st, sizeof st) && (z = strrchr(st, ')')) && z[2] != 'S'; if (d || strchr(s, '[')) { line(g_t[i].tid, g_t[i].name, l, sizeof l); printf("  others     %s\n", l); } } first = 0;
                usleep(STEP * 1000); t = now(); a = fd_ms(f[0]); b = fd_ms(f[1]); if (a < 0) break; if (t - look >= 20) { if (a - la > (t - look) * .4 || b - lb > (t - look) * .4 || t - begin > 5000) break; look = t; la = a; lb = b; } }
            double ms = look - begin; if (ms > longest) longest = ms; printf("  about %.0f ms; worked meanwhile: main %.1f ms, drawing %.1f ms", ms, a - a0, b - b0); for (int i = 0; i < g_n; i++) g_t[i].at = g_t[i].tid == main_ || g_t[i].tid == draw ? 0 : worked(g_t[i].tid) - g_t[i].was;
            for (int k = 0; k < 6; k++) { int m = 0; for (int i = 1; i < g_n; i++) if (g_t[i].at > g_t[m].at) m = i; if (g_t[m].at < 2) break; printf(", %s %.0f ms", g_t[m].name, g_t[m].at); g_t[m].at = 0; } puts(""); files(stdout); n = 0; }
        usleep(STEP * 1000); }
    struct timespec u; clock_gettime(CLOCK_PROCESS_CPUTIME_ID, &u); double all_ = (now() - from) / 1e3; printf("\nended after %.0f s: %d times, longest %.0f ms. The watching itself took %.2f%% of a processor\n", all_, events, longest, (u.tv_sec + u.tv_nsec / 1e9) / all_ * 100); return 0;
}
