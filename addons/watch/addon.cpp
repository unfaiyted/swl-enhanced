// Writes watch.log beside this file: memory, frame rate, slow frames, what our UI does, and how many errors the game reports.
// Chat text and typed words are never copied, except a note given to /watch itself.
#include <windows.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "addon.h"

static const AddonHost* g_host; static HANDLE g_end, g_thread; static int X, Y, Every, Slow; static volatile bool Show; static char g_path[MAX_PATH + 32], g_old[MAX_PATH + 32], g_client[MAX_PATH + 32];
static SRWLOCK g_lock = SRWLOCK_INIT;
static volatile LONG g_frames, g_worst, g_free, g_gap, g_slowMs, g_fps; static volatile bool g_ask;
static int num(const char* key, const char* otherwise) { char b[16]; g_host->setting(g_host, key, otherwise, b, sizeof b); return atoi(b); }

static void line(const char* f, ...) { // any thread
    char b[700]; SYSTEMTIME t; GetLocalTime(&t); int n = snprintf(b, sizeof b, "%02d-%02d %02d:%02d:%02d.%03d ", t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond, t.wMilliseconds);
    va_list a; va_start(a, f); int m = vsnprintf(b + n, sizeof b - n - 2, f, a); va_end(a); n = m < 0 ? n : m > (int)sizeof b - n - 3 ? (int)sizeof b - 3 : n + m; b[n++] = '\r'; b[n++] = '\n';
    AcquireSRWLockExclusive(&g_lock);
    HANDLE h = CreateFileA(g_path, FILE_APPEND_DATA, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_ALWAYS, 0, 0);
    if (h != INVALID_HANDLE_VALUE) { DWORD w, size = GetFileSize(h, 0); WriteFile(h, b, n, &w, 0); CloseHandle(h); if (size != INVALID_FILE_SIZE && size > 3 << 20) MoveFileExA(g_path, g_old, MOVEFILE_REPLACE_EXISTING); }
    ReleaseSRWLockExclusive(&g_lock);
}
// The game is a 32-bit program: 4 GB of addresses is all it can use, however much memory the computer has. It ends when no large enough gap is left.
// Wine reports open space above 2 GB as reserved. Whether it is open shows when a piece of it can be reserved; it is given back at once.
static const DWORD PIECE = 16 << 20;
static bool usable(ULONGLONG p) { void* v = VirtualAlloc((void*)(ULONG_PTR)p, PIECE, MEM_RESERVE, PAGE_NOACCESS); if (v) VirtualFree(v, 0, MEM_RELEASE); return v != 0; }
static void measure() {
    ULONGLONG used = 0, held = 0, open = 0, gap = 0, image = 0, mapped = 0, heap = 0; unsigned areas = 0; LARGE_INTEGER f, a, b; QueryPerformanceFrequency(&f); QueryPerformanceCounter(&a);
    MEMORY_BASIC_INFORMATION m; ULONGLONG run = 0;
    for (ULONGLONG p = 0; p < 0x100000000ull && VirtualQuery((void*)(ULONG_PTR)p, &m, sizeof m) && m.RegionSize; p = (ULONGLONG)(ULONG_PTR)m.BaseAddress + m.RegionSize) {
        areas++; if (m.State == MEM_FREE) { open += m.RegionSize; run += m.RegionSize; if (run > gap) gap = run; continue; }
        if (m.State == MEM_RESERVE) { ULONGLONG q = (ULONGLONG)(ULONG_PTR)m.BaseAddress, end = q + m.RegionSize; for (; q < end; q += PIECE) { ULONGLONG k = end - q < PIECE ? end - q : PIECE; if (k == PIECE && usable(q)) { open += k; run += k; if (run > gap) gap = run; } else { held += k; run = 0; } } continue; }
        run = 0; { used += m.RegionSize; (m.Type == MEM_IMAGE ? image : m.Type == MEM_MAPPED ? mapped : heap) += m.RegionSize; }
    }
    QueryPerformanceCounter(&b); auto mb = [](ULONGLONG v) { return (unsigned)(v >> 20); }; g_free = mb(open); g_gap = mb(gap);
    char zone[128] = ""; g_host->data(g_host, "zone", zone, sizeof zone);
    line("memory: %u MB free (largest gap %u), %u in use (data %u, shared or graphics %u, programs %u), %u set aside, %u areas, measured in %d ms, zone %s", mb(open), mb(gap), mb(used), mb(heap), mb(mapped), mb(image), mb(held), areas, (int)((b.QuadPart - a.QuadPart) * 1000 / f.QuadPart), zone);
}
struct Kind { char name[40]; int count; }; static Kind g_kinds[24]; static int g_kindCount, g_errors;
static void read(char* s) { // one line of the game's log: "[time] [ID:n] LEVEL: Module - text"
    char* p = strstr(s, "] [ID:"); if (!p || !(p = strstr(p + 6, "] "))) return; p += 2; char* t = strstr(p, " - "); if (!t) return;
    if (!strncmp(p, "WARNING: Scaleform.SwlPad", 25)) { t += 3; if (strncmp(t, "command ", 8) && strncmp(t, "data ", 5) && strncmp(t, "chat: ", 6) && strncmp(t, "type ", 5)) line("ui: %.500s", t); return; }
    bool scale = strstr(p, "Scaleform") && strstr(p, "Scaleform") < t; if (scale && strstr(p, "ERROR")) line("game ui: %.300s", p); // mistakes in Flash code, maybe ours
    char* e = strstr(p, "ERROR: "); if (!e || e > t) return; e += 7; int n = (int)(t - e); if (n > 39) n = 39; g_errors++;
    int i = 0; while (i < g_kindCount && (strncmp(g_kinds[i].name, e, n) || g_kinds[i].name[n])) i++; if (i == 24) return; if (i == g_kindCount) { g_kindCount++; memcpy(g_kinds[i].name, e, n); g_kinds[i].name[n] = 0; g_kinds[i].count = 0; } g_kinds[i].count++;
}
static void follow(LONGLONG& at, char* part, int& have) { // whole lines only; an overlong one is dropped
    HANDLE h = CreateFileA(g_client, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) return;
    LARGE_INTEGER z; if (GetFileSizeEx(h, &z)) { if (at < 0) at = z.QuadPart; if (z.QuadPart < at) { at = 0; have = 0; } LARGE_INTEGER to; to.QuadPart = at; SetFilePointerEx(h, to, 0, FILE_BEGIN); static char b[16384]; DWORD got = 0; int rounds = 0;
        while (rounds++ < 32 && ReadFile(h, b, sizeof b, &got, 0) && got) { at += got; for (DWORD i = 0; i < got; i++) if (b[i] == '\n') { if (have > 0) { part[have] = 0; if (part[have - 1] == '\r') part[have - 1] = 0; read(part); } have = 0; } else if (have >= 0) { if (have < 2046) part[have++] = b[i]; else have = -1; } } }
    CloseHandle(h);
}
static DWORD WINAPI run(void*) {
    LONGLONG at = -1; static char part[2048]; int have = 0; DWORD last = GetTickCount(); bool low = false; line("---- watching, process %lu", GetCurrentProcessId()); follow(at, part, have); measure();
    while (WaitForSingleObject(g_end, 250) == WAIT_TIMEOUT) {
        follow(at, part, have); if (LONG s = InterlockedExchange(&g_slowMs, 0)) line("slow frame: %ld ms", s);
        DWORD now = GetTickCount(), gone = now - last; if (gone < (DWORD)Every * 1000 && !g_ask) continue;
        last = now; LONG n = InterlockedExchange(&g_frames, 0), w = InterlockedExchange(&g_worst, 0); if (gone >= 1000) g_fps = (LONG)(n * 1000ll / gone); line("frames: %ld per second, slowest %ld ms", (long)g_fps, w); measure();
        if (g_errors) { char b[600]; int k = snprintf(b, sizeof b, "game errors: %d", g_errors); for (int i = 0; i < g_kindCount && k < 540; i++) k += snprintf(b + k, sizeof b - k, ", %s %d", g_kinds[i].name, g_kinds[i].count); line("%s", b); g_errors = g_kindCount = 0; }
        if (g_ask) { g_ask = false; char b[160]; snprintf(b, sizeof b, "Watch: %ld frames per second, %ld MB of the game's 4096 still free, largest gap %ld MB. Written to the log.", (long)g_fps, (long)g_free, (long)g_gap); g_host->print(g_host, b); }
        // While a zone loads it is short for a moment and recovers, so only what lasts for three counts is said. And only what is known: a zone seen for the first time took up to 420 MB (2026-12-29)
        static int lasts; lasts = g_free < 300 || g_gap < 64 ? lasts + 1 : 0; bool tight = lasts >= 3; if (tight && !low) { line("LOW MEMORY"); char b[240]; snprintf(b, sizeof b, "Watch: %ld MB of memory are free for the game. You can go on here. Before you travel to a zone you have not been to since the start, a restart would be safer.", (long)g_free); g_host->print(g_host, b); } low = tight;
    }
    line("---- stopped"); return 0;
}
static void frame(const AddonCanvas* c) {
    static LARGE_INTEGER f, was; LARGE_INTEGER now; if (!f.QuadPart) QueryPerformanceFrequency(&f); QueryPerformanceCounter(&now); LONG ms = was.QuadPart ? (LONG)((now.QuadPart - was.QuadPart) * 1000 / f.QuadPart) : 0; was = now;
    InterlockedIncrement(&g_frames); if (ms > g_worst) g_worst = ms; if (ms >= Slow && ms > g_slowMs) g_slowMs = ms; if (!Show) return;
    char b[96]; c->panel(c, (float)X, (float)Y, 230, 44); c->box(c, 0, 0, 230, 44, 8, 0x90101318); snprintf(b, sizeof b, "%ld MB free, gap %ld MB", (long)g_free, (long)g_gap); c->text(c, 10, 5, 14, g_free < 350 || g_gap < 64 ? 0xffff7a70 : 0xffe6edf7, b, 0);
    snprintf(b, sizeof b, "%ld fps, slowest %ld ms", (long)g_fps, (long)g_worst); c->text(c, 10, 23, 13, 0xff9fb2cc, b, 0);
}
static void command(const char* words) { // "/watch" measures now, "/watch show" the display, anything else is a note in the log
    if (!*words) g_ask = true; else if (!_stricmp(words, "show")) Show = !Show; else { line("NOTE: %.400s", words); g_host->print(g_host, "Noted in the debug log."); g_ask = true; }
}
static bool stop() { SetEvent(g_end); bool ok = WaitForSingleObject(g_thread, 5000) == WAIT_OBJECT_0; if (ok) { CloseHandle(g_thread); CloseHandle(g_end); } return ok; }
static const Addon g_addon = {ADDON_ABI, "Watch", frame, stop};
SWLPAD_ADDON {
    g_host = host; Show = num("Show", "0") != 0; X = num("X", "12"); Y = num("Y", "220"); Every = num("Every", "30"); if (Every < 10) Every = 10; if (Every > 300) Every = 300; Slow = num("Slow", "200"); if (Slow < 20) Slow = 20;
    snprintf(g_path, sizeof g_path, "%swatch.log", host->dir); snprintf(g_old, sizeof g_old, "%swatch.old.log", host->dir);
    DWORD n = GetModuleFileNameA(0, g_client, MAX_PATH); while (n && g_client[n - 1] != '\\') n--; snprintf(g_client + n, sizeof g_client - n, "ClientLog.txt");
    g_end = CreateEventA(0, TRUE, FALSE, 0); g_thread = g_end ? CreateThread(0, 0, run, 0, 0, 0) : 0; if (!g_thread) return 0;
    host->command(host, "watch", "debug log: measure now; /watch show, or /watch and a note", command); return &g_addon;
}
