// Things that look wrong though the game counts them right. Enemies that you kill fall over when your blow lands, not before: the rules are in falls.h, the place in the client in site.h, what was found out in docs/client/deaths.md. And names, signs and fight numbers that suddenly fill the screen: flat.h, with ui/SwlPadBig.as for the half that our interface does.
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include "addon.h"
#include "site.h"
#include "flat.h"
static const AddonHost* g_host; static bool g_holds, g_log, g_space; /* g_space: flat.h is in */ static unsigned g_told, g_lines;
static int num(const char* key, const char* otherwise) { char b[16]; g_host->setting(g_host, key, otherwise, b, sizeof b); return atoi(b); }
static void note() { // the log: only times and reasons, nobody's name
    site::Note n[64]; unsigned from, to; EnterCriticalSection(&site::g_cs); to = site::g_notes; from = to - g_told > 64 ? to - 64 : g_told; for (unsigned i = from; i != to; i++) n[i % 64] = site::g_note[i % 64]; LeaveCriticalSection(&site::g_cs); g_told = to;
    for (unsigned i = from; i != to; i++) { const falls::Fall& f = n[i % 64].f; if (f.why == falls::NOT_YOURS || g_lines >= 400) continue; g_lines++; // 400 a session
        if (f.why <= falls::LOST) g_host->log(g_host, "%s %.0f ms after the death%s: %s; the blow was known %.0f ms before the death", g_holds ? "fell" : "would fall", f.wait, f.held ? "" : ", nothing to hold back yet", falls::WORDS[f.why], f.known); else g_host->log(g_host, "left alone after %.0f ms: %s (known %.0f ms before the death)", f.wait, falls::WORDS[f.why], f.known); }
}
static LONGLONG g_shown; static float g_ms[60]; static unsigned g_n; static int g_marks = -1; // the last 60 frames, in ms
static void view(const char* why) { // one line of a fixed form, docs/addons.md
    flat::Seen& s = flat::g_seen; float most = 0; for (float m : g_ms) if (m > most) most = m; g_host->log(g_host, "big view %s now=%.3f least=%.3f most=%.3f worst=%.3f cams=%ld looks=%ld wild=%ld mended=%ld kept=%ld set=%ld odd=%ld z=%.2f flat=%d frame=%.1f longest=%.1f", why, s.now, s.least, s.most, s.worst, s.cams, s.looks, s.wild, s.mended, s.kept, s.set, s.odd, s.z, (int)flat::g_flat, g_ms[(g_n + 59) % 60], most); s.cams = s.looks = 0; }
static void space(DWORD t) { // four times a second
    static DWORD from; static int lines; static LONG wild, odd; if (t - from > 60000) { from = t; lines = 0; } flat::Seen& s = flat::g_seen; char b[16]; int m = g_host->data(g_host, "marks", b, sizeof b) > 0 ? atoi(b) : 0; if (g_marks < 0) g_marks = m;
    if (m != g_marks) { g_marks = m; view("mark"); } else if (lines < 6 && s.wild != wild) { lines++; view("wild"); } else if (lines < 6 && s.odd != odd) { lines++; view("odd"); } wild = s.wild; odd = s.odd; }
static void frame(const AddonCanvas*) {
    static DWORD was, looked; DWORD t = GetTickCount(); if (g_log && t - was > 500) { was = t; note(); } if (!g_space) return;
    LARGE_INTEGER q, f; QueryPerformanceCounter(&q); QueryPerformanceFrequency(&f); if (g_shown) g_ms[g_n++ % 60] = (float)((q.QuadPart - g_shown) * 1000.0 / f.QuadPart); g_shown = q.QuadPart; if (t - looked >= 250) { looked = t; space(t); } }
static void command(const char*) {
    if (g_space) { char c[200]; flat::Seen& s = flat::g_seen; snprintf(c, sizeof c, "Looks: names and signs %s; the client draws them at %.0f %%, camera wrong %ld times, distance wrong %ld times", flat::g_flat ? "stay flat" : "are only watched", s.looks ? s.now * 100 : 100., s.wild, s.odd); g_host->print(g_host, c); g_host->log(g_host, "%s", c); }
    if (!site::g_on) { if (!g_space) g_host->print(g_host, "Looks: nothing is switched on."); return; }
    EnterCriticalSection(&site::g_cs); const falls::Falls& f = site::g_falls; unsigned kills = f.kills, held = f.held, by[falls::WHYS]; memcpy(by, f.by, sizeof by); double sum = f.sum, longest = f.longest; int waiting = f.waiting(); LeaveCriticalSection(&site::g_cs);
    char b[500]; int k = snprintf(b, sizeof b, "Looks: %u deaths seen, %u falls %s", kills, held, g_holds ? "waited" : "would have waited (only watching)"); if (held) k += snprintf(b + k, sizeof b - k, ", %.0f ms on average, %.0f at most", sum / held, longest); if (waiting) k += snprintf(b + k, sizeof b - k, ", %d waiting now", waiting);
    g_host->print(g_host, b); g_host->log(g_host, "%s", b); k = snprintf(b, sizeof b, "Looks, why:"); bool any = false; for (int i = 0; i < falls::WHYS; i++) if (by[i] && k < (int)sizeof b - 80) { k += snprintf(b + k, sizeof b - k, "%s %u %s", any ? "," : "", by[i], falls::WORDS[i]); any = true; }
    if (any) { g_host->print(g_host, b); g_host->log(g_host, "%s", b); }
}
static bool stop() { bool a = !site::g_on || site::stop(), b = !g_space || flat::stop(); g_space = false; return a && b; }
static const Addon g_addon = {ADDON_ABI, "Looks", frame, stop};
SWLPAD_ADDON {
    if (host->abi != ADDON_ABI) return 0; g_host = host; g_holds = num("Falls", "0") != 0; g_log = num("Log", "0") != 0; int most = num("Longest", "600"); most = most < 200 ? 200 : most > 700 ? 700 : most;
    bool level = num("Flat", "0") != 0, big = num("Big", "1") != 0, wants = g_holds || g_log, falls = wants && site::start(GetModuleHandleA(0), g_holds, most); g_space = (level || big) && flat::start(GetModuleHandleA(0), level); if (!g_space) flat::stop();
    if (!wants && !level && !big) host->log(host, "nothing is switched on"); if (falls) host->log(host, g_holds ? "falls wait for your blow, %d ms at most" : "only watching, nothing is changed (%d ms would be the longest wait)", most); else if (wants) host->log(host, "this client is not as expected, nothing changed about falls");
    if (g_space) host->log(host, level ? "names and signs stay flat" : "names and signs: only watching, nothing is changed"); else if (level || big) host->log(host, "this client is not as expected, nothing changed about names and signs");
    if ((wants || level || big) && !falls && !g_space) return 0; host->command(host, "looks", "what the addon Looks did: falls that waited, how long, and why others did not; and names and signs", command); return &g_addon;
}
