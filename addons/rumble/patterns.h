// How each event feels. This is the table to tune: steps of {strong motor, light motor, milliseconds}, 0 to 255. Then /rumble test.
// Keep it short: a push says that something happened, a long buzz only annoys. A step of zeros is a pause.
#pragma once
#include "addon.h"
namespace feel {
enum { LIGHT, MEDIUM, HEAVY, HEART, DEAD, DODGED, READY, LOOT, PRESS, REFUSED, PATTERNS };
struct Pattern { const char* name; const char* says; AddonRumble step[6]; }; // name: for /rumble test <name>
static const Pattern TABLE[PATTERNS] = {
    {"light",   "a light hit",                          {{ 70, 150, 50}, { 30,  60, 30}}},
    {"medium",  "a hit",                                {{170, 150, 80}, { 90,  60, 60}}},
    {"heavy",   "a heavy hit",                          {{255, 220,140}, {170,  90,100}, { 80,  40, 80}}},
    {"heart",   "low health, one heartbeat",            {{130,   0, 70}, {  0,   0, 90}, { 90,   0, 60}}},
    {"dead",    "you die",                              {{255, 120,250}, {160,  60,250}, { 80,   0,350}}},
    {"dodge",   "you dodge",                            {{ 60, 150, 45}}},
    {"ready",   "the dodge is ready again",             {{  0, 110, 35}}},
    {"loot",    "something rare",                       {{  0, 120, 60}, {  0,   0, 70}, {  0, 170, 60}, {  0,   0, 60}, { 60, 220,140}}},
    {"press",   "a button in our menus",                {{  0, 120, 45}}},
    {"refused", "not possible, in our menus",           {{ 90,   0, 40}, {  0,   0, 45}, { 90,   0, 40}}},
};
inline int steps(const Pattern& p) { int n = 0; while (n < 6 && p.step[n].ms) n++; return n; }
inline int length(const Pattern& p) { int t = 0; for (int i = 0; i < steps(p); i++) t += p.step[i].ms; return t; }
// percent: 100 as in the table. What is not zero stays at least 1.
inline int scale(const Pattern& p, int percent, AddonRumble* out) {
    auto k = [&](int v) { int r = v * percent / 100; return (unsigned char)(!v || percent <= 0 ? 0 : r < 1 ? 1 : r > 255 ? 255 : r); };
    int n = steps(p); for (int i = 0; i < n; i++) out[i] = {k(p.step[i].low), k(p.step[i].high), p.step[i].ms}; return n;
}
}
