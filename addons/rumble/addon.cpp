// The controller rumbles when something happens to you: hits, low health, the dodge, rare finds. What is felt and how: patterns.h; when: feel.h; docs/rumble.md.
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "addon.h"
#include "feel.h"

static const AddonHost* g_host; static feel::Options o; static feel::Feel g_feel; static int Strength, g_test = -1, g_last; static DWORD g_at; static bool g_say; // g_test: the pattern whose turn it is, g_last: the one after the last
static int num(const char* key, const char* otherwise) { char b[16]; g_host->setting(g_host, key, otherwise, b, sizeof b); return atoi(b); }
static bool play(int which, int percent) { AddonRumble s[6]; int n = feel::scale(feel::TABLE[which], percent * Strength / 100, s); return g_host->rumble(g_host, s, n); }
static void pair(const char* key, int* n, int* v) { char b[32]; if (g_host->data(g_host, key, b, sizeof b) <= 0) return; char* e; int k = (int)strtol(b, &e, 10); if (e == b) return; *n = k; if (v) *v = atoi(e); }
static void test(DWORD now) { // the name first, so that it can be read before it is felt
    if ((LONG)(now - g_at) < 0) return; if (g_test == g_last) { if (g_last == feel::PATTERNS) g_host->print(g_host, "Rumble: that was all of them."); g_test = -1; return; }
    const feel::Pattern& p = feel::TABLE[g_test]; if (g_say) { char b[120]; snprintf(b, sizeof b, "Rumble %d of %d, \"%s\": %s", g_test + 1, feel::PATTERNS, p.name, p.says); g_host->print(g_host, b); g_say = false; g_at = now + 900; return; }
    if (!play(g_test, 100)) { g_host->print(g_host, "Rumble: there is no controller that can."); g_test = -1; return; } g_at = now + feel::length(p) + 900; g_test++; g_say = true;
}
static void frame(const AddonCanvas*) {
    DWORD now = GetTickCount(); feel::Seen s; feel::Play p[feel::Feel::MOST];
    pair("feelhit", &s.nHit, &s.share); pair("feellife", &s.life, 0); pair("feelfight", &s.fight, 0); pair("feelalive", &s.alive, 0); pair("feeldodge", &s.nDodge, &s.dodge); pair("feelloot", &s.nLoot, 0); pair("feelmenu", &s.nMenu, &s.menu);
    int n = g_feel.step(s, o, now, p); if (g_test >= 0) { test(now); return; } for (int i = 0; i < n; i++) play(p[i].pattern, p[i].percent);
}
static void command(const char* words) {
    if (!_stricmp(words, "stop")) { g_test = -1; g_host->rumble(g_host, 0, 0); return; }
    if (!_strnicmp(words, "test", 4) && (!words[4] || words[4] == ' ')) { const char* w = words + 4; while (*w == ' ') w++; int i = 0; if (*w) { while (i < feel::PATTERNS && _stricmp(w, feel::TABLE[i].name)) i++; }
        if (i < feel::PATTERNS) { g_test = i; g_last = *w ? i + 1 : (int)feel::PATTERNS; g_say = true; g_at = GetTickCount(); return; } }
    char b[200]; int k = snprintf(b, sizeof b, "Rumble: /rumble test, /rumble stop, or /rumble test and one of"); for (auto& t : feel::TABLE) k += snprintf(b + k, sizeof b - k, " %s", t.name); g_host->print(g_host, b);
}
static bool stop() { g_host->rumble(g_host, 0, 0); return true; }
static const Addon g_addon = {ADDON_ABI, "Rumble", frame, stop};
SWLPAD_ADDON {
    if (host->abi != ADDON_ABI) return 0; g_host = host; Strength = num("Strength", "100"); if (Strength < 10) Strength = 10; if (Strength > 200) Strength = 200;
    o.hits = num("Hits", "1") != 0; o.low = num("Low", "1") != 0; o.dodge = num("Dodge", "1") != 0; o.loot = num("Loot", "1") != 0; o.menu = num("Menu", "0") != 0; o.least = num("Least", "2"); o.lowAt = num("LowAt", "30");
    host->command(host, "rumble", "/rumble test plays every pattern in turn, /rumble stop ends it", command); return &g_addon;
}
