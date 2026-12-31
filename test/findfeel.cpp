// addons/rumble in the installed client: are its two places there, and do the client's own shake (0x4E37F0, begun by its own 0x4E3610) and its own way of showing results (0xA05330, 0xA05B80) tell us what we read? The abilities are made up. No game. test/feel.sh
#include <windows.h>
#include <stdio.h>
#include <math.h>
#include "../addons/rumble/site.h"
static int bad; static void ck(const char* n, bool ok) { printf("%s %s\n", ok ? "ok  " : "FAIL", n); fflush(stdout); bad |= !ok; }
static char* g_b; static char* a(unsigned x) { return g_b + x - 0x400000; } template <class T> static T& at(char* p, int o) { return *(T*)(p + o); }
static int shakes, power, blows, crits; static float length_, fade_, share_, amount_;
static void onShake(int p, float l, float f, float s) { shakes++; power = p; length_ = l; fade_ = f; share_ = s; } static void onBlow(float v, bool c) { blows++; crits += c; amount_ = v; }
static int g_shown; static __attribute__((naked)) void shown() { __asm__("incl %0; ret $4" : "+m"(g_shown)); } // stands for the client's function that shows a result, which would need the whole game
static char g_cmd[0x300], g_who[0x400], g_store[0x48 * 8];
static void result(int i, float v, bool crit, int kind, unsigned whom) { char* r = g_store + i * 0x48; memset(r, 0, 0x48); at<float>(r, 0) = v; at<int>(r, 12) = kind; at<bool>(r, 0x15) = crit; at<unsigned>(r, 0x40) = 0xC350; at<unsigned>(r, 0x44) = whom; }
static void flush() { char* f = a(0xA05330); __asm__ volatile("pushl $0x13; call *%%eax" : "+a"(f) : "D"(g_cmd) : "ecx", "edx", "memory", "cc"); }
int main(int c, char** v) { setvbuf(stdout, 0, _IONBF, 0); g_b = c > 1 ? (char*)LoadLibraryExA(v[1], 0, DONT_RESOLVE_DLL_REFERENCES) : 0; if (!g_b) { printf("FAIL cannot map it: %lu\n", GetLastError()); return 1; } HMODULE m = (HMODULE)g_b; DWORD o;
    { auto nt = (IMAGE_NT_HEADERS*)(g_b + ((IMAGE_DOS_HEADER*)g_b)->e_lfanew); auto& d = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_BASERELOC]; DWORD by = (DWORD)g_b - 0x400000; auto sec = IMAGE_FIRST_SECTION(nt); for (int i = 0; i < nt->FileHeader.NumberOfSections; i++) VirtualProtect(g_b + sec[i].VirtualAddress, sec[i].Misc.VirtualSize, PAGE_EXECUTE_READWRITE, &o); // as in findthreads.cpp: it was not moved to where it lies now
      if (*(DWORD*)a(0x195EA1C) != (DWORD)a(0x4E37F0)) for (char *p = g_b + d.VirtualAddress, *e = p + d.Size; p < e;) { auto r = (IMAGE_BASE_RELOCATION*)p; if (!r->SizeOfBlock) break; WORD* w = (WORD*)(r + 1); for (DWORD i = 0; i < (r->SizeOfBlock - 8) / 2; i++) if (w[i] >> 12 == IMAGE_REL_BASED_HIGHLOW) *(DWORD*)(g_b + r->VirtualAddress + (w[i] & 0xFFF)) += by; p += r->SizeOfBlock; } }
    auto open = [&](char* p, int n) { VirtualProtect(p, n, PAGE_EXECUTE_READWRITE, &o); };
    { open(a(0x4E37F0), 16); a(0x4E37F0)[3] ^= 1; ck("another client, shakes: says so", !site::startShake(m, onShake)); a(0x4E37F0)[3] ^= 1; open(a(0xA05150), 16); a(0xA05150)[3] ^= 1; ck("another client, blows: says so", !site::startBlow(m, onBlow)); a(0xA05150)[3] ^= 1; }
    void** slot = (void**)a(0x195EA1C); void* was = *slot; unsigned char calls[3][5]; const unsigned AT[3] = {0xA05358, 0xA05CB5, 0xA05D9B}; for (int i = 0; i < 3; i++) memcpy(calls[i], a(AT[i]), 5);
    bool s = site::startShake(m, onShake); ck("the shake is found", s && site::g_slot == slot && (char*)site::g_far == a(0x4E3510)); if (!s) { puts("FAIL findfeel"); TerminateProcess(GetCurrentProcess(), 1); }
    { alignas(16) static char sh[0x80]; static char weak[16]; at<void*>(sh, 0) = slot; at<char*>(sh, 8) = weak; at<float>(sh, 0x20) = at<float>(sh, 0x24) = 1; alignas(16) float pos[4] = {1, 2, 3, 0}, turn[4] = {0, 0, 0, 1}; auto begin = [&](float d, float f, int p) { ((void(__stdcall*)(char*, float, float, int))a(0x4E3610))(sh, d, f, p); };
      typedef bool(__thiscall * F)(char*, float, float*, float*); bool moved = false; auto frame = [&] { float x = pos[0]; bool r = ((F)*slot)(sh, .016f, pos, turn); moved |= pos[0] != x; return r; };
      site::g_left = 0; ck("at rest: nothing", !frame() && !shakes); begin(1.5f, .5f, 3); bool on = frame(); printf("     power %d, %.2f s, fades in %.2f, %.2f of it, the picture moved %d\n", power, length_, fade_, share_, moved); ck("the client's own shake is told, once, with its power, length and fading", on && moved && shakes == 1 && power == 3 && fabsf(length_ - 1.484f) < .01f && fabsf(fade_ - .5f) < .01f && share_ > .02f);
      for (int i = 0; i < 40; i++) frame(); ck("and not again while it goes on", shakes == 1); begin(2, .5f, 4); frame(); ck("a stronger one on top is", shakes == 2 && power == 4); int n = 0; while (frame() && n++ < 500) {} ck("it ends", n > 100 && n < 140 && shakes == 2); }
    ck("the blows are found", site::startBlow(m, onBlow)); site::swlpad_blowWas = (void*)shown; // our function goes on to the stand-in
    { at<char*>(g_cmd, 0x34) = g_who; at<unsigned>(g_who, 4) = 0xC350; at<unsigned>(g_who, 8) = 1; at<bool>(g_who, 0x32B) = true; at<bool>(g_who, 0x24) = false; at<char*>(g_cmd, 0x120) = at<char*>(g_cmd, 0x124) = g_store; at<char*>(g_cmd, 0x128) = g_store + sizeof g_store;
      auto news = [&](float v, bool crit) { static char r[0x48]; char* keep = g_store + 7 * 0x48; result(7, v, crit, 0, 9); memcpy(r, keep, 0x48); ((void(__stdcall*)(char*, char*))a(0xA05B80))(g_cmd, r); };
      news(120, false); news(300, true); ck("before it lands: put aside by the client, nothing is felt", !blows && at<char*>(g_cmd, 0x124) - g_store == 2 * 0x48);
      at<bool>(g_cmd, 0x212) = true; char* end = at<char*>(g_cmd, 0x124); for (char* r = g_store; r < end; r += 0x48) { at<char*>(r, 0x2C) = at<char*>(r, 0x30) = 0; } flush(); ck("it lands: both, one critical", blows == 2 && crits == 1 && amount_ == 300 && g_shown == 2); at<char*>(g_cmd, 0x124) = g_store;
      news(50, false); ck("one that comes after it landed", blows == 3 && amount_ == 50 && g_shown == 3);
      auto alone = [&](float v, int kind, unsigned whom) { int b = blows; result(0, v, false, kind, whom); at<char*>(g_cmd, 0x124) = g_store + 0x48; flush(); at<char*>(g_cmd, 0x124) = g_store; return blows - b; };
      ck("not: missed, healed, at yourself", !alone(0, 0, 9) && !alone(80, 2, 9) && !alone(80, 0, 1) && alone(80, 8, 9)); at<bool>(g_who, 0x32B) = false; ck("not: somebody else's", !alone(80, 0, 9)); }
    ck("stops, and the client is as it was", site::stop() && *slot == was && !memcmp(calls[0], a(AT[0]), 5) && !memcmp(calls[1], a(AT[1]), 5) && !memcmp(calls[2], a(AT[2]), 5));
    puts(bad ? "FAIL findfeel" : "PASS findfeel"); fflush(stdout); TerminateProcess(GetCurrentProcess(), bad); }
