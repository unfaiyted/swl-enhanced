// A small display: clock, frames per second, latency, zone and the target's health. Also the example to copy for a new addon.
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "addon.h"

static const AddonHost* g_host; static int X, Y; static bool clock_, fps_, ping_, zone_, target_, hidden_;
static int num(const char* key, const char* otherwise) { char b[16]; g_host->setting(g_host, key, otherwise, b, sizeof b); return atoi(b); }

static void frame(const AddonCanvas* c) {
    if (hidden_) return; static DWORD since; static unsigned frames; static int fps; DWORD now = GetTickCount(); frames++;
    if (now - since >= 1000) { fps = since ? (int)(frames * 1000 / (now - since)) : 0; since = now; frames = 0; }

    char top[96] = "", b[128], zone[128] = "", who[128] = ""; int n = 0;
    auto add = [&](const char* s) { n += snprintf(top + n, sizeof top - n, "%s%s", n ? "   " : "", s); };
    if (clock_) { SYSTEMTIME t; GetLocalTime(&t); snprintf(b, sizeof b, "%02d:%02d", t.wHour, t.wMinute); add(b); }
    if (fps_) { snprintf(b, sizeof b, "%d fps", fps); add(b); }
    if (ping_ && g_host->data(g_host, "latency", b, 16) > 0) { strcat(b, " ms"); add(b); }
    if (zone_) g_host->data(g_host, "zone", zone, sizeof zone);
    if (target_) g_host->data(g_host, "targetname", who, sizeof who);

    float h = 8 + (*top ? 20 : 0) + (*zone ? 18 : 0) + (*who ? 34 : 0), y = 5; if (h < 10) return;
    c->panel(c, (float)X, (float)Y, 230, h); c->box(c, 0, 0, 230, h, 8, 0x90101318);
    if (*top) { c->text(c, 10, y, 15, 0xffe6edf7, top, 0); y += 20; }
    if (*zone) { c->text(c, 10, y, 13, 0xff9fb2cc, zone, 0); y += 18; }
    if (*who) {
        c->text(c, 10, y, 14, 0xffffd98a, who, 0);
        char hp[24], all[24]; if (g_host->data(g_host, "targethealth", hp, sizeof hp) > 0 && g_host->data(g_host, "targethealthmax", all, sizeof all) > 0 && atof(all) > 0) {
            float part = (float)(atof(hp) / atof(all)); part = part < 0 ? 0 : part > 1 ? 1 : part;
            c->box(c, 10, y + 20, 210, 6, 3, 0x60ffffff); c->box(c, 10, y + 20, 210 * part, 6, 3, 0xffd9534f); }
    }
}
static void command(const char* words) { // "/status" hides or shows it, "/status zone" one line of it, until the addon restarts
    static const struct { const char* name; bool* what; } parts[] = {{"clock", &clock_}, {"fps", &fps_}, {"ping", &ping_}, {"zone", &zone_}, {"target", &target_}};
    if (!*words) { hidden_ = !hidden_; return; }
    for (auto& p : parts) if (!_stricmp(words, p.name)) { *p.what = !*p.what; return; }
    g_host->log(g_host, "unknown: %s", words);
}
static const Addon g_addon = {ADDON_ABI, "Status", frame, 0};
SWLPAD_ADDON { g_host = host; X = num("X", "12"); Y = num("Y", "130"); clock_ = num("Clock", "1"); fps_ = num("Fps", "1"); ping_ = num("Ping", "1"); zone_ = num("Zone", "1"); target_ = num("Target", "1");
    host->command(host, "status", "status display on or off; /status clock, fps, ping, zone, target", command); return &g_addon; }
