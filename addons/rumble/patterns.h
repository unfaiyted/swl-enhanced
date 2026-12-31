// How each event feels. This is the table to tune: steps of {strong motor, light motor, milliseconds}, 0 to 255. Then /rumble test. The reasons and their sources: docs/rumble.md, "The language".
// The light motor tells you something, the strong one has weight. Often means faint, rare means strong. Steps of strength are at least 1.4 times apart, or nobody tells them apart. Two pulses need 50 ms between them. Begin strong and fade. A step of zeros is a pause.
// A motor needs time to be felt: nothing is shorter than 35 ms, and what is short begins with a kick, stronger than what follows and with some of the strong motor in it. 35 ms of the light motor alone, even at 255, was too weak in the hand (2026-12-30).
// Kinds are told apart by rhythm: hits on you fade away in one piece, a strong blow of yours has a low echo, a critical one a high echo, a dodge swells on the light motor, a reward swells on both, a find is tap, tap, push. Back is low, a step high, a button both.
#pragma once
#include "addon.h"
namespace feel {
enum { LIGHT, MEDIUM, HEAVY, HEART, DEAD, DODGED, READY, GRAZE, BLOW, STRONG, CRIT, CAST, SHAKE, QUAKE, LOOT, REWARD, MOVE, HELD, PRESS, BACK, END, REFUSED, DONE, PATTERNS };
enum { HITS, BLOWS, SHAKES, FINDS, MENUS, GROUPS }; static const char* const GROUP[GROUPS] = {"hits", "blows", "shakes", "finds", "menus"}; // each with a strength of its own, and /rumble test <group>
struct Pattern { const char* name; int group; const char* says; AddonRumble step[6]; }; // name: for /rumble test <name>
static const Pattern TABLE[PATTERNS] = {
    {"light",   HITS,   "a light hit on you",                   {{180, 170, 35}, { 90,  80, 45}}},
    {"medium",  HITS,   "a hit on you",                         {{255, 200, 60}, {160, 100, 80}}},
    {"heavy",   HITS,   "a heavy hit on you",                   {{255, 255,180}, {200, 110,120}, {110,  50,120}}},
    {"heart",   HITS,   "low health, one heartbeat",            {{210,   0, 80}, {  0,   0,100}, {140,   0, 80}}},
    {"dead",    HITS,   "you die",                              {{255, 255,200}, {200, 100,250}, {130,   0,250}, { 70,   0,200}}},
    {"dodge",   HITS,   "you dodge",                            {{  0, 170, 45}, { 50, 255, 70}, {  0, 130, 45}}},
    {"ready",   HITS,   "the dodge is ready again",             {{  0, 140, 35}, {  0,   0, 55}, {  0, 230, 40}}},
    {"graze",   BLOWS,  "your blow, weaker than usual",         {{  0, 140, 35}}},
    {"blow",    BLOWS,  "your blow",                            {{ 90, 220, 45}}},
    {"strong",  BLOWS,  "your blow, stronger than usual",       {{255, 230, 60}, {  0,   0, 50}, {150,   0, 60}}},
    {"crit",    BLOWS,  "your critical blow",                   {{180, 255, 50}, {  0,   0, 50}, {  0, 255, 50}}},
    {"cast",    BLOWS,  "a cast of yours builds up",            {{  0, 110, 35}, {  0,   0,165}, {  0, 160, 35}, {  0,   0,165}, {  0, 225, 35}}},
    {"shake",   SHAKES, "the picture shakes a little",          {{ 92,  41,125}, { 65,  29,125}, { 51,  22,125}, { 35,  15,125}}},
    {"quake",   SHAKES, "the picture shakes as much as it can", {{255, 114,125}, {178,  80,125}, {140,  63,125}, { 98,  44,125}, {140,  63,125}, { 49,  22,125}}},
    {"loot",    FINDS,  "something rare",                       {{  0, 160, 50}, {  0,   0, 60}, {  0, 210, 50}, {  0,   0, 60}, {160, 255,150}}},
    {"reward",  FINDS,  "a quest is done, or a new level",      {{ 50, 140,110}, {110, 200,130}, {200, 255,200}, { 80, 110, 90}}},
    {"move",    MENUS,  "one step in a menu",                   {{ 90, 255, 30}, {  0, 200, 30}}},
    {"held",    MENUS,  "each further one while it is held",    {{  0, 210, 38}}},
    {"press",   MENUS,  "a button in our menus",                {{220, 255, 45}, {140, 130, 45}}},
    {"back",    MENUS,  "back, or closed",                      {{190,   0, 45}, { 90,   0, 30}}},
    {"end",     MENUS,  "nothing more in that direction (not used yet)",       {{150,   0, 45}}},
    {"refused", MENUS,  "not possible, in our menus",           {{230,   0, 55}, {  0,   0, 60}, {230,   0, 55}}},
    {"done",    MENUS,  "it worked",                            {{  0, 190, 40}, {  0,   0, 60}, {170, 255, 65}}},
};
inline int steps(const Pattern& p) { int n = 0; while (n < 6 && p.step[n].ms) n++; return n; }
inline int length(const Pattern& p) { int t = 0; for (int i = 0; i < steps(p); i++) t += p.step[i].ms; return t; }
inline unsigned char scaled(int v, int percent) { int r = v * percent / 100; return (unsigned char)(!v || percent <= 0 ? 0 : r < 1 ? 1 : r > 255 ? 255 : r); }
// percent: 100 as in the table. What is not zero stays at least 1.
inline int scale(const Pattern& p, int percent, AddonRumble* out) { int n = steps(p); for (int i = 0; i < n; i++) out[i] = {scaled(p.step[i].low, percent), scaled(p.step[i].high, percent), p.step[i].ms}; return n; }
}
