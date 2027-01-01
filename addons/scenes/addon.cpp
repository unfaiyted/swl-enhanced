// For developers: what goes wrong in the game's cutscenes, and a longer wait for their files. Never in a release, both off by default. What was found out, and what the log lines mean: docs/cutscenes.md
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string>
#include "addon.h"
#include "site.h"
using namespace scenes; using site::Me; using site::Lock; static const AddonHost* g_host; static volatile bool g_mute; // g_mute: we stay in memory after the addon ended, and the host is gone
static int num(const char* key, const char* otherwise) { char b[16]; g_host->setting(g_host, key, otherwise, b, sizeof b); return atoi(b); }
static std::string data(const char* k) { char b[64]; return !g_mute && g_host->data(g_host, k, b, sizeof b) > 0 ? b : ""; }
template <class... A> static void say(const char* f, A... a) { if (!g_mute) g_host->log(g_host, f, a...); }
// ---- the recorder. Numbers only: no names, no texts ----
struct Slow { float at, ms; }; struct Rec { bool on, group; U handle, number, frames, slow; double t0; float worst; Slow s[24]; std::string zone; }; static Rec g_rec; static double g_was; static U g_sofar; // main thread only
enum { LINES = 40, MOST = 3000 };
static void recordEnd(double t) {
    g_rec.on = false; if (site::g_now.handle != g_rec.handle) site::g_now = site::Now(); auto& n = site::g_now; U late = 0, never = 0, by = 0, files = 0, failed = 0; struct L { File f; float at, took; bool failed; }; std::vector<L> v; for (auto& o : n.missing.v) o.after < 0 ? never++ : late++;
    { Lock l; site::g_orders.each(g_rec.t0 - 500, t, [&](const Orders::One& o) { files++; failed += o.failed; float took = (float)((o.came ? o.came : t) - o.asked) / 1000; if (o.asked < g_rec.t0) return; by++; if (took >= .05f) v.push_back({o.f, (float)(o.asked - g_rec.t0) / 1000, o.came ? took : -1, o.failed}); }); }
    say("scene %u end length=%.1f frames=%u slow=%u worst=%.0f waited=%.2f ranout=%d late=%u never=%u asked=%u inscene=%u slowfiles=%u failed=%u", g_rec.number, (t - g_rec.t0) / 1000, g_rec.frames, g_rec.slow, g_rec.worst, n.waited, n.ranOut, late, never, files, by, (U)v.size(), failed); if (g_sofar > MOST) return;
    int k = 0; for (auto& o : n.missing.v) if (k++ < LINES) { if (o.after < 0) say("scene %u never %s %u", g_rec.number, kind(o.f.type), o.f.inst); else say("scene %u late %s %u after=%.2f", g_rec.number, kind(o.f.type), o.f.inst, o.after); }
    for (int i = 0; i < LINES && i < (int)v.size(); i++) { int b = i; for (int j = i + 1; j < (int)v.size(); j++) if ((v[j].took < 0 ? 1e9f : v[j].took) > (v[b].took < 0 ? 1e9f : v[b].took)) b = j; L x = v[b]; v[b] = v[i]; v[i] = x; k++; say("scene %u asked %s %u type=%u at=%.1f took=%.2f failed=%d", g_rec.number, kind(x.f.type), x.f.inst, x.f.type, x.at, x.took, x.failed); } // took -1: not there when the scene ended
    for (U i = 0; i < g_rec.slow && i < 24; i++) { k++; say("scene %u frame at=%.1f ms=%.0f", g_rec.number, g_rec.s[i].at, g_rec.s[i].ms); } g_sofar += k;
}
static void record(double t, const Me* m) {
    float ms = g_was ? (float)(t - g_was) : 0; g_was = t; bool runs = site::runs(); if (g_rec.on && (!runs || site::handle() != g_rec.handle)) recordEnd(t);
    if (runs && !g_rec.on) { g_rec = Rec(); g_rec.on = true; g_rec.handle = site::handle(); g_rec.t0 = t; g_rec.group = m && m->group; g_rec.zone = data("zoneid"); return; }
    if (!g_rec.on) return; if (!g_rec.number && site::g_now.handle == g_rec.handle && site::g_now.number) { g_rec.number = site::g_now.number; say("scene %u begin zone=%s group=%d longer=%d", g_rec.number, g_rec.zone.c_str(), g_rec.group, site::g_longer); }
    g_rec.frames++; if (ms > g_rec.worst) g_rec.worst = ms; if (ms > 25) { if (g_rec.slow < 24) g_rec.s[g_rec.slow] = {(float)(t - g_rec.t0) / 1000, ms}; g_rec.slow++; }
}
static void round_() { double t = site::now(); Me m; bool is = site::me(&m); site::g_may = is && !m.group && !m.fight; if (site::g_record) record(t, is ? &m : 0); } // nobody else may have to wait for us
static bool stop() { if (site::stop()) return true; g_mute = true; return false; }
static const Addon g_addon = {ADDON_ABI, "Scenes", 0, stop};
SWLPAD_ADDON {
    if (host->abi != ADDON_ABI) return 0; g_host = host; site::g_record = num("Record", "0") != 0; site::g_longer = num("Longer", "0") != 0; int most = num("Most", "8"); site::g_more = (float)((most < 3 ? 3 : most > 10 ? 10 : most) - 2); site::g_files = site::g_record;
    if (!site::g_record && !site::g_longer) { host->log(host, "nothing is switched on"); return 0; }
    if (!site::start(GetModuleHandleA(0), round_)) { if (site::g_on && !site::stop()) { g_mute = true; return &g_addon; } host->log(host, "this client is not as expected, nothing changed"); return 0; }
    host->log(host, "recorder %d, longer wait %d (%d s)", site::g_record, site::g_longer, most); return &g_addon;
}
