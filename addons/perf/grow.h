// More columns for perf.csv, from the client's own statistics: it counts 29 numbers and 51 times in every frame, keeps the last 300 frames of each, and shows them to nobody. We only read them.
// With them one long recording tells what goes with a falling frame rate (more to draw, more figures, more memory of the graphics card, other programs, a slower processor) and what makes single frames long.
#pragma once
#include "stutter.h"
namespace grow {
static const char HEAD[] = ",draws,states,tris,objects,figures,dynels,meshes,shaders,tex_mb,buffers_mb,targets,c_main_ms,c_render_ms,c_sync_ms,c_jobs_ms,c_flash_ms,c_step_ms,c_particles_ms,c_load_ms,long,long_lost_ms,by_load,by_main,by_render,by_flash,by_jobs,by_shader,by_wait,worst_ms,worst_by,worst_main,worst_render,worst_load,others_cores,calc_us,store_mb";
// meshes, shaders, c_load_ms and everything after "long" but the last three: sums since the last line. The others are means of a frame. others_cores: how many processors the rest of the computer keeps busy. calc_us: time for always the same small calculation. store_mb: files the client keeps though nothing uses them
enum { SIZE = 300, COLUMNS = 19 };
struct Column { const char* name; bool real, sum; float by; }; // real: from the table of times. by: turns it into our unit
static const Column COLS[COLUMNS] = {{"DrawCalls", true, false, 1}, {"State Changes", true, false, 1}, {"Triangles per Frame", true, false, 1}, {"World Render Objects", false, false, 1}, {"Characters", false, false, 1}, {"SimpleDynels", false, false, 1}, {"Streamed Meshes", false, true, 1}, {"Shader Compilations", false, true, 1}, {"Used Texture Size", false, false, 1 / 1024.f},
    {"Used Vertex Buffer", false, false, 1 / 1024.f}, {"RT Pool Allocated VRAM", true, false, 1}, {"Main thread time", true, false, 1}, {"Render thread time", true, false, 1}, {"Thread Sync Time", true, false, 1}, {"Thread Job Wait", true, false, 1}, {"Scaleform Time", true, false, 1}, {"Step Time", true, false, 1}, {"Step Particles Time", true, false, 1}, {"Sync Loads Time", true, true, 1}};
static const volatile LONG *g_now, *g_cols[COLUMNS], *g_total; static HANDLE g_thread; static CRITICAL_SECTION g_lock; static bool g_ready; static int g_last; static stutter::Frame g_old[2];
static struct Sum { double col[COLUMNS] = {}, lost = 0; int n = 0, late = 0, by[stutter::CAUSES] = {}; stutter::Frame worst; } g_sum; static ULONGLONG g_busy, g_own; static DWORD g_at;
static bool find() { // the tables and the number of the frame, all from the one function that closes a frame
    using namespace patch; HMODULE m = tweak::client(); U8* p = only(m, "33 C9 8B 45 08 8B 30 8B 81 ?? ?? ?? ?? 8B 58 04 01 58 08 8D 50 04 33 DB 87 1A 83 C1 04 89 5C B0 0C 83 F9 74 72 DC EB 07 8D A4 24 00 00 00 00 8B B7 ?? ?? ?? ?? 8B 4D 08 8B 11 8D 9E CC 04 00 00 53 89 55 F8 FF 15");
    U8* c = only(m, "75 0C 09 3D ?? ?? ?? ?? 89 1D ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? F6 05"); U8* f = c ? target(c + 19) : 0; if (!p || !f || p < f || p > f + 0x400) return false;
    auto now = *(LONG**)(c + 10); if (*(LONG**)(c + 15) != now || !inside(now)) return false; auto ints = *(char***)(p + 9), reals = *(char***)(p + 49); if (!inside(ints, 0x74) || !inside(reals, 0xCC)) return false;
    auto look = [&](const char* name, bool real) { char** t = real ? reals : ints; for (int i = 0, n = real ? 0xCC / 4 : 0x74 / 4; i < n; i++) if (char* o = t[i]; inside(o, 12 + SIZE * 4)) if (char* s = *(char**)o; inside(s, 32) && !strcmp(s, name)) return (const volatile LONG*)(o + 12); return (const volatile LONG*)0; };
    for (int i = 0; i < COLUMNS; i++) g_cols[i] = look(COLS[i].name, COLS[i].real); g_total = look("Total Time", true); g_now = now; return g_total != 0;
}
static float value(int c, int i) { if (!g_cols[c]) return 0; LONG v = g_cols[c][i]; if (!COLS[c].real) return (float)v; float f; memcpy(&f, &v, 4); return f > -1e9f && f < 1e9f ? f : 0; }
static stutter::Frame frame(int i) { stutter::Frame f; LONG t = g_total[i]; memcpy(&f.total, &t, 4); if (!(f.total >= 0 && f.total < 1e6f)) f.total = 0; f.main = value(11, i); f.render = value(12, i); f.jobs = value(14, i); f.flash = value(15, i); f.load = value(18, i); f.shaders = (int)value(7, i); return f; }
static void poll() { // far more often than the ring runs around
    int now = *g_now; if (now < 0 || now >= SIZE) return; int n = stutter::fresh(g_last, now, SIZE); if (!n) return; std::vector<float> all; for (int i = 0; i < SIZE; i++) if (float t = frame(i).total) all.push_back(t); float usual = stutter::usual(all); EnterCriticalSection(&g_lock);
    for (; n--; g_last = (g_last + 1) % SIZE) { g_sum.n++; for (int c = 0; c < COLUMNS; c++) g_sum.col[c] += value(c, g_last); stutter::Frame f = frame(g_last); // judged is the one before it, as its neighbour is known only now
        if (stutter::isLong(g_old[1].total, usual)) { stutter::Frame w = stutter::around(g_old[0], g_old[1], f); g_sum.late++; g_sum.lost += w.total - usual; g_sum.by[stutter::cause(w)]++; if (w.total > g_sum.worst.total) g_sum.worst = w; } g_old[0] = g_old[1]; g_old[1] = f; }
    LeaveCriticalSection(&g_lock);
}
static DWORD WINAPI run(void* end) { while (WaitForSingleObject((HANDLE)end, 250) == WAIT_TIMEOUT) poll(); return 0; }
static bool start(HANDLE end) { if (!find()) return false; int now = *g_now; g_last = now < 0 || now >= SIZE ? 0 : now; InitializeCriticalSection(&g_lock); g_ready = true; g_thread = CreateThread(0, 0, run, end, 0, 0); return g_thread != 0; }
static ULONGLONG when(FILETIME f) { return ((ULONGLONG)f.dwHighDateTime << 32) | f.dwLowDateTime; }
static double others() { // processors kept busy by everything but the game, since the last call
    FILETIME a, b, idle, k, u; DWORD t = GetTickCount(); double r = 0; if (!GetSystemTimes(&idle, &k, &u)) return 0; ULONGLONG busy = when(k) + when(u) - when(idle); if (!GetProcessTimes(GetCurrentProcess(), &a, &b, &k, &u)) return 0; ULONGLONG own = when(k) + when(u);
    if (g_at && t != g_at) r = ((double)(LONGLONG)(busy - g_busy) - (double)(LONGLONG)(own - g_own)) / 1e4 / (t - g_at); g_busy = busy; g_own = own; g_at = t; return r > 0 ? r : 0;
}
static double calc() { double best = 1e9; LARGE_INTEGER f, a, b; QueryPerformanceFrequency(&f); volatile unsigned x = 1; for (int r = 0; r < 5; r++) { QueryPerformanceCounter(&a); for (int i = 0; i < 20000; i++) x = x * 1664525u + 1013904223u; QueryPerformanceCounter(&b); best = std::min(best, (b.QuadPart - a.QuadPart) * 1e6 / f.QuadPart); } return best; }
static int line(char* o, int size) {
    Sum s; if (g_ready) { EnterCriticalSection(&g_lock); s = g_sum; g_sum = Sum(); LeaveCriticalSection(&g_lock); } int n = 0; auto add = [&](const char* f, auto v) { if (n < size) n += snprintf(o + n, size - n, f, v); };
    for (int c = 0; c < COLUMNS; c++) if (!g_cols[c] || !s.n) add("%s", ","); else { double v = s.col[c] * COLS[c].by / (COLS[c].sum ? 1 : s.n); add(v < 100 && COLS[c].real ? ",%.2f" : ",%.0f", v); }
    if (!s.n) add("%s", ",,,,,,,,,,,,,,"); else { add(",%d", s.late); add(",%.0f", s.lost); for (int v : s.by) add(",%d", v); if (s.late) { add(",%.0f", s.worst.total); add(",%s", stutter::NAMES[stutter::cause(s.worst)]); add(",%.0f", s.worst.main); add(",%.0f", s.worst.render); add(",%.0f", s.worst.load); } else add("%s", ",0,,0,0,0"); }
    add(",%.1f", others()); add(",%.0f", calc()); add(",%d", tweak::smallcache::held()); if (n >= size) *o = 0; return *o ? n : 0;
}
static bool stop() { if (g_thread) { if (WaitForSingleObject(g_thread, 3000) != WAIT_OBJECT_0) return false; CloseHandle(g_thread); g_thread = 0; } if (g_ready) { g_ready = false; DeleteCriticalSection(&g_lock); } return true; }
}
