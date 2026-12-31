// The steps of src/wells.h against a game whose thread answers late or never: nothing waits, what was given up does not happen afterwards, and one press is one journey.
#include <windows.h>
#include <initializer_list>
#include "../src/wells.h"
static int g_bad, g_went; static void (*g_f)(); static bool g_reach = true; static char g_said[300];
static void say(const char* f, ...) { snprintf(g_said, sizeof g_said, "%s", f); }
static void ck(const char* what, bool ok) { printf("%s %s\n", ok ? "ok  " : "FAIL", what); if (!ok) g_bad++; }
static bool later(void (*f)(), HWND) { if (g_reach) g_f = f; return g_reach; } static void game() { auto f = g_f; g_f = 0; if (f) f(); }
static char g_me[0x500], g_box[0x200], g_wells[0x28]; static void* __fastcall who(void*, void*) { return g_me; } static void __stdcall gone(void*, const wells::Id*) { g_went++; } static int __cdecl price(int) { return 7; }
static bool file(const char* s) { char b[600] = ""; if (FILE* f = fopen(wells::g_file, "rb")) { b[fread(b, 1, sizeof b - 1, f)] = 0; fclose(f); } return strstr(b, s) != 0; }
int main() {
    static void* vt[5]; static void* obj = vt; static void** world = &obj; vt[4] = (void*)who; *(unsigned*)(g_wells + 0x1C) = 7001; *(char**)(g_me + 0x390) = g_wells; *(char**)(g_me + 0x394) = g_wells + 0x28; *(char**)(g_me + 0x448) = g_box; g_box[0x16C] = 1;
    wells::start("wellsteps.xml", say); wells::g_found = true; wells::g_world = (void***)&world; wells::g_go = gone; wells::g_price = price; DWORD t = GetTickCount(); auto step = [&](DWORD at, bool may = true) { wells::step(t + at, may, later, 0); };
    LARGE_INTEGER a, b, f; QueryPerformanceFrequency(&f); double most = 1e9; for (int round = 0; round < 5; round++) { wells::travel(7001); QueryPerformanceCounter(&a); step(0); step(4); QueryPerformanceCounter(&b); double ms = (b.QuadPart - a.QuadPart) * 1e3 / f.QuadPart; if (ms < most) most = ms; step(5, false); g_f = 0; }
    printf("     a step while the game's thread stands: %.3f ms\n", most); ck("nothing waits for the game's thread", most < 5 && !g_went);
    wells::travel(7001); step(0); wells::travel(7001); wells::travel(7002); step(900); game(); step(904); step(908); game(); ck("one journey at a time, and once", g_went == 1 && strstr(g_said, "handed to the game"));
    wells::g_lastAt = GetTickCount(); wells::travel(7001); step(910); game(); ck("a double click is one journey", g_went == 1); wells::g_lastAt -= 5000; wells::travel(7001); step(0); game(); game(); step(4); ck("later the same well again", g_went == 2);
    wells::g_gone = false; wells::travel(7001); step(0); step(1500); game(); step(1504); ck("the game's thread comes too late: no journey any more", g_went == 2 && strstr(g_said, "did not answer")); wells::travel(7001); step(0); step(4, false); game(); step(8); ck("the world is left meanwhile: none", g_went == 2);
    wells::ask(5, 3030); step(0); step(400); ck("the list: no answer yet, no file", !file("n=")); wells::travel(7001); game(); step(404); ck("the list, also after a long frame", file("n=\"5\" p=\"3030\" ok=\"1\"")); game(); step(408); ck("a press meanwhile is not lost", g_went == 3);
    wells::ask(6, 3030); step(0); step(3000); ck("no answer at all: said so in time", file("n=\"6\" p=\"3030\" ok=\"0\"")); game(); step(3004); ck("and a late one changes nothing", file("n=\"6\" p=\"3030\" ok=\"0\"")); g_reach = false; wells::ask(8, 3030); step(0); ck("no way to the game's thread: said so", file("n=\"8\" p=\"3030\" ok=\"0\""));
    DeleteFileA("wellsteps.xml"); return g_bad != 0;
}
