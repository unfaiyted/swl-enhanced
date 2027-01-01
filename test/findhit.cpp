// Which part of a button takes the mouse? The client's own search for the clip under the pointer (0x126F420 for clips, 0x12CDAB0 for texts, 0x13316D0 "has it handlers?"), run from the file with clips made up by us. Only places on the screen and "is the point inside this drawing?" are ours. What it says is what test/ui/Strict.as does for our browser test. usage: findhit.exe <client>
#include <windows.h>
#include <stdio.h>
#include <string.h>
typedef unsigned char U8; static U8* g_b; static U8* at(unsigned a) { return g_b + a - 0x400000; } template <class T> static T& in(void* p, int o) { return *(T*)((U8*)p + o); }
static int g_bad; static void ck(const char* w, bool ok) { printf("%s findhit: %s\n", ok ? "ok  " : "FAIL", w); g_bad |= !ok; }
struct Box { float x0, y0, x1, y1; bool has(const float* p) const { return p[0] >= x0 && p[0] < x1 && p[1] >= y0 && p[1] < y1; } };
struct Clip { alignas(16) U8 c[0x200]; U8 avm[0x140], thing[0x60]; Box own; struct { Clip* c; int a, b; } kids[8]; int n; }; // c: the character, its script's side at +0x200; thing: the script's object, which knows of its handlers
struct Found { void* who; float x, y; void* but; bool all; U8 pad[3]; int mouse; };
static __attribute__((thiscall)) bool place(void*, float* to, const float* from, int, int) { to[0] = from[0]; to[1] = from[1]; return true; } // everything lies at 0, 0
static __attribute__((thiscall)) bool drawn(void* d, const float* p, int, void*) { return ((Box*)d)->has(p); } static __attribute__((thiscall)) bool letters(void* c, const float* p, int) { return ((Clip*)c)->own.has(p); }
static __attribute__((thiscall)) int yes(void*, int, int) { return 1; } static __attribute__((thiscall)) void nothing(void*, void*, void*, int) {}
static void* g_clip[0x92]; static void* g_text[0x92]; static U8 g_root[0x40], g_def[0x100], g_doc[0x100];
static void make(Clip& c, bool text, Box own = {0, 0, 0, 0}) {
    memset(&c, 0, sizeof c); c.own = own; in<void*>(c.c, 0) = text ? g_text : g_clip; in<void*>(c.c, 0x10) = g_root; in<WORD>(c.c, 0x3E) = text ? 0x4000 : 0x4400; if (text) { in<void*>(c.c, 0x80) = g_doc; in<void*>(c.c, 0x7C) = g_def; return; }
    c.c[0x41] = 0x200 / 4; in<void*>(c.avm, 0) = at(0x1847340); in<void*>(c.avm, 4) = at(0x18472E8); in<void*>(c.avm, 0x10) = c.c; in<void*>(c.avm, 0x18) = at(0x1847258); in<int>(c.avm, 0xEC) = -1; in<void*>(c.avm, 0xF0) = c.thing; in<DWORD>(c.c, 0x68) = 0x10; in<void*>(c.c, 0x7C) = c.kids; if (own.x1 > 0) in<void*>(c.c, 0xA8) = &c.own;
}
static void put(Clip& p, Clip& c) { p.kids[p.n++].c = &c; in<int>(p.c, 0x80) = p.n; in<void*>(c.c, 0x20) = p.c; } static void hear(Clip& c) { in<WORD>(c.thing, 0x38) = 1; }
static void* ask(Clip& root, float x, float y, bool all = false) { Found f = {}; f.all = all; float p[2] = {x, y}; int r = ((int(__thiscall*)(void*, float*, Found*))((void**)in<void*>(root.c, 0))[0xE8 / 4])(root.c, p, &f); return r == 1 ? f.who : 0; }
int main(int c, char** v) {
    setvbuf(stdout, 0, _IONBF, 0); g_b = c > 1 ? (U8*)LoadLibraryExA(v[1], 0, DONT_RESOLVE_DLL_REFERENCES) : 0; if (!g_b) { printf("FAIL cannot map it: %lu\n", GetLastError()); return 1; }
    auto nt = (IMAGE_NT_HEADERS*)(g_b + ((IMAGE_DOS_HEADER*)g_b)->e_lfanew); DWORD by = (DWORD)g_b - 0x400000, o; auto s = IMAGE_FIRST_SECTION(nt); for (int i = 0; i < nt->FileHeader.NumberOfSections; i++) VirtualProtect(g_b + s[i].VirtualAddress, s[i].Misc.VirtualSize, PAGE_EXECUTE_READWRITE, &o);
    auto& d = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_BASERELOC]; bool moved = *(DWORD*)at(0x183AFE8 + 0xE8) == 0x126F420 && by; if (moved) for (U8 *p = g_b + d.VirtualAddress, *e = p + d.Size; p < e && in<DWORD>(p, 4);) { DWORD page = in<DWORD>(p, 0), size = in<DWORD>(p, 4); for (DWORD i = 8; i + 2 <= size; i += 2) { WORD w = in<WORD>(p, i); if (w >> 12 == 3) *(DWORD*)(g_b + page + (w & 0xFFF)) += by; } p += size; }
    const struct { unsigned at; const char* b; int n; } is[] = {{0x126F420, "\x55\x8B\xEC\x8B\x45\x08\x53\x8B\x5D\x0C", 10}, {0x12CDAB0, "\x55\x8B\xEC\x83\xEC\x08\x56\x57\x8B\x7D\x0C", 11}, {0x13316D0, "\x56\x8B\xF1\x8B\x46\x18\x8B\x50\x7C", 9}, {0x128B5C0, "\x53\x8B\xDC\x83\xEC\x08", 6}}; bool same = true; for (auto& i : is) same &= !memcmp(at(i.at), i.b, i.n);
    ck("the client's places", same && *(void**)at(0x183AFE8 + 0xE8) == at(0x126F420) && *(void**)at(0x183EFF0 + 0xE8) == at(0x12CDAB0)); if (g_bad) { printf("FAIL\n"); return 1; }
    auto jump = [](unsigned a, const void* to) { *at(a) = 0xE9; *(int*)(at(a) + 1) = (int)((U8*)to - at(a) - 5); }; jump(0x126E400, (void*)place); jump(0x126D8C0, (void*)place); jump(0x1287ED0, (void*)drawn); jump(0x128B480, (void*)nothing); *at(0x1195276) = 0xC3; // places, the drawing, masks, and its look at the stack
    memcpy(g_clip, at(0x183AFE8), sizeof g_clip); memcpy(g_text, at(0x183EFF0), 0x1D0); g_clip[0x13C / 4] = (void*)yes; g_text[0xE4 / 4] = (void*)letters; g_root[0x10] = 1; in<void*>(g_root, 8) = g_root; // 1: ActionScript 2

    const Box card = {0, 0, 264, 296}; static Clip root, k, ground, pic, hit, words, tick, mark; auto fresh = [&] { make(root, false); make(k, false); make(ground, false, card); make(pic, false, {12, 12, 252, 140}); make(hit, false, card); make(words, true, {14, 150, 250, 176}); make(tick, false, {10, 244, 254, 290}); make(mark, false, {14, 249, 30, 265}); };
    fresh(); put(root, k); put(k, ground); put(k, pic); put(k, words); put(k, hit); hear(k);
    ck("a card with its handlers, and every ground in clips of their own: nothing of them counts", !ask(root, 100, 60) && !ask(root, 5, 290) && !ask(root, 200, 220)); ck("only its words do", ask(root, 100, 160) == k.c); ck("with \"all\" everything is there", ask(root, 100, 60, true) != 0);
    hear(hit); ck("a clip in it with handlers counts, and the click is the card's", ask(root, 100, 60) == k.c);
    fresh(); make(k, false, card); put(root, k); put(k, pic); put(k, words); hear(k); ck("drawn into the card itself: all of it counts", ask(root, 1, 1) == k.c && ask(root, 100, 60) == k.c && ask(root, 100, 160) == k.c && ask(root, 263, 295) == k.c && !ask(root, 265, 10));
    put(k, tick); put(tick, mark); ck("clips without handlers over it change nothing", ask(root, 20, 255) == k.c); hear(tick); ck("with handlers of its own the inner one still gives way to the card", ask(root, 20, 255) == k.c);
    fresh(); make(words, true, {14, 150, 300, 176}); put(root, hit); hear(hit); put(root, words); ck("a text over it that is not part of it takes nothing away", ask(root, 100, 160) == hit.c);
    { static U8 doc[0x100]; in<void*>(g_doc, 0xA4) = doc; doc[0x80] = 2; ck("one that can be selected does", ask(root, 100, 160) == words.c); in<void*>(g_doc, 0xA4) = 0; }
    fresh(); make(k, false, card); make(hit, false, card); put(root, k); put(root, hit); hear(k); ck("a clip without handlers that lies over the card takes nothing away", ask(root, 100, 60) == k.c); hear(hit); ck("one with handlers does: the upper one wins", ask(root, 100, 60) == hit.c); in<WORD>(hit.c, 0x3E) &= ~0x4000; ck("unless it is not visible", ask(root, 100, 60) == k.c); in<WORD>(hit.c, 0x3E) |= 0x4000; in<DWORD>(hit.c, 0x68) |= 0x800; ck("or has hitTestDisable", ask(root, 100, 60) == k.c);
    fresh(); make(k, false, card); put(root, k); put(k, words); ck("without handlers there is nothing for the mouse", !ask(root, 100, 60) && !ask(root, 100, 160)); hear(k); in<DWORD>(k.c, 0x68) |= 0x800; ck("a card with hitTestDisable neither", !ask(root, 100, 60));
    printf(g_bad ? "FAIL\n" : "PASS\n"); return g_bad;
}
