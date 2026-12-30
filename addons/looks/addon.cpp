// Things that look wrong though the game counts them right. So far one: enemies that you kill fall over when your blow lands, not before. The rules are in falls.h, the place in the client in site.h, what was found out in docs/client/deaths.md.
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include "addon.h"
#include "site.h"
static const AddonHost* g_host; static bool g_holds, g_log; static unsigned g_told, g_lines;
static int num(const char* key, const char* otherwise) { char b[16]; g_host->setting(g_host, key, otherwise, b, sizeof b); return atoi(b); }
static void note() { // the log: only times and reasons, nobody's name
    site::Note n[64]; unsigned from, to; EnterCriticalSection(&site::g_cs); to = site::g_notes; from = to - g_told > 64 ? to - 64 : g_told; for (unsigned i = from; i != to; i++) n[i % 64] = site::g_note[i % 64]; LeaveCriticalSection(&site::g_cs); g_told = to;
    for (unsigned i = from; i != to; i++) { const falls::Fall& f = n[i % 64].f; if (f.why == falls::NOT_YOURS || g_lines >= 400) continue; g_lines++; // 400 a session
        if (f.why <= falls::LOST) g_host->log(g_host, "%s %.0f ms after the death%s: %s; the blow was known %.0f ms before the death", g_holds ? "fell" : "would fall", f.wait, f.held ? "" : ", nothing to hold back yet", falls::WORDS[f.why], f.known); else g_host->log(g_host, "left alone after %.0f ms: %s (known %.0f ms before the death)", f.wait, falls::WORDS[f.why], f.known); }
}
static void frame(const AddonCanvas*) { static DWORD was; DWORD t = GetTickCount(); if (g_log && t - was > 500) { was = t; note(); } }
static void command(const char*) {
    if (!site::g_on) { g_host->print(g_host, "Looks: nothing is switched on."); return; }
    EnterCriticalSection(&site::g_cs); const falls::Falls& f = site::g_falls; unsigned kills = f.kills, held = f.held, by[falls::WHYS]; memcpy(by, f.by, sizeof by); double sum = f.sum, longest = f.longest; int waiting = f.waiting(); LeaveCriticalSection(&site::g_cs);
    char b[500]; int k = snprintf(b, sizeof b, "Looks: %u deaths seen, %u falls %s", kills, held, g_holds ? "waited" : "would have waited (only watching)"); if (held) k += snprintf(b + k, sizeof b - k, ", %.0f ms on average, %.0f at most", sum / held, longest); if (waiting) k += snprintf(b + k, sizeof b - k, ", %d waiting now", waiting);
    g_host->print(g_host, b); g_host->log(g_host, "%s", b); k = snprintf(b, sizeof b, "Looks, why:"); bool any = false; for (int i = 0; i < falls::WHYS; i++) if (by[i] && k < (int)sizeof b - 80) { k += snprintf(b + k, sizeof b - k, "%s %u %s", any ? "," : "", by[i], falls::WORDS[i]); any = true; }
    if (any) { g_host->print(g_host, b); g_host->log(g_host, "%s", b); }
}
static bool stop() { return !site::g_on || site::stop(); }
static const Addon g_addon = {ADDON_ABI, "Looks", frame, stop};
SWLPAD_ADDON {
    if (host->abi != ADDON_ABI) return 0; g_host = host; g_holds = num("Falls", "0") != 0; g_log = num("Log", "0") != 0; int most = num("Longest", "600"); most = most < 200 ? 200 : most > 700 ? 700 : most;
    if (g_holds || g_log) { if (!site::start(GetModuleHandleA(0), g_holds, most)) { host->log(host, "this client is not as expected, nothing changed"); return 0; } host->log(host, g_holds ? "falls wait for your blow, %d ms at most" : "only watching, nothing is changed (%d ms would be the longest wait)", most); } else host->log(host, "nothing is switched on");
    host->command(host, "looks", "what the addon Looks did: falls that waited, how long, and why others did not", command); return &g_addon;
}
