// A game with an overlay in it that hooks as Steam's does, for test/twohooks.sh. One file, three programs: the game (nothing defined), a dxgi.dll that draws nothing (-DDXGI) with that overlay in it, and a core that only counts (-DCORE).
// What was read in Steam's own overlay (32 bit, of 2026-12-21): after each CreateSwapChain it looks at the table of the new swap chain, and writes a jump over the first bytes of the function it finds there for Present, unless one is there already. The way to the real one is kept in ONE place for all. So with a second swap chain it found our function in the table, and then the real Present was ours, which leads to dxgi's, which leads to the overlay, and so on until the stack was full.
#include <windows.h>
#include <dxgi1_2.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#if defined(CORE)
#include "../src/host.h"
static void (*g_count)(); static void present(IDXGISwapChain*) { g_count(); } static bool holds(int) { return false; } static bool stop() { return true; }
static const Core g_core = {SWLPAD_ABI, "stand-in", 0, present, holds, stop};
extern "C" __declspec(dllexport) const int swlpad_abi = SWLPAD_ABI;
extern "C" __declspec(dllexport) const Core* swlpad_start(const Host*) { g_count = (void (*)())(void*)GetProcAddress(GetModuleHandleA(0), "corePicture"); return g_count ? &g_core : 0; }
#elif defined(DXGI)
// ---------- dxgi: tables with functions in them, and functions that begin as Windows' do
struct Thing { void** table; }; static void *g_chain[40], *g_factory[40];
extern "C" { __declspec(dllexport) volatile LONG shown, shown1, overlay; HRESULT __stdcall show(void*, UINT, UINT) { shown++; return S_OK; } HRESULT __stdcall show1(void*, UINT, UINT, const DXGI_PRESENT_PARAMETERS* p) { if (!p) return E_INVALIDARG; shown1++; return S_OK; } }
#define AS_WINDOWS(name, work) __asm__(".globl _" #name "\n_" #name ": .byte 0x8B,0xFF\n push %ebp\n .byte 0x8B,0xEC\n pop %ebp\n jmp " work "\n"); extern "C" void name();
AS_WINDOWS(chainPresent, "_show@12") AS_WINDOWS(chainPresent1, "_show1@16") AS_WINDOWS(factoryCreate, "_make@16")
static bool g_old; static HRESULT __stdcall ask(Thing* t, REFIID, void** o) { if (g_old) { *o = 0; return E_NOINTERFACE; } *o = t; return S_OK; } static ULONG __stdcall ref(void*) { return 1; } static HRESULT __stdcall no() { return E_FAIL; }
extern "C" HRESULT __stdcall make(void*, IUnknown*, DXGI_SWAP_CHAIN_DESC*, Thing** o) { Thing* t = new Thing; t->table = g_chain; *o = t; return S_OK; }
// ---------- the overlay
struct Way { BYTE* at; BYTE* code; }; static Way g_ways[16]; static int g_hooked;
static int length(const BYTE* c) { // of an instruction a function of ours can begin with
    if ((c[0] >= 0x50 && c[0] <= 0x5F) || c[0] == 0x90) return 1; if (c[0] == 0x8B && c[1] == 0xFF) return 2; if ((c[0] == 0x89 || c[0] == 0x8B) && c[1] >= 0xC0) return 2; if ((c[0] == 0x8B || c[0] == 0x89) && (c[1] & 0xC7) == 0x44 && c[2] == 0x24) return 4; if ((c[0] == 0x8B || c[0] == 0x89) && (c[1] & 0xC0) == 0x40) return 3; if (c[0] == 0x83 && c[1] >= 0xC0) return 3; if (c[0] == 0x81 && c[1] >= 0xC0) return 6; if (c[0] == 0x64 && c[1] == 0xA1) return 6; if (c[0] == 0x64 && c[1] == 0x8B && (c[2] & 0xC7) == 5) return 7; if (c[0] == 0xA1) return 5; if (c[0] == 0x8B && (c[1] & 0xC7) == 5) return 6; if (c[0] == 0x83 && c[1] == 0x3D) return 7; if (c[0] == 0x31 || c[0] == 0x33 || c[0] == 0x85) return 2; return 0; }
static bool hooked(void* f) { for (int i = 0; i < g_hooked; i++) if (g_ways[i].at == f) return true; return *(BYTE*)f == 0xE9; }
static void hook(void* f, void* to, void* volatile* real) {
    BYTE* c = (BYTE*)f; *real = 0; int n = 0; while (n < 5) { const int k = length(c + n); if (!k) { printf("the stand-in does not know how this function begins: %02x %02x %02x\n", c[n], c[n + 1], c[n + 2]); fflush(stdout); ExitProcess(9); } n += k; }
    BYTE* w = (BYTE*)VirtualAlloc(0, 64, MEM_COMMIT, PAGE_EXECUTE_READWRITE); memcpy(w, c, n); w[n] = 0xE9; *(int*)(w + n + 1) = (int)(c + n - (w + n + 5)); g_ways[g_hooked++] = {c, w}; *real = w;
    DWORD o; VirtualProtect(c, 5, PAGE_EXECUTE_READWRITE, &o); c[0] = 0xE9; *(int*)(c + 1) = (int)((BYTE*)to - (c + 5)); VirtualProtect(c, 5, o, &o); }
typedef HRESULT (__stdcall *P)(void*, UINT, UINT); typedef HRESULT (__stdcall *P1)(void*, UINT, UINT, const DXGI_PRESENT_PARAMETERS*); typedef HRESULT (__stdcall *C)(void*, IUnknown*, DXGI_SWAP_CHAIN_DESC*, Thing**);
static void *volatile g_realP, *volatile g_realP1, *volatile g_realC;
static HRESULT __stdcall ovPresent(void* s, UINT i, UINT f) { InterlockedIncrement(&overlay); volatile HRESULT r = ((P)g_realP)(s, i, f); return r; }
static HRESULT __stdcall ovPresent1(void* s, UINT i, UINT f, const DXGI_PRESENT_PARAMETERS* p) { volatile HRESULT r = ((P1)g_realP1)(s, i, f, p); return r; }
static HRESULT __stdcall ovCreate(void* f, IUnknown* d, DXGI_SWAP_CHAIN_DESC* q, Thing** o) { const HRESULT r = ((C)g_realC)(f, d, q, o); if (r >= 0 && *o) { if (!hooked((*o)->table[8])) hook((*o)->table[8], (void*)ovPresent, &g_realP); if (!hooked((*o)->table[22])) hook((*o)->table[22], (void*)ovPresent1, &g_realP1); } return r; }
#pragma clang diagnostic ignored "-Wdll-attribute-on-redeclaration"
extern "C" __declspec(dllexport) HRESULT WINAPI CreateDXGIFactory(REFIID, void** o) {
    static bool once; if (!once) { once = true; for (int i = 0; i < 40; i++) g_chain[i] = g_factory[i] = i == 0 ? (void*)ask : i < 3 ? (void*)ref : (void*)no; g_chain[8] = (void*)chainPresent; g_chain[22] = (void*)chainPresent1; g_factory[10] = (void*)factoryCreate; if (!getenv("NO_OVERLAY")) hook((void*)factoryCreate, (void*)ovCreate, &g_realC); g_old = getenv("OLD_DXGI"); }
    Thing* f = new Thing; f->table = g_factory; *o = f; return S_OK; }
extern "C" __declspec(dllexport) void somebodyElse() { Thing* t; ((C)(void*)factoryCreate)(0, 0, 0, &t); } // a swap chain that does not come through the table of the factory
BOOL WINAPI DllMain(HINSTANCE, DWORD, void*) { return TRUE; }
#else
// ---------- the game. twohooks.exe <how> [pictures]
extern "C" __declspec(dllimport) DWORD WINAPI ReportFault(void*, DWORD);
static volatile LONG g_core; extern "C" __declspec(dllexport) void corePicture() { g_core++; }
typedef HRESULT (STDMETHODCALLTYPE *Pr)(IDXGISwapChain*, UINT, UINT); static Pr g_below; static volatile LONG g_table; static HRESULT STDMETHODCALLTYPE inTable(IDXGISwapChain* s, UINT i, UINT f) { g_table++; volatile HRESULT r = g_below(s, i, f); return r; }
int main(int c, char** v) {
    setvbuf(stdout, 0, _IONBF, 0); const char* how = c > 1 ? v[1] : "one"; const int n = c > 2 ? atoi(v[2]) : 200; if (c > 99) ReportFault(0, 0); auto is = [&](const char* s) { return !strcmp(how, s); };
    for (int i = 0; i < 100; i++) { Sleep(50); char b[64]; FILE* f = fopen("swlpad.log", "rb"); bool up = false; if (f) { static char t[20000]; t[fread(t, 1, sizeof t - 1, f)] = 0; fclose(f); up = strstr(t, "core: started"); } if (up) break; (void)b; }
    HMODULE d = GetModuleHandleA("dxgi.dll"); auto at = [&](const char* s) { return (volatile LONG*)(void*)GetProcAddress(d, s); }; if (!at("shown")) { printf("the stand-in for dxgi is not in use\n"); return 8; } volatile LONG *shown = at("shown"), *shown1 = at("shown1"), *overlay = at("overlay");
    IDXGIFactory* f = 0; CreateDXGIFactory(__uuidof(IDXGIFactory), (void**)&f); DXGI_SWAP_CHAIN_DESC q = {}; IDXGISwapChain* s = 0; f->CreateSwapChain(0, &q, &s);
    auto draw = [&](const char* what) { const LONG a = *shown + *shown1, o = *overlay, k = g_core, t = g_table; for (int i = 0; i < n; i++) s->Present(0, 0); printf("%s: %d pictures, %ld shown, %ld drawn on by us, %ld by the overlay, %ld by one in the table\n", what, n, *shown + *shown1 - a, g_core - k, *overlay - o, g_table - t); };
    if (is("cost")) { LARGE_INTEGER z, a, b; QueryPerformanceFrequency(&z); double best = 1e9; for (int k = 0; k < 15; k++) { QueryPerformanceCounter(&a); for (int i = 0; i < 2000000; i++) s->Present(0, 0); QueryPerformanceCounter(&b); const double t = (b.QuadPart - a.QuadPart) * 1e9 / z.QuadPart / 2000000; if (t < best) best = t; } printf("one Present with nothing in it: %.1f ns\n", best); return 0; }
    draw("the first"); auto table = [&](IDXGISwapChain* x) { void** p = &(*(void***)x)[8]; g_below = (Pr)*p; DWORD o; VirtualProtect(p, 4, PAGE_READWRITE, &o); *p = (void*)inTable; }; if (is("table")) { table(s); draw("with one in the table"); }
    if (is("else")) ((void (*)())(void*)GetProcAddress(d, "somebodyElse"))(); else if (!is("one") && !is("long")) for (int i = 0; i < (is("many") ? 20 : 1); i++) { if (is("again")) { f = 0; CreateDXGIFactory(__uuidof(IDXGIFactory), (void**)&f); } f->CreateSwapChain(0, &q, &s); }
    draw("afterwards"); if (is("long")) { volatile char deep[300000]; for (int i = 0; i < 300000; i += 4096) deep[i] = 1; Sleep(36000); } printf("ends\n"); return 0; }
#endif
