// texlod: an object that has hardly moved does not have its textures sorted by distance again.
// The client keeps for every texture of every object a place and a radius, to know which textures to load in full. It sorts them anew at every movement, also for each mesh of a particle effect in each frame, for all its textures. Nearly all of this work comes from particle effects: where there are few, nothing is to be gained.
// We stand in the class tables of the materials, before the function that hands a new place to all textures of one object. If every one of them rests (threads.h), nothing is done; else the client's function does all its work as ever.
// Shared: the entries belong to the texture manager and other threads add and remove them, so we read them under the manager's own lock, the one the client's function takes for each texture. No lock of ours, and never one inside another that the client would not take itself.
// The change of the tables is one aligned pointer, so a thread sees either the client's function or ours.
#pragma once
#include "threads.h"
namespace tweak { namespace texlod {
struct Entry { void* table; int place; float a, b, radius; };                                                 // of one texture of one object. place: its row in the manager's list of places, -1 before it has one
struct Places { char* rows; };                                                                                // 20 bytes a row, first x, y, z
struct Manager { char* data; int pad; Places places; };                                                       // data+0xAC the lock, data+0x44 the entries
struct List { void* table; int* at; unsigned n; };                                                            // which entries one object has; -1: none
static volatile LONG g_here;                                                                                 // threads of the client in here right now: a count of our own, so that no other switch can keep this one from ending
struct Here { Here() { InterlockedIncrement(&g_here); } ~Here() { InterlockedDecrement(&g_here); } };
static bool left() { Sleep(50); for (int i = 0; i < 200; i++) { if (!g_here) { Sleep(20); return true; } Sleep(5); } return false; } // once the tables are back nobody new comes in, so one moment at zero is enough; the last wait is for the few instructions after the count
typedef void(__stdcall *Move)(List*, Manager*, const float* place, float radius);
static Move g_was; static void** g_slot[8]; static int g_slots; static volatile unsigned g_seen, g_rest;          // the two counters are only for the log; a lost count does not matter
static bool rest(const List* l, const Manager* m, const float* now, float radius) {
    if (!l->n || !l->at || !m || !m->data) return false; auto lock = (CRITICAL_SECTION*)(m->data + 0xAC); bool all = true; EnterCriticalSection(lock);
    Entry** e = *(Entry***)(m->data + 0x44); const char* rows = m->places.rows;
    if (!e || !rows) all = false; else for (unsigned i = 0; i < l->n && all; i++) if (int k = l->at[i]; k != -1) { const Entry* t = e[k]; all = t && t->place >= 0 && threads::rests((const float*)(rows + t->place * 20), t->radius, now, radius); }
    LeaveCriticalSection(lock); return all;
}
__attribute__((force_align_arg_pointer)) static void __stdcall onMove(List* l, Manager* m, const float* place, float radius) { Here here; g_seen = g_seen + 1; if (rest(l, m, place, radius)) g_rest = g_rest + 1; else g_was(l, m, place, radius); }
static bool can(char* why, int size) {
    using namespace patch; static bool looked; if (!looked) { looked = true; HMODULE m = client();
        U8 *f = only(m, "55 8B EC 83 E4 F8 51 53 8B 5D 08 56 57 33 FF 39 7B 08 76 45 8B 43 04 8D 34 B8 85 F6 75 16 6A 01 6A 18 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 10 8B 06 83 F8 FF 74 18 8B 4D 10 F3 0F 10 45 14 51 51 F3 0F 11 04 24 50 8B 45 0C E8 ?? ?? ?? ?? 47 3B 7B 08 72 BB 5F 5E 5B 8B E5 5D C2 10 00"), *g = f ? target(f + 0x4E) : 0; // all textures of an object, and one of them
        if (g && same(g, "55 8B EC 83 EC 1C 56 57 8B F8 8B 45 10") && same(g + 0x43, "8B 07 05 AC 00 00 00 89 45 F8 74 07 50 FF 15 ?? ?? ?? ?? 8B 17 8B 42 44 8B 4D 08 8D 34 88") && same(g + 0x7F, "8B 36 F3 0F 10 45 0C 8B 17 8B 4D 10 F3 0F 11 46 10") && same(g + 0x9E, "83 C7 08 89 55 E8 E8")) if (U8* h = target(g + 0xA4); h && same(h + 0x42, "8B 46 04 8B 17 0F 28 03 8D 0C 80 8D 04 8A F3 0F 11 00 0F C6 C0 09 0F 13 40 04")) {
            auto nt = (IMAGE_NT_HEADERS*)(g_base + ((IMAGE_DOS_HEADER*)g_base)->e_lfanew); auto s = IMAGE_FIRST_SECTION(nt); bool odd = false;
            for (int i = 0; i < nt->FileHeader.NumberOfSections; i++) if (!memcmp(s[i].Name, ".rdata", 7)) for (U8 **p = (U8**)(g_base + s[i].VirtualAddress) + 2, **e = p + s[i].Misc.VirtualSize / 4 - 4; p < e; p++) if (*p == f) { if (g_slots == 8 || !code(p[-1], 4) || !code(p[-2], 4) || !code(p[1], 4)) odd = true; else g_slot[g_slots++] = (void**)p; } // the third place of the table of each kind of material
            if (odd || !g_slots) g_slots = 0; else g_was = (Move)f; } }
    if (g_was) snprintf(why, size, "found in %d kinds of material", g_slots); else snprintf(why, size, "this client is not as expected"); return g_was != 0;
}
static bool lead(bool on) { bool ok = true; for (int i = 0; i < g_slots; i++) { DWORD o; if (!VirtualProtect(g_slot[i], 4, PAGE_READWRITE, &o)) { ok = false; continue; } InterlockedExchangePointer(g_slot[i], on ? (void*)onMove : (void*)g_was); VirtualProtect(g_slot[i], 4, o, &o); } return ok; }
static bool set(bool on) { if (on) { g_seen = g_rest = 0; if (lead(true)) return true; } bool ok = lead(false); ok = left() && ok; return ok && !on; } // off: only true once no thread of the client is in here any more
static int tell(char* o, int size) { unsigned a = g_seen, r = g_rest; return snprintf(o, size, "moves %u, resting %u", a, r); }
} }
