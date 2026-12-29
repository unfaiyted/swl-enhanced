// The switches about drawing against the installed client. The file is mapped, and of its code only the check of textures runs, with views and a device made here. usage: finddraw.exe <client>
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string>
#include <vector>
#include "../addons/perf/tweaks.h"
using patch::U8; static int g_bad; static void ck(const char* n, bool ok) { printf("%s %s\n", ok ? "ok  " : "FAIL", n); g_bad |= !ok; }
// ---------- a device of our own ----------
struct Obj { void** vt; int refs; Obj* res; }; static int g_asks, g_draws[8];
static ULONG WINAPI addRef(Obj* o) { return ++o->refs; } static ULONG WINAPI release(Obj* o) { return --o->refs; } static void WINAPI getResource(Obj* v, Obj** r) { g_asks++; v->res->refs++; *r = v->res; }
static void* g_viewVt[8] = {0, (void*)addRef, (void*)release, 0, 0, 0, 0, (void*)getResource};
static void* g_devVt[43]; static Obj g_dev = {g_devVt, 1, 0}; static void* g_ctxVt[115]; static Obj g_ctx = {g_ctxVt, 1, 0}; static void* g_next; static void WINAPI getDevice(Obj*, Obj** d) { g_dev.refs++; *d = &g_dev; }
static HRESULT WINAPI makeView(void*, void*, const void*, void** v) { *v = g_next; return S_OK; }
static void WINAPI draw3(void*, int a, int b, int c) { g_draws[0]++; g_draws[1] += a + b + c; } static char g_mapped[65536]; static HRESULT WINAPI mapIt(void*, void*, int, int, int, void** to) { g_draws[2]++; *to = g_mapped; return S_OK; } static void WINAPI unmap(void*, void*, int) { g_draws[3]++; }
// the client's function, or whatever its call leads to now
__attribute__((naked)) static void call(void*, void*, int, int, int) { __asm__("movl 4(%esp),%ecx; movl 8(%esp),%eax; pushl 20(%esp); pushl 20(%esp); pushl 20(%esp); call *_g_targetC; addl $12,%esp; ret"); }
extern "C" { void* g_targetC; } static void* leads(U8* at) { return at + 5 + *(int*)(at + 1); }
extern "C" { void* g_upC; } __attribute__((naked)) static void upload(void*) { __asm__("pushl %esi; movl 8(%esp),%esi; call *_g_upC; popl %esi; ret"); }
int main(int c, char** v) {
    char* b = c > 1 ? (char*)LoadLibraryExA(v[1], 0, DONT_RESOLVE_DLL_REFERENCES) : 0; if (!b) { printf("cannot map it: %lu\n", GetLastError()); return 1; } setvbuf(stdout, 0, _IONBF, 0);
    auto nt = (IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew); auto& d = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_BASERELOC]; DWORD by = (DWORD)b - 0x400000, o; auto s = IMAGE_FIRST_SECTION(nt); // mapped this way its addresses are left as built, so adjust them here
    for (int i = 0; i < nt->FileHeader.NumberOfSections; i++) VirtualProtect(b + s[i].VirtualAddress, s[i].Misc.VirtualSize, PAGE_EXECUTE_READWRITE, &o);
    if (by && (DWORD)nt->OptionalHeader.ImageBase != (DWORD)b) {} for (char *p = b + d.VirtualAddress, *e = p + d.Size; p < e;) { auto r = (IMAGE_BASE_RELOCATION*)p; if (!r->SizeOfBlock) break; WORD* w = (WORD*)(r + 1); for (DWORD i = 0; i < (r->SizeOfBlock - 8) / 2; i++) if (w[i] >> 12 == IMAGE_REL_BASED_HIGHLOW) *(DWORD*)(b + r->VirtualAddress + (w[i] & 0xFFF)) += by; p += r->SizeOfBlock; }
    using namespace tweak; g_client = (HMODULE)b; char* text = b + s[0].VirtualAddress; std::string was(text, s[0].Misc.VirtualSize); auto same = [&] { return !memcmp(was.data(), text, was.size()); };
    static const char* mine[] = {"views", "instance", "calls", "lean", "small", "detail", "grass", "range", "people", "lamps", "water"}; bool all = true;
    for (auto n : mine) { int i = find(n); if (i < 0) { ck(n, false); return 1; } auto& t = g_all[i]; bool f = t.can(t.why, sizeof t.why); all &= f; printf("%s %s: %s\n", f ? "ok  " : "FAIL", n, t.why); } if (!all || !same()) { puts("FAIL finddraw"); return 1; }
    // instance
    ck("instance: on", instance::set(true) && *instance::g_mode == 1); ck("instance: back", instance::set(false) && *instance::g_mode == 0); *instance::g_level = 1; ck("instance: not on an old graphics card", !instance::set(true) && *instance::g_mode == 0); *instance::g_level = 4;
    // looks
    { static char obj[3][0x70]; float *grass = (float*)(obj[0] + 0x60), *bones = (float*)(obj[1] + 0x60), *moves = (float*)(obj[2] + 0x60); *grass = 120; *bones = 30; *moves = 30; auto& V = looks::g_v; *V[7].where = (float*)obj[1]; *V[8].where = (float*)obj[2]; *V[9].where = (float*)obj[0];
        static const float full[] = {100, 50, 2500, 200, 1, 1, 50, 30, 30, 120, 50, 200, 200, 200}; auto at = [&](int i) { return V[i].object ? *V[i].where + 24 : V[i].p; }; bool first = true; for (int i = 0; i < 14; i++) { for (int k = 0; k < i; k++) first &= at(i) != at(k); *at(i) = full[i]; } ck("looks: fourteen different places", first);
        looks::set<looks::LEAN>(true); ck("lean", *V[0].p == 144 && *V[1].p == 50 && *V[4].p == .9f && *grass == 100 && *V[13].p == 200); looks::set<looks::SMALL>(true); ck("small on top of lean", *V[0].p == 225 && *V[1].p == 40 && *V[4].p == .9f); looks::set<looks::GRASS>(true); ck("grass", *grass == 40 && *V[10].p == 0); looks::set<looks::PEOPLE>(true); ck("people", *V[13].p == 100);
        *V[1].p = 30; looks::tick(); ck("a slider that asks for less wins", *V[1].p == 30); looks::set<looks::LEAN>(false); ck("small without lean", *V[0].p == 225 && *V[4].p == 1); looks::set<looks::SMALL>(false); looks::set<looks::GRASS>(false); looks::set<looks::PEOPLE>(false); bool back = true; for (int i = 0; i < 14; i++) back &= *at(i) == (i == 1 ? 30 : full[i]); ck("looks: all back", back); }
    // scenes: no frame comes, so nothing may happen
    ck("lamps: the pool is asked for nothing without a frame", scenes::set<0>(true) && !same() && scenes::set<0>(false) && same()); ck("water: the same", scenes::set<1>(true) && scenes::set<1>(false) && same()); printf("     lamps in the file %d\n", *scenes::lamps::g_n);
    { static int now, calls_; int* n = scenes::lamps::g_n; auto was = scenes::lamps::g_set; void* next = frame::swlpad_drawFrame; frame::swlpad_drawFrame = (void*)+[] {}; scenes::lamps::g_n = &now; now = 10; scenes::lamps::g_set = [](void*, int k, int) { now = k; calls_++; }; // a frame, and a pool of our own
        ck("lamps: on", scenes::set<0>(true)); U8* at = frame::g_call.at; auto shown = [&] { ((void (*)())leads(at))(); }; shown(); ck("lamps: half of them, at the next frame", now == 5 && calls_ == 1); scenes::tick<0>(); shown(); ck("lamps: set only once", now == 5 && calls_ == 1); static volatile bool stop; HANDLE t = CreateThread(0, 0, [](void* a) __attribute__((stdcall)) -> DWORD { while (!stop) { void* f = leads((U8*)a); if (f == (void*)frame::onFrame) ((void (*)())f)(); Sleep(5); } return 0; }, at, 0, 0);
        ck("lamps: back", scenes::set<0>(false) && now == 10 && calls_ == 2); stop = true; WaitForSingleObject(t, 5000); scenes::lamps::g_n = n; scenes::lamps::g_set = was; frame::swlpad_drawFrame = next; ck("lamps: every byte back", same()); }
    // views: ours against the client's own, with the same questions
    g_ctxVt[1] = g_devVt[1] = (void*)addRef; g_ctxVt[2] = g_devVt[2] = (void*)release; g_ctxVt[3] = (void*)getDevice; g_ctxVt[12] = (void*)draw3; g_ctxVt[14] = (void*)mapIt; g_ctxVt[15] = (void*)unmap; g_devVt[7] = g_devVt[9] = (void*)makeView;
    ck("views: not without a device", !views::set(true) && same()); *(Obj**)views::g_ctx = &g_ctx; U8* site = views::g_call[0].at; void* theirs = leads(site); srand(5); std::vector<Obj> res(40), view(120); for (auto& x : res) x = {g_viewVt, 0, 0}; for (auto& x : view) x = {g_viewVt, 1, &res[rand() % 40]};
    ck("views: on", views::set(true)); void* ours = leads(site); ck("views: all three calls", ours != theirs && leads(views::g_call[1].at) == ours && leads(views::g_call[2].at) == ours); bool equal = true; int conflicts = 0, theirAsks = 0, ourAsks = 0;
    for (int n = 0; n < 200000; n++) { uintptr_t in[16], out[2][16], list[2][64], *end[2]; int count = rand() % 17, first = rand() % 16, stage = (rand() % 3) << 16; auto any = [&](bool minus) { int r = rand() % 12; return r == 0 ? (uintptr_t)0 : r == 1 && minus ? ~(uintptr_t)0 : (uintptr_t)&view[rand() % 120]; }; for (auto& x : in) x = any(false); for (int i = 0; i < 4; i++) { *views::g_bound[i] = any(true); *views::g_next[i] = any(true); }
        if (n % 7 == 0) { auto& x = view[rand() % 120]; x.res = &res[rand() % 40]; g_next = &x; void* got; ((views::Make)g_devVt[n % 2 ? 7 : 9])(&g_dev, 0, 0, &got); } // an address used for a new view
        for (int k = 0; k < 2; k++) { memset(out[k], 0xAA, 64); memset(list[k], 0xBB, sizeof list[k]); *views::g_list = list[k]; int a = g_asks; g_targetC = k ? ours : theirs; call(in, out[k], count, first, stage); (k ? ourAsks : theirAsks) += g_asks - a; end[k] = *views::g_list; } equal &= end[0] - list[0] == end[1] - list[1] && !memcmp(out[0], out[1], 64) && !memcmp(list[0], list[1], sizeof list[0]); conflicts += (int)(end[0] - list[0]) / 2; }
    printf("     %d conflicts, questions to the device: %d theirs, %d ours\n", conflicts, theirAsks, ourAsks); ck("views: the same answers", equal && conflicts > 10000); bool refs = true; for (auto& x : view) refs &= x.refs == 1; for (auto& x : res) refs &= x.refs == 0; ck("views: nothing is held on to", refs);
    ck("views: back", views::set(false) && same() && g_devVt[7] == (void*)makeView && g_devVt[9] == (void*)makeView);
    // calls
    ck("calls: on", calls::set(true)); for (int i = 0; i < 5; i++) ((void (WINAPI*)(void*, int, int, int))g_ctxVt[12])(&g_ctx, 1, 2, 3); ck("calls: they arrive as they were", g_draws[0] == 5 && g_draws[1] == 30 && calls::swlpad_drawN[12] == 5);
    { static char bytes[64] = "constants", buf[0x20]; *(void**)(buf + 8) = bytes; *(int*)(buf + 0xC) = 4; *(int*)(buf + 0x10) = 64; *(void**)(buf + 0x14) = buf; calls::sample(); g_upC = leads(calls::g_up[0].at); void* was = calls::swlpad_drawUp; calls::swlpad_drawUp = (void*)+[] {}; upload(buf); upload(buf); calls::swlpad_drawUp = was; ck("calls: an upload that repeats", calls::g_rep->uploads == 2 && calls::g_rep->again == 1); frame::g_count += 2; g_upC = leads(calls::g_up[1].at); calls::swlpad_drawUp = (void*)+[] {}; upload(buf); calls::swlpad_drawUp = was; char t[300]; calls::tell(t, sizeof t); printf("     %s\n", t); ck("calls: told", strstr(t, "repeated 50%") != 0); }
    ck("calls: back", calls::set(false) && same() && g_ctxVt[12] == (void*)draw3); puts(g_bad ? "FAIL finddraw" : "PASS finddraw"); return g_bad;
}
