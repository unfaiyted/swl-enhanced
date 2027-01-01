// The controller rumbles when something happens to you: hits, blows, shakes of the picture, finds, buttons in our menus. What is felt and how: patterns.h; when: feel.h, blows.h; the places in the client: site.h; docs/rumble.md.
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "addon.h"
#include "feel.h"
#include "blows.h"
#include "site.h"
#include "../../src/due.h"

static const AddonHost* g_host; static feel::Options o; static feel::Feel g_feel; static feel::Blows g_blows; static int g_strength[feel::GROUPS]; // in percent
static int g_test[feel::PATTERNS], g_tests, g_next; static DWORD g_at; static bool g_say; // the patterns to try, one after the other
static volatile LONG g_shakes, g_hits;
static int num(const char* key, const char* otherwise) { char b[16]; g_host->setting(g_host, key, otherwise, b, sizeof b); return atoi(b); }
static bool play(int which, int percent) { AddonRumble s[6]; const feel::Pattern& p = feel::TABLE[which]; int n = feel::scale(p, percent * g_strength[p.group] / 100, s); return g_host->rumble(g_host, s, n); }
static void pair(const char* key, int* n, int* v) { char b[32]; if (g_host->data(g_host, key, b, sizeof b) <= 0) return; char* e; int k = (int)strtol(b, &e, 10); if (e == b) return; *n = k; if (v) *v = atoi(e); }
static void test(DWORD now) { // the name first, so that it can be read before it is felt
    if (!due::at(now, g_at)) return; if (g_next == g_tests) { if (g_tests > 1) g_host->print(g_host, "Rumble: that was all of them."); g_tests = 0; return; }
    const feel::Pattern& p = feel::TABLE[g_test[g_next]]; if (g_say) { char b[120]; snprintf(b, sizeof b, "Rumble %d of %d, \"%s\": %s", g_next + 1, g_tests, p.name, p.says); g_host->print(g_host, b); g_say = false; g_at = now + 900; return; }
    if (!play(g_test[g_next], 100)) { g_host->print(g_host, "Rumble: there is no controller that can."); g_tests = 0; return; } g_at = now + feel::length(p) + 900; g_next++; g_say = true;
}
static void frame(const AddonCanvas*) {
    DWORD now = GetTickCount(); feel::Seen s; feel::Play p[feel::Feel::MOST];
    pair("feelhit", &s.nHit, &s.share); pair("feellife", &s.life, 0); pair("feelfight", &s.fight, 0); pair("feelalive", &s.alive, 0); pair("feeldodge", &s.nDodge, &s.dodge); pair("feelloot", &s.nLoot, 0); pair("feelreward", &s.nReward, 0); pair("feelcast", &s.cast, 0);
    static bool been, away; int world = -1; pair("world", &world, 0); // a loading screen: what plays ends, and nothing new begins from what was known before it. Only after we have been in the world once
    if (world == 1) been = true, away = false; else if (world == 0 && been && !away) { away = true; g_tests = 0; g_host->rumble(g_host, 0, 0); }
    int n = g_feel.step(s, o, now, p); if (away) return; if (g_tests) { test(now); return; }
    for (int i = 0; i < n; i++) if (p[i].pattern == feel::CAST) { AddonRumble a = feel::TABLE[feel::CAST].step[(p[i].percent - 2) * 2]; a.high = feel::scaled(a.high, g_strength[feel::BLOWS]); g_host->rumble(g_host, &a, 1); } else play(p[i].pattern, p[i].percent);
}
static void onShake(int power, float length, float fade, float far_) { // the client's main thread
    AddonRumble s[16]; int n = feel::shake(power, length, fade, far_, g_strength[feel::SHAKES], s); if (n && !g_tests) g_host->rumble(g_host, s, n);
    if (InterlockedIncrement(&g_shakes) <= 60) g_host->log(g_host, "shake: power %d, %.2f s, fades in %.2f s, %.0f%% of it here", power, length, fade, far_ * 100);
}
static void onBlow(float amount, bool critical) { int percent; InterlockedIncrement(&g_hits); int k = g_blows.step(amount, critical, GetTickCount(), &percent); if (k >= 0 && !g_tests) play(k, percent); } // the same
static void command(const char* words) {
    if (!_stricmp(words, "stop")) { g_tests = 0; g_host->rumble(g_host, 0, 0); return; }
    if (!_strnicmp(words, "test", 4) && (!words[4] || words[4] == ' ')) { const char* w = words + 4; while (*w == ' ') w++; int n = 0; for (int i = 0; i < feel::PATTERNS; i++) if ((!*w && i != feel::END) || !_stricmp(w, feel::TABLE[i].name) || i != feel::END && !_stricmp(w, feel::GROUP[feel::TABLE[i].group])) g_test[n++] = i;
        if (n) { g_tests = n; g_next = 0; g_say = true; g_at = GetTickCount(); return; } }
    char b[400]; int k = snprintf(b, sizeof b, "Rumble: %ld blows of yours and %ld shakes of the picture so far. /rumble test, /rumble stop, or /rumble test and one of", g_hits, g_shakes); for (auto t : feel::GROUP) k += snprintf(b + k, sizeof b - k, " %s", t); for (auto& t : feel::TABLE) k += snprintf(b + k, sizeof b - k, " %s", t.name); g_host->print(g_host, b);
}
static void menus(bool on) { // the core plays these itself, in the moment of the press
    static const int of[FEELS] = {-1, feel::HELD, feel::MOVE, feel::PRESS, feel::BACK, feel::END, feel::REFUSED, feel::DONE}; for (int i = 1; i < FEELS; i++) { AddonRumble s[6]; int n = feel::scale(feel::TABLE[of[i]], g_strength[feel::MENUS], s); g_host->feel(g_host, i, on ? s : 0, on ? n : 0); }
}
static bool stop() { bool ok = site::stop(); g_host->rumble(g_host, 0, 0); return ok; }
static const Addon g_addon = {ADDON_ABI, "Rumble", frame, stop};
SWLPAD_ADDON {
    if (host->abi != ADDON_ABI) return 0; g_host = host; auto in = [](int v, int a, int b) { return v < a ? a : v > b ? b : v; }; int all = in(num("Strength", "100"), 10, 200);
    static const char* const key[feel::GROUPS] = {"HitsStrength", "BlowsStrength", "ShakesStrength", "FindsStrength", "MenuStrength"}; for (int i = 0; i < feel::GROUPS; i++) g_strength[i] = all * in(num(key[i], "100"), 10, 200) / 100;
    o.hits = num("Hits", "1") != 0; o.low = num("Low", "1") != 0; o.dodge = num("Dodge", "1") != 0; o.loot = num("Loot", "1") != 0; o.rewards = num("Rewards", "1") != 0; o.casts = num("Casts", "0") != 0; o.least = num("Least", "2"); o.lowAt = num("LowAt", "30");
    HMODULE m = GetModuleHandleA(0); if (num("Shakes", "0") && !site::startShake(m, onShake)) host->log(host, "shakes: this client is not as expected, nothing changed"); if (num("Blows", "0") && !site::startBlow(m, onBlow)) host->log(host, "blows: this client is not as expected, nothing changed");
    menus(num("Menu", "1") != 0); host->command(host, "rumble", "/rumble test plays every pattern in turn, /rumble stop ends it", command); return &g_addon;
}
