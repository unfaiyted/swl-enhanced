// unpack: the pictures that take longest are unpacked by two threads of our own, not by the one that draws.
// Nearly all textures come in the client's own format and cost next to nothing. The few others (PNG and TGA) are unpacked and get their smaller sizes on the drawing thread: 3 to 6 ms for a piece of the ground, 20 ms for a wall of 1024 x 1024. Which ones we take is in unpack.h; none of them can be part of a marking of an attack.
// The client has a queue for textures whose file has arrived, and it may stay in there: "spread" makes use of that as well. A texture for us stays until a worker has it ready, with the picture shown meanwhile that is shown while the file is read. Then the client goes its own way, and only where it would unpack, it gets the result.
// The worker calls the same function of d3dx11 with the same numbers, from a copy of the file. That function only asks the device for a texture and never touches the context, and the device may be used by several threads (the client makes it without the flag against that). For TGA the client has code of its own, so there we put the picture together ourselves, and d3dx11 makes the smaller sizes from it as it would for the client.
// Whatever is not as expected, takes too long or fails goes the client's way, as without this: also everything when it wants all textures at once (its second caller), when addresses are short, or when the device has changed.
// The queue is only touched inside the client's step for textures, on its drawing thread and under its locks. What waits is taken out while the step runs, so that the client passes over it, and is back in its old place before the locks are given back. The client's other threads never see it missing.
#pragma once
#include <d3d11.h>
#include "unpack.h"
extern "C" { void *swlpad_unFile, *swlpad_unTake, *swlpad_unEnd, *swlpad_unMake, *swlpad_unNext, *swlpad_unPool, *swlpad_unBack; }
namespace tweak { namespace unpacking {
typedef patch::U8 U8; template <class T> static T& at(void* p, int off) { return *(T*)((U8*)p + off); }
struct Info { UINT v[9]; }; struct Load { UINT w, h, depth, first, sizes; UINT use, bind, cpu, misc, format, filter, small; void* from; }; // of d3dx11: what a picture is, and what to make of it. Info: width, height, depth, how many, sizes, flags, format, kind, file
typedef HRESULT (WINAPI *Look)(const void*, SIZE_T, void*, Info*, HRESULT*); typedef HRESULT (WINAPI *Make)(ID3D11Device*, const void*, SIZE_T, const Load*, void*, ID3D11Resource**, HRESULT*);
typedef int (__thiscall *Raw)(void*, U8*, int, int); typedef void* (__cdecl *Evict)(void*);
enum { THREADS = 2, LATE = 2000, STUCK = 5000 }; // ms: after LATE the client does it itself. A worker that has one thing for longer than STUCK is not trusted any more
enum Kind { NOTHING, PNG, TGA };
struct Want { Kind kind; bool look, make; U8* file; DWORD len; unsigned off; ::unpack::Plan p; int all; bool full; unsigned use, less, w, h, format; ::unpack::Tga t; U8 head[18]; DWORD id[7]; unsigned bytes; }; // everything the result depends on
struct Job { Want want; U8* data; ID3D11Device* dev; WORD fpu; DWORD sse; Info info; Load load; ID3D11Texture2D* tex; HRESULT hr; bool no; double ms; }; // no: d3dx11 says it is not a whole picture. The client gets the same answer; it asks once before the file is complete
static patch::Call g_call[4]; static void **g_look, **g_raw; static Look g_wasLook; static Raw g_wasRaw; static Make* g_make; static void **g_dev, **g_ctx, **g_wrap, *g_pngVt, *g_rawVt; static DWORD* g_less; static U8* g_all; static Evict g_evict;
static ::unpack::Slots g_s; static Job g_job[::unpack::Slots::MANY]; static CRITICAL_SECTION g_lock; static bool g_locks; static HANDLE g_more, g_stop, g_t[THREADS];
static volatile bool g_want; static bool g_skip; static U8 *volatile g_manager, **g_managers; struct Node { Node *next, *back; U8* request; }; static Node g_out; static volatile LONG g_outN; // g_out: what waits, only during a step
static DWORD g_who; static Job* volatile g_now; static bool g_used, g_ours; static double g_from;
static unsigned g_done, g_given, g_late, g_other, g_failed, g_peak, g_busy; static double g_long, g_sum, g_left, g_leftSum, g_waited, g_waitSum; // since the last time
static double now() { static LARGE_INTEGER f; LARGE_INTEGER t; if (!f.QuadPart) QueryPerformanceFrequency(&f); QueryPerformanceCounter(&t); return t.QuadPart * 1e3 / f.QuadPart; }
struct Hold { Hold() { EnterCriticalSection(&g_lock); } ~Hold() { LeaveCriticalSection(&g_lock); } };
// ---------- what a picture is ----------
static ::unpack::Sorts g_sorts; static volatile LONG g_read, g_asked; // since the last time: read from the file, asked d3dx11
static HRESULT looks(const void* d, SIZE_T n, void* pump, Info* info, HRESULT* hr) { // the same answer as from d3dx11
    ::unpack::Png p = {}; if (d && info && !pump && !hr) { p = ::unpack::png((const U8*)d, n); if (p.ok) { Hold h; if (g_sorts.tell(p, info->v)) { InterlockedIncrement(&g_read); return S_OK; } } }
    InterlockedIncrement(&g_asked); HRESULT r = g_wasLook(d, n, pump, info, hr); if (r == S_OK && p.ok) { Hold h; g_sorts.learn(p, info->v); } return r;
}
// ---------- the workers ----------
static unsigned least(unsigned a) { return a ? a : 1; }
static Load load(const Want& w, unsigned iw, unsigned ih, unsigned format) { return {least(iw >> w.p.first), least(ih >> w.p.first), (UINT)-1, (UINT)w.p.first, (UINT)w.p.sizes, D3D11_USAGE_STAGING, 0, D3D11_CPU_ACCESS_READ | D3D11_CPU_ACCESS_WRITE, (UINT)-1, format, (UINT)-1, (UINT)-1, 0}; }
static HRESULT work(Job& j) {
    Want& w = j.want; const U8* d = j.data + w.off; DWORD n = w.len - w.off; if (w.look) { HRESULT r = looks(d, n, 0, &j.info, 0); if (r) { j.no = r < 0 && r != E_OUTOFMEMORY; return r < 0 ? r : E_FAIL; } } if (!w.make) return S_OK;
    if (w.kind == PNG) {
        if (w.look) { w.w = j.info.v[0]; w.h = j.info.v[1]; w.format = j.info.v[6]; w.all = j.info.v[4] > 1 ? j.info.v[4] : ::unpack::steps(w.w, w.h); w.p = ::unpack::plan(w.all, w.full, w.use, w.less, 0); if (w.p.asked <= 0 || w.p.first < 0) return E_FAIL; }
        j.load = load(w, w.w, w.h, w.format); return (*g_make)(j.dev, d, n, &j.load, 0, (ID3D11Resource**)&j.tex, 0); }
    int o = ::unpack::wide(w.t); size_t size = (size_t)w.t.w * w.t.h * o; U8* b = (U8*)malloc(148 + size); if (!b) return E_OUTOFMEMORY; memset(b, 0, 148); DWORD* h = (DWORD*)b; // a DDS around it, the plainest file d3dx11 reads
    h[0] = 0x20534444; h[1] = 124; h[2] = 0x100F; h[3] = w.t.h; h[4] = w.t.w; h[5] = w.t.w * o; h[7] = 1; h[19] = 32; h[20] = 4; h[21] = 0x30315844; h[27] = 0x1000; h[32] = w.format; h[33] = 3; h[35] = 1; ::unpack::pixels(d, w.t, b + 148);
    Want all = w; all.p = {w.all, w.all, 0, 0}; j.load = load(all, w.t.w, w.t.h, w.format); HRESULT r = (*g_make)(j.dev, b, 148 + size, &j.load, 0, (ID3D11Resource**)&j.tex, 0); free(b); return r;
}
static void clear(Job& j) { if (j.tex) j.tex->Release(); if (j.dev) j.dev->Release(); free(j.data); j = {}; }
static DWORD WINAPI worker(void*) {
    HMODULE ole = LoadLibraryA("ole32.dll"); typedef HRESULT (WINAPI *Start)(void*, DWORD); typedef void (WINAPI *Stop)(); auto start = ole ? (Start)GetProcAddress(ole, "CoInitializeEx") : 0; auto stop = ole ? (Stop)GetProcAddress(ole, "CoUninitialize") : 0; HRESULT com = start ? start(0, 0) : E_FAIL; HANDLE e[2] = {g_stop, g_more};
    while (WaitForMultipleObjects(2, e, FALSE, INFINITE) == WAIT_OBJECT_0 + 1) for (;;) {
        if (WaitForSingleObject(g_stop, 0) == WAIT_OBJECT_0) break; int i; { Hold h; i = g_s.next(); } if (i < 0) break; Job& j = g_job[i]; double t = now(); __asm__ volatile("fldcw %0; ldmxcsr %1" :: "m"(j.fpu), "m"(j.sse)); // it calculates as the drawing thread does
        HRESULT r = work(j); if (r < 0 && j.tex) { j.tex->Release(); j.tex = 0; } free(j.data); j.data = 0; j.ms = now() - t; j.hr = r < 0 ? r : S_OK;
        Hold h; if (r < 0 && !j.no) g_failed++; else { g_done++; g_sum += j.ms; g_long = std::max(g_long, j.ms); } if (g_s.done(i)) { clear(j); g_s.gone(i); }
    }
    if (com >= 0 && stop) stop(); if (ole) FreeLibrary(ole); return 0;
}
// ---------- the client's step ----------
static bool want(U8* e, DWORD type, U8* file, Want& w) { // what will the client ask for, if it takes in this file for that texture?
    w = {}; if (!file || !e || (type != 1 && type != 2)) return false;
    U8 *tex = at<U8*>(e, 0x10), *d = at<U8*>(file, 8); typedef unsigned long long (__thiscall *Size)(void*); unsigned long long len = at<Size>(at<void*>(file, 0), 0x14)(file); if (!d || len < 64 || len > 32u << 20) return false;
    w.file = file; w.len = (DWORD)len; memcpy(w.id, e + 0x14, 24); w.id[6] = type; w.full = at<DWORD>(e, 0x44) != 0; w.use = at<DWORD>(e, 0x4C); w.less = *g_less; if (w.less > 4) return false; if (keeping::has(e, type == 1 ? keeping::SMALL : keeping::FULL)) return false;
    if (!tex) { for (unsigned o : {12u, 0u}) if (!memcmp(d + o, "\x89PNG\r\n\x1a\n", 8)) { w.kind = PNG; w.look = true; w.make = type == 2; w.off = o; const U8* q = d + o; unsigned a = q[16] << 24 | q[17] << 16 | q[18] << 8 | q[19], b = q[20] << 24 | q[21] << 16 | q[22] << 8 | q[23]; if (!a || !b || a > 4096 || b > 4096) return false; w.bytes = w.len + (w.make ? a * b / 3 * 16 : 0); return true; } return false; }
    void* vt = at<void*>(tex, 0); if (type != 2 || (vt != g_pngVt && vt != g_rawVt)) return false; w.all = at<int>(tex, 0xC); if (w.all < 1 || w.all > 13) return false; w.p = ::unpack::plan(w.all, w.full, w.use, w.less, at<int>(tex, 0x18)); if (w.p.asked <= 0 || w.p.first < 0) return false;
    bool small = !at<U8*>(tex, 0x10), full = w.p.asked > w.p.small && !at<U8*>(tex, 0x14); if (!small && !full) return false; w.make = true; // it has what it needs
    if (vt == g_pngVt) { w.kind = PNG; w.off = at<DWORD>(tex, 0x40); if (at<DWORD>(tex, 0x44) || w.off > 64 || w.off + 24 > w.len || memcmp(d + w.off, "\x89PNG\r\n\x1a\n", 8)) return false; w.w = at<UINT>(tex, 0x1C); w.h = at<UINT>(tex, 0x20); w.format = at<UINT>(tex, 0x34); if (w.w > 4096 || w.h > 4096) return false; w.bytes = w.len + w.w * w.h / 3 * 16; return true; }
    w.kind = TGA; w.off = at<DWORD>(tex, 0x30); if (at<DWORD>(tex, 0x34) || w.off > 64 || w.off + 18 > w.len) return false; memcpy(w.head, d + w.off, 18); w.t = ::unpack::tga(w.head); size_t px = (size_t)w.t.w * w.t.h; if (!w.t.ok || w.off + w.t.start + px * w.t.each > w.len || w.t.w != at<int>(tex, 4) || w.t.h != at<int>(tex, 8) || w.all != ::unpack::steps(w.t.w, w.t.h)) return false;
    w.format = w.t.each == 1 ? DXGI_FORMAT_R8_UNORM : DXGI_FORMAT_R8G8B8A8_UNORM; w.bytes = w.len + (unsigned)(px * ::unpack::wide(w.t) / 3 * 7); return true;
}
static bool want(U8* m, U8* r, Want& w) { U8* e = at<U8**>(m, 0x18)[at<DWORD>(r, 0xC)]; w = {}; return e && ::unpack::wanted(at<DWORD>(e, 0x28), at<DWORD>(e, 0x24)) && want(e, at<DWORD>(r, 4), at<U8*>(r, 0x14), w); } // is this one for us?
static bool fits(const Job& j, const Want& w) { // is this still what was asked for? The number of the file says what is in it
    const Want& a = j.want; if (a.kind != w.kind || a.look != w.look || a.make != w.make || a.file != w.file || a.len != w.len || a.off != w.off || memcmp(a.id, w.id, sizeof w.id) || j.dev != *g_dev) return false;
    return !w.make || (a.full == w.full && a.use == w.use && a.less == w.less && (w.look || (!memcmp(&a.p, &w.p, sizeof w.p) && a.w == w.w && a.h == w.h && a.format == w.format && a.all == w.all && !memcmp(a.head, w.head, 18))));
}
static void drop(int i) { if (g_s.drop(i)) { clear(g_job[i]); g_s.gone(i); } } // with our lock held
static int give(U8* r, const Want& w) { // to the workers. With our lock held
    if (!g_s.fits(w.bytes) || !*g_dev) return -1; double t = now(); int i = g_s.add(r, w.bytes, t); if (i < 0) return -1; Job& j = g_job[i]; j = {}; j.want = w; if (!(j.data = (U8*)malloc(w.len))) { g_s.gone(i); return -1; }
    memcpy(j.data, at<U8*>(w.file, 8), w.len); j.dev = (ID3D11Device*)*g_dev; j.dev->AddRef(); __asm__ volatile("fnstcw %0; stmxcsr %1" : "=m"(j.fpu), "=m"(j.sse)); g_peak = std::max(g_peak, g_s.bytes >> 10); ReleaseSemaphore(g_more, 1, 0); return i;
}
extern "C" __attribute__((used, force_align_arg_pointer)) int swlpad_unWait(U8* m, U8* r, U8* frame) { // the client is about to take in this one. 1: it stays for the next frame
    g_skip = false; if (!g_want || g_short || at<U8*>(frame, 4) == g_all || !*g_wrap) return 0; Want w; if (!want(m, r, w)) return 0; g_manager = m; Hold h; int i = g_s.find(r); if (i >= 0 && !fits(g_job[i], w)) { drop(i); g_other++; i = -1; }
    double t = now(); if (i < 0) { if (!g_s.fits(w.bytes) || g_s.longest(t) > STUCK) { g_other++; return 0; } i = give(r, w); if (i < 0) { if (!g_s.bytes) return 0; g_skip = true; return 1; } } // no room now, there will be
    if (g_s.s[i].state == ::unpack::READY) return 0; if (t - g_s.s[i].born > LATE) { drop(i); g_late++; return 0; } g_skip = true; return 1;
}
extern "C" __attribute__((used, force_align_arg_pointer)) int swlpad_unSkip(U8* m, Node* n) { // 1: pass over it. The client goes on with the one after swlpad_unNext, and that is the next one: all before it are gone from the queue
    if (!g_skip) return 0; g_skip = false; n->back->next = n->next; n->next->back = n->back; n->back = g_out.back; n->next = &g_out; g_out.back->next = n; g_out.back = n; g_outN = g_outN + 1; swlpad_unNext = at<void*>(m, 0x30); return 1;
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_unBegin(U8* m, U8* r) {
    g_now = 0; g_ours = g_used = false; Want w; if (!g_want || !want(m, r, w)) return; g_ours = true; g_who = GetCurrentThreadId(); g_from = now(); Hold h; int i = g_s.find(r); if (i < 0) return; auto& s = g_s.s[i];
    if (s.state == ::unpack::READY && (g_job[i].hr >= 0 || g_job[i].no) && fits(g_job[i], w)) { g_now = &g_job[i]; double t = g_from - s.born; g_waited = std::max(g_waited, t); g_waitSum += t; } else drop(i);
}
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_unDid() { if (!g_ours) return; g_ours = false; Job* j = g_now; g_now = 0; double t = now() - g_from; if (!j) return; Hold h; if (g_used) { g_given++; g_left = std::max(g_left, t); g_leftSum += t; } else g_other++; drop((int)(j - g_job)); }
extern "C" __attribute__((used, force_align_arg_pointer)) void swlpad_unAfter(U8* m) { // the client's step is nearly over, its locks are still held
    Node* head = at<Node*>(m, 0x30); if (g_out.next != &g_out) { Node *a = g_out.next, *z = g_out.back; z->next = head->next; head->next->back = z; head->next = a; a->back = head; g_out.next = g_out.back = &g_out; g_outN = 0; } // back to the front, in the old order
    Hold h; g_s.round++; if (g_want && !g_short && *g_wrap) { int most = 4096; for (Node* n = head->next; n != head && most-- > 0; n = n->next) { Want w; int i = g_s.find(n->request); if (i < 0 && (g_s.bytes >= g_s.most / 2 || !want(m, n->request, w) || (i = give(n->request, w)) < 0)) continue; g_s.s[i].seen = g_s.round; } } // also what "spread" has left for later
    for (int i = 0; i < ::unpack::Slots::MANY; i++) { auto s = g_s.s[i].state; if (s != ::unpack::FREE && s != ::unpack::LEFT && g_s.s[i].seen != g_s.round) { drop(i); g_busy++; } } // the client does not want it any more
}
// ---------- where the client would unpack ----------
extern "C" __attribute__((used, force_align_arg_pointer)) int swlpad_unImage(const Load* l, DWORD size, const U8* data, ID3D11Resource** out) { // 1: here it is
    Job* j = g_now; if (!j || GetCurrentThreadId() != g_who || j->want.kind != PNG || !j->tex || data != at<U8*>(j->want.file, 8) + j->want.off || size != j->want.len - j->want.off || memcmp(l, &j->load, sizeof *l)) return 0; *out = j->tex; j->tex = 0; g_used = true; return 1;
}
__attribute__((force_align_arg_pointer)) static HRESULT WINAPI onLook(const void* data, SIZE_T size, void* pump, Info* info, HRESULT* hr) {
    patch::In in; Job* j = g_now; if (j && GetCurrentThreadId() == g_who && j->want.look && !pump && !hr && data == at<U8*>(j->want.file, 8) + j->want.off && size == j->want.len - j->want.off) { if (!j->want.make || j->no) g_used = true; if (j->no) return j->hr; *info = j->info; return S_OK; } return looks(data, size, pump, info, hr);
}
static U8* pool(unsigned* d) { U8* w; __asm__ volatile("call *_swlpad_unPool" : "=a"(w) : "a"(d) : "ecx", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); return w; } // a texture from the client's own store of them
static void back(U8* w) { __asm__ volatile("pushl $0; pushl $0; call *_swlpad_unBack" : "+a"(w) :: "ecx", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); }
__attribute__((force_align_arg_pointer)) static int __fastcall onRaw(U8* tex, void*, U8* file, int asked, int late) { // the client's own way for a TGA, without the unpacking: the same two textures, filled from the same sizes
    patch::In in; Job* j = g_now; if (!j || GetCurrentThreadId() != g_who || j->want.kind != TGA || !j->tex || file != j->want.file || asked != j->want.p.asked || at<void*>(tex, 0) != g_rawVt) return g_wasRaw(tex, file, asked, late); auto& p = j->want.p; unsigned f = j->want.format, w = at<int>(tex, 4), h = at<int>(tex, 8); U8 *full = 0, *small = 0; int few = j->want.all - p.small;
    if (asked > p.small && !at<U8*>(tex, 0x14)) { unsigned d[10] = {w >> p.first, h >> p.first, (unsigned)p.sizes, f}; if (!(full = pool(d))) return g_wasRaw(tex, file, asked, late); }
    if (!at<U8*>(tex, 0x10)) { unsigned d[10] = {least(w >> few), least(h >> few), (unsigned)p.small, f}; if (!(small = pool(d))) { if (full) back(full); return g_wasRaw(tex, file, asked, late); } }
    auto c = (ID3D11DeviceContext*)*g_ctx; auto fill = [&](U8* to, int n, int first) { for (int i = 0; i < n; i++) c->CopySubresourceRegion(at<ID3D11Resource*>(at<U8*>(to, 4), 0xC), i, 0, 0, 0, j->tex, first + i, 0); };
    if (full) { fill(full, p.sizes, p.first); at<U8*>(tex, 0x14) = full; if (late & 0xFF) g_evict(at<void*>(full, 4)); } if (small) { fill(small, p.small, few); at<U8*>(tex, 0x10) = small; } g_used = true; return at<U8*>(tex, 0x14) ? p.sizes : p.small;
}
__attribute__((naked)) static void onFile() { __asm__(PATCH_IN PATCH_SAVE "pushl %ebp; pushl %ebx; pushl %edi; call _swlpad_unWait; addl $12,%esp; testl %eax,%eax; " PATCH_LOAD "jne 1f; " PATCH_OUT "jmp *_swlpad_unFile; 1: " PATCH_OUT "ret $16"); } // edi: the manager, ebx: the request, ebp: the step's own frame. Kept out: the client would let go of the file
__attribute__((naked)) static void onTake() { __asm__(PATCH_IN PATCH_SAVE "pushl %esi; pushl %edi; call _swlpad_unSkip; addl $8,%esp; testl %eax,%eax; " PATCH_LOAD "jne 1f; "
    PATCH_SAVE "pushl %ebx; pushl %edi; call _swlpad_unBegin; addl $8,%esp; " PATCH_LOAD "pushl 12(%esp); pushl 12(%esp); pushl 12(%esp); call *_swlpad_unTake; " PATCH_SAVE "call _swlpad_unDid; " PATCH_LOAD PATCH_OUT "ret $12; 1: movl _swlpad_unNext,%esi; " PATCH_OUT "ret $12"); } // esi: the place in the queue
__attribute__((naked)) static void onEnd() { __asm__(PATCH_IN PATCH_SAVE "pushl %edi; call _swlpad_unAfter; addl $4,%esp; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_unEnd"); }
__attribute__((naked)) static void onImage() { __asm__(PATCH_IN PATCH_SAVE "pushl 168(%esp); pushl 168(%esp); pushl %edx; pushl %ecx; call _swlpad_unImage; addl $16,%esp; testl %eax,%eax; " PATCH_LOAD "jne 1f; " PATCH_OUT "jmp *_swlpad_unMake; 1: " PATCH_OUT "xorl %eax,%eax; ret"); } // ecx: what to make, edx: the size
static bool slot(void** a, void* to, void* was) { DWORD o; if (!VirtualProtect(a, 4, PAGE_READWRITE, &o)) return false; bool ok = InterlockedCompareExchangePointer(a, to, was) == was; VirtualProtect(a, 4, o, &o); return ok; }
static bool find() {
    using namespace patch; HMODULE m = client(); if (!m) return false;
    U8* take = only(m, "E8 ?? ?? ?? ?? 8B 1E 3B 77 30 74 19 8B 4E 04 89 19 8B 16 8B 46 04 56 89 42 04 E8 ?? ?? ?? ?? 83 C4 04 FF 4F 34 8B F3 3B 5F 30 75 9D 8B 44 24 14 85 C0 74 04 C6 40 14 01"); // takes one in, out of the queue with it, the next: as for "spread"
    U8* end = only(m, "A1 ?? ?? ?? ?? 85 C0 74 2A 83 78 1C 00 8D 70 1C 8B D8 75 16 6A 01 6A 2C 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? E8 ?? ?? ?? ?? 83 C4 10 8B 06 53 50 E8 ?? ?? ?? ?? 81 C7 AC 00 00 00"); // the end of the step, before the locks are given back
    U8* all = only(m, "8B 5C 24 10 53 E8 ?? ?? ?? ?? 8B 35 ?? ?? ?? ?? 68 ?? ?? ?? ?? FF D6 A1 ?? ?? ?? ?? 40 A3"); // the other caller of the step, who wants everything at once
    U8* image = only(m, "03 4E 08 89 54 24 64 8D 54 24 0C 52 51 8D 4C 24 74 8B D0 E8 ?? ?? ?? ?? 83 C4 08 85 C0 74 58"); // unpacks through d3dx11
    U8* look = only(m, "03 4B 08 33 F6 56 89 54 24 48 8D 54 24 20 52 56 50 51 FF 15 ?? ?? ?? ?? 85 C0 0F 85 ?? ?? ?? ?? 56 6A 08 6A 48 E8 ?? ?? ?? ?? 83 C4 0C 3B C6 0F 84 ?? ?? ?? ?? 8B 54 24 10 89 70 14 89 70 10 C7 00"); // asks d3dx11 what the picture is
    U8* raw = only(m, "0F B7 51 0C 0F B7 49 0E 89 50 04 0F BD D2 89 48 08 0F BD C9 89 55 0C 89 4D FC 89 4D 0C 3B D1 C7 40 14 00 00 00 00 C7 40 10 00 00 00 00 C7 00"); // makes the thing for a TGA
    U8* less = only(m, "2B 05 ?? ?? ?? ?? 89 44 24 18 85 C0 0F 84 BF 00 00 00 83 7E 04 02 0F 85 88 00 00 00 80 BF 9C 00 00 00 00 75 7F"); if (!take || !end || !all || !image || !look || !raw || !less) return false;
    U8 *file = take - 12, *step = take - 0x30A, *e = end + 0x2E, *im = image + 19; if (!inside(step, 16) || !same(step, "55 8B EC 83 E4 F8 83 EC 44 53 8B 1D") || !same(take - 0x37, "8B 5E 08 83 7B 14 00 8D 43 14 74 24") || !same(file, "E8 ?? ?? ?? ?? 8D 44 24 14 50 53 57") || !same(all - 0x13F, "55 8B EC 83 E4 F8 83 EC 34 53 8B 1D") || !inside(*(void**)(all - 0x133)) || end < take || end - take > 0x200 || target(all + 5) != step) return false;
    U8* make = target(im); if (!make || !code(make, 0x50) || !same(make + 0x2F, "6A 00 8B 45 0C 50 6A 00 51 52 8B 45 08 50 8B 0D ?? ?? ?? ?? 51 FF 15")) return false; g_dev = *(void***)(make + 0x3F); g_make = *(Make**)(make + 0x46); g_look = *(void***)(look + 20); g_wrap = *(void***)(end + 1); g_less = *(DWORD**)(less + 2);
    void **v = *(void***)(raw + 0x2F), **png = *(void***)(look + 0x41); if (!inside(v, 28) || !inside(png, 28) || !inside(g_dev) || !inside(g_make) || !inside(g_look) || !inside(g_wrap) || !inside(g_less)) return false; U8* r = (U8*)v[1]; if (!code(r, 0x500) || !same(r, "55 8B EC 83 E4 F8 83 EC 5C 53 56 33 C0 57 8B F9") || im < (U8*)png[1] || im - (U8*)png[1] != 0x29A) return false;
    if (!same(r + 0x23F, "8B 15 ?? ?? ?? ?? 8B 0A 8B 49 38") || !same(r + 0x4B7, "8B 4E 04 51 E8 ?? ?? ?? ?? 83 C4 04")) return false; U8 *p = target(r + 0xF4), *b = target(r + 0x15E), *ev = target(r + 0x4BB); g_ctx = *(void***)(r + 0x241); if (!p || !b || !ev || !inside(g_ctx) || !same(p, "55 8B EC 81 EC AC 00 00 00") || !same(b, "55 8B EC 83 E4 F8 83 EC 14 53 56 57 8B F8 83 C9 FF F0 0F C1 08") || target(r + 0x147) != p) return false;
    swlpad_unPool = p; swlpad_unBack = b; g_evict = (Evict)ev; g_raw = v + 1; g_rawVt = v; g_pngVt = png; g_all = all + 10; g_managers = *(U8***)(all - 0x133); U8* site[] = {file, take, e, im}; void* ours[] = {(void*)onFile, (void*)onTake, (void*)onEnd, (void*)onImage}; void** real[] = {&swlpad_unFile, &swlpad_unTake, &swlpad_unEnd, &swlpad_unMake};
    for (int i = 0; i < 4; i++) { U8* t = target(site[i]); if (!t || !code(t, 16)) return false; *real[i] = t; g_call[i] = {site[i], ours[i], t}; } g_wasRaw = (Raw)r; g_out.next = g_out.back = &g_out; return true;
}
static bool can(char* why, int size) { static bool looked, ok; if (!looked) { looked = true; ok = find(); if (ok && !g_locks) { InitializeCriticalSection(&g_lock); g_locks = true; } } snprintf(why, size, ok ? "the places were found" : "this client is not as expected"); return ok; }
static void zero() { g_done = g_given = g_late = g_other = g_failed = g_peak = g_busy = 0; g_long = g_sum = g_left = g_leftSum = g_waited = g_waitSum = 0; }
static bool end() { // the workers. false: one is still at it
    if (!g_stop) return true; SetEvent(g_stop); bool ok = true; for (auto& t : g_t) if (t) { if (WaitForSingleObject(t, STUCK) == WAIT_OBJECT_0) { CloseHandle(t); t = 0; } else ok = false; } if (!ok) return false;
    { Hold h; for (int i = 0; i < ::unpack::Slots::MANY; i++) if (g_s.s[i].state != ::unpack::FREE) { clear(g_job[i]); g_s.gone(i); } } CloseHandle(g_stop); CloseHandle(g_more); g_stop = g_more = 0; return true;
}
static int g_handers; // how many switches hand things over at these three places: this one, and "outside" (t_outside.h)
static bool handing(bool on) { // from the addon's own thread. on: true counts even if it fails, so false has to follow in any case
    if (on) { if (g_handers++) return true; g_wasLook = (Look)*g_look; return slot(g_look, (void*)onLook, (void*)g_wasLook) && slot(g_raw, (void*)onRaw, (void*)g_wasRaw) && patch::lead(g_call[3]); }
    if (--g_handers) return true; bool ok = patch::undo(g_call[3]); if (*g_look == (void*)onLook) ok = slot(g_look, (void*)g_wasLook, (void*)onLook) && ok; if (*g_raw == (void*)onRaw) ok = slot(g_raw, (void*)g_wasRaw, (void*)onRaw) && ok; return ok;
}
static bool set(bool on) {
    using namespace patch; bool ok = true; static bool hands;
    if (on) { if (g_stop) return false; if (!g_handers) g_wasLook = (Look)*g_look; g_s = {}; zero(); g_skip = false; g_manager = 0; g_stop = CreateEventA(0, TRUE, FALSE, 0); g_more = CreateSemaphoreA(0, 0, 1 << 20, 0); ok = g_stop && g_more; for (auto& t : g_t) if (ok) { t = CreateThread(0, 1 << 20, worker, 0, STACK_SIZE_PARAM_IS_A_RESERVATION, 0); ok = t && SetThreadPriority(t, THREAD_PRIORITY_BELOW_NORMAL); }
        if (ok) { g_want = true; hands = true; ok = handing(true); for (int i = 2; i >= 0 && ok; i--) ok = lead(g_call[i]); if (ok) return true; } } // the first call last: nothing waits before all others stand
    g_want = false; ok = undo(g_call[0]); U8* m = g_manager; if (m && *g_managers != m) m = 0; CRITICAL_SECTION* c = m ? (CRITICAL_SECTION*)(m + 0xAC) : 0; bool held = false; for (int i = 0; c && i < 300 && !(held = TryEnterCriticalSection(c)); i++) Sleep(10); // with the client's lock no step is under way, so nothing is out of the queue
    if ((c && !held) || g_outN) { if (held) LeaveCriticalSection(c); g_led = true; return false; } // the rest stays in place and only passes everything on
    for (int i = 1; i < 3; i++) ok = undo(g_call[i]) && ok; if (hands) ok = handing(false) && ok; hands = false; if (held) LeaveCriticalSection(c); ok = quiet() && ok; return end() && ok;
}
static int tell(char* o, int size) { // since the last time
    Hold h; unsigned n = g_done, k = g_given; int l = snprintf(o, size, "%u unpacked by our threads, longest %.1f ms, together %.0f; %u handed over, longest %.1f ms for the drawing thread, on average %.2f; waited %.0f ms on average, at most %.0f; client's way: %u too late, %u otherwise, %u failed; %u not wanted any more; at most %.1f MB; what a picture is: %ld read from the file, %ld asked%s", n, g_long, g_sum, k, g_left, k ? g_leftSum / k : 0, k ? g_waitSum / k : 0, g_waited, g_late, g_other, g_failed, g_busy, g_peak / 1024., InterlockedExchange(&g_read, 0), InterlockedExchange(&g_asked, 0), g_short ? "; stopped: addresses are short" : ""); zero(); return l;
}
} }
