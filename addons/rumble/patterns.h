// How each event feels. This is the table to tune: steps of {strong motor, light motor, milliseconds}, 0 to 255. Then /rumble test. The reasons and their sources: docs/rumble.md, "The language".
// The light motor tells you something, the strong one has weight. Often means faint, rare means strong. Steps of strength are at least 1.4 times apart, or nobody tells them apart. Two pulses need 50 ms between them. Begin strong and fade. A step of zeros is a pause.
#pragma once
#include "addon.h"
namespace feel {
enum { LIGHT, MEDIUM, HEAVY, HEART, DEAD, DODGED, READY, GRAZE, BLOW, STRONG, CRIT, CAST, SHAKE, QUAKE, LOOT, REWARD, MOVE, HELD, PRESS, BACK, END, REFUSED, DONE, PATTERNS };
enum { HITS, BLOWS, SHAKES, FINDS, MENUS, GROUPS }; static const char* const GROUP[GROUPS] = {"hits", "blows", "shakes", "finds", "menus"}; // each with a strength of its own, and /rumble test <group>
struct Pattern { const char* name; int group; const char* says; AddonRumble step[6]; }; // name: for /rumble test <name>
static const Pattern TABLE[PATTERNS] = {
    {"light",   HITS,   "a light hit on you",                   {{ 70, 150, 50}, { 30,  60, 30}}},
    {"medium",  HITS,   "a hit on you",                         {{170, 150, 80}, { 90,  60, 60}}},
    {"heavy",   HITS,   "a heavy hit on you",                   {{255, 220,140}, {170,  90,100}, { 80,  40, 80}}},
    {"heart",   HITS,   "low health, one heartbeat",            {{130,   0, 70}, {  0,   0, 90}, { 90,   0, 60}}},
    {"dead",    HITS,   "you die",                              {{255, 120,250}, {160,  60,250}, { 80,   0,350}}},
    {"dodge",   HITS,   "you dodge",                            {{ 60, 150, 45}}},
    {"ready",   HITS,   "the dodge is ready again",             {{  0, 110, 35}}},
    {"graze",   BLOWS,  "your blow, weaker than usual",         {{  0,  80, 28}}},
    {"blow",    BLOWS,  "your blow",                            {{ 70, 130, 35}}},
    {"strong",  BLOWS,  "your blow, stronger than usual",       {{150, 160, 45}, { 70,  30, 50}}},
    {"crit",    BLOWS,  "your critical blow",                   {{140, 255, 40}, { 60, 100, 45}}},
    {"cast",    BLOWS,  "a cast of yours builds up",            {{  0,  70, 30}, {  0,   0,170}, {  0, 100, 30}, {  0,   0,170}, {  0, 140, 30}}},
    {"shake",   SHAKES, "the picture shakes a little",          {{ 75,  26,125}, { 50,  18,125}, { 38,  13,125}, { 20,   0,125}}},
    {"quake",   SHAKES, "the picture shakes as much as it can", {{230,  80,125}, {160,  56,125}, {125,  44,125}, { 90,  30,125}, {110,  38,125}, { 45,  0,125}}},
    {"loot",    FINDS,  "something rare",                       {{  0, 120, 60}, {  0,   0, 70}, {  0, 170, 60}, {  0,   0, 60}, { 60, 220,140}}},
    {"reward",  FINDS,  "a quest is done, or a new level",      {{  0, 120, 50}, {  0,   0, 80}, { 80, 190,120}, { 40,  80, 80}}},
    {"move",    MENUS,  "one step in a menu",                   {{  0, 170, 35}}},
    {"held",    MENUS,  "each further one while it is held",    {{  0, 115, 25}}},
    {"press",   MENUS,  "a button in our menus",                {{ 70, 230, 40}}},
    {"back",    MENUS,  "back, or closed",                      {{ 60, 100, 35}}},
    {"end",     MENUS,  "nothing more in that direction (not used yet)",       {{120,   0, 40}}},
    {"refused", MENUS,  "not possible, in our menus",           {{150,   0, 45}, {  0,   0, 60}, {150,   0, 45}}},
    {"done",    MENUS,  "it worked",                            {{  0, 120, 30}, {  0,   0, 60}, { 60, 200, 45}}},
};
inline int steps(const Pattern& p) { int n = 0; while (n < 6 && p.step[n].ms) n++; return n; }
inline int length(const Pattern& p) { int t = 0; for (int i = 0; i < steps(p); i++) t += p.step[i].ms; return t; }
inline unsigned char scaled(int v, int percent) { int r = v * percent / 100; return (unsigned char)(!v || percent <= 0 ? 0 : r < 1 ? 1 : r > 255 ? 255 : r); }
// percent: 100 as in the table. What is not zero stays at least 1.
inline int scale(const Pattern& p, int percent, AddonRumble* out) { int n = steps(p); for (int i = 0; i < n; i++) out[i] = {scaled(p.step[i].low, percent), scaled(p.step[i].high, percent), p.step[i].ms}; return n; }
}
