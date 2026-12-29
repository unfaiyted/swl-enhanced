// walk: in every frame the client goes through the list of all text fields of a Flash window and looks whether one bit is set. The fields lie all over the memory, and each step has to wait for the one before: about 0.6 ms a frame for 4,700 fields.
// Here the processor is told beforehand which places will be needed, all at once. That changes nothing: it is only a hint, which cannot fail, not even for an address that is gone. The client then goes through its own list as always.
// The places are remembered from the list itself, which is read anew every 32 frames, on the client's thread, just before it does the same. One reading in two is without the hint, to compare: the log has both times.
#pragma once
#include <xmmintrin.h>
#include "flash.h"
namespace tweak { namespace walk {
enum { MOST = 16384, FEW = 200, AGAIN = 32, MOVIES = 2 }; struct Movie { char* root; int n; unsigned turn, last; char* node[MOST]; }; static Movie g_m[MOVIES]; static unsigned g_calls; static volatile bool g_none; static volatile LONGLONG g_sum[2]; static volatile unsigned g_n[2], g_len; // 0 without the hint, 1 with it, its own time included
static LONGLONG now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static int read(char* root, char** to) { int k = 0; static volatile char seen; for (char *p = *(char**)(root + flash::FIRST), *e = root + flash::END; p && p != e && k < MOST; p = *(char**)(p + flash::NEXT)) { seen = p[0x98]; (void)seen; to[k++] = p; } return k; }
static void hint(const Movie& m) { for (int i = 0; i < m.n; i++) { _mm_prefetch(m.node[i] + flash::NEXT, _MM_HINT_T0); _mm_prefetch(m.node[i] + 0x98, _MM_HINT_T0); } }
static void onList(char* root) {
    g_calls++; Movie* m = 0; for (auto& x : g_m) if (x.root == root) m = &x; if (!m) for (auto& x : g_m) if (!x.root || g_calls - x.last > 2000) { m = &x; x.root = root; x.n = 0; x.turn = 0; break; } if (!m) return; m->last = g_calls;
    if (m->turn++ % AGAIN) { hint(*m); return; }
    int way = m->turn / AGAIN % 2, had = m->n; LONGLONG a = now(); if (way) hint(*m); m->n = read(root, m->node); LONGLONG b = now(); if (had < FEW || m->n < FEW) return;
    g_sum[way] = g_sum[way] + (b - a); g_n[way] = g_n[way] + 1; g_len = m->n;
}
static bool can(char* why, int size) { bool ok = flash::find(); snprintf(why, size, ok ? "ready" : NOT_FOUND); return ok; }
static bool set(bool on) { if (on) { memset(g_m, 0, sizeof g_m); flash::swlpad_perfList = onList; if (flash::use(flash::WALK, true)) return true; flash::swlpad_perfList = 0; return false; } return flash::use(flash::WALK, false); } // the list function stays set: nobody comes to it any more
static int tell(char* o, int size) { static LONGLONG s[2]; static unsigned n[2]; double ms[2]; LARGE_INTEGER f; QueryPerformanceFrequency(&f); for (int i = 0; i < 2; i++) { LONGLONG v = g_sum[i]; unsigned k = g_n[i]; ms[i] = k != n[i] ? (v - s[i]) * 1e3 / f.QuadPart / (k - n[i]) : 0; s[i] = v; n[i] = k; } return snprintf(o, size, "%u text fields, once through %.3f ms without the hint, %.3f ms with it", g_len, ms[0], ms[1]); } // since the last time
} }
