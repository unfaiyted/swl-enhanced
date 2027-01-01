// consts: the numbers each draw needs (places, colours) go into one large buffer instead of a fresh small one every time.
// For every draw the client throws the content of one or more small constant buffers away and writes them anew. For each of these DXVK fetches a new piece of memory, tells its other thread, and hands the old one back; the fetch alone waits for memory that another processor has touched last.
// Direct3D 11.1 can bind a part of a large buffer. So what the client writes goes to ordinary memory first; at the end of the write it is put behind the last piece in our ring, and the places where the client's buffer is bound are pointed at it. What a buffer holds already is not sent again.
// The client sees nothing of it: its buffers stay its own, asking what is bound names them, and anything unusual done with one of them (a copy, another kind of write) first gives it its real content back and leaves it alone from then on.
// We stand in the table of the device context. Everything here runs on the thread that owns the context; switching off is asked for and done there too, at its next call.
// We hold on to every buffer we stand in for, so that no address comes back as something else.
#pragma once
#include <d3d11_1.h>
#include <emmintrin.h>
#include "patch.h"
namespace tweak { namespace consts {
using patch::U8; typedef ID3D11DeviceContext Ctx; typedef ID3D11DeviceContext1 Ctx1; typedef ID3D11Buffer Buf;
enum { STAGES = 6, SLOTS = 14, MOST = 1024, TABLE = 4096, RING = 1 << 20, LARGEST = 8192, ARENA = 3 << 20 }; // all 84 places with the largest buffers fit into the ring at once
static_assert(STAGES * SLOTS * LARGEST + LARGEST <= RING, "after a wrap everything bound must fit");
enum State : LONG { OFF, BEGIN, ON, LEAVE, LOST }; static volatile LONG g_state; // BEGIN: the next call of the client begins. LEAVE: its next call gives everything back. LOST: the client has another device now
struct One { Buf* buf; U8 *cur, *next; unsigned size, room, at, gen; unsigned short bound[STAGES]; bool real, full, open; }; // cur: what it holds, next: what is being written. room: size, rounded up to 256. at: its place in the ring, right only if gen is. real: left alone. full: something was written. open: between Map and Unmap
struct Place { Buf* buf; One* one; unsigned at, gen; }; // what is bound: the client's buffer, and which piece of the ring stands there for it
static One g_one[MOST]; static int g_ones, g_open; static struct { Buf* key; One* one; } g_table[TABLE]; static Place g_at[STAGES][SLOTS]; static U8* g_arena; static unsigned g_used;
static U8 *g_from, *g_to; /* the client's code */ static Buf* g_ring; static unsigned g_pos, g_gen; static Ctx* g_c; static Ctx1* g_c1; static Ctx** g_ctx; static void** g_vt; static ID3DDeviceContextState* g_home; static bool g_away; // away: somebody has put a whole state of his own in for a moment
static volatile unsigned g_writes, g_same, g_wraps, g_foreign; static volatile LONG g_plain, g_owner;
// the client's threads in here. The owner of the context counts without a lock, as nobody else writes that number
struct Here { bool mine; // mine: only its owner may make a buffer one of ours
    Here() { LONG t = (LONG)__readfsdword(0x24), o = g_owner; if (!o) o = InterlockedCompareExchange(&g_owner, t, 0), o = o ? o : t; mine = t == o; if (mine) g_plain = g_plain + 1; else InterlockedIncrement(&patch::g_in); } ~Here() { if (mine) g_plain = g_plain - 1; else InterlockedDecrement(&patch::g_in); } };

// ---------- the calls as they were ----------
enum { MAP = 14, UNMAP = 15, COPYPART = 46, COPY = 47, UPDATE = 48, RUNLIST = 58, CLEAR = 110, COPYPART1 = 115, UPDATE1 = 116, DISCARD = 117, SWAP = 131 };
static const int SET[STAGES] = {7, 16, 22, 62, 66, 71}, GET[STAGES] = {72, 77, 81, 100, 104, 109}, SET1[STAGES] = {119, 123, 122, 120, 121, 124}, GET1[STAGES] = {125, 129, 128, 126, 127, 130}; // vertex, pixel, geometry, hull, domain, compute
enum { HOOKS = 35 }; static struct Hook { int slot; void *to, *was; } g_hook[HOOKS]; static void* g_was[132];
typedef HRESULT (WINAPI *MapF)(Ctx*, ID3D11Resource*, UINT, D3D11_MAP, UINT, D3D11_MAPPED_SUBRESOURCE*); typedef void (WINAPI *UnmapF)(Ctx*, ID3D11Resource*, UINT); typedef void (WINAPI *SetF)(Ctx*, UINT, UINT, Buf* const*); typedef void (WINAPI *Set1F)(Ctx1*, UINT, UINT, Buf* const*, const UINT*, const UINT*); typedef void (WINAPI *GetF)(Ctx*, UINT, UINT, Buf**); typedef void (WINAPI *Get1F)(Ctx1*, UINT, UINT, Buf**, UINT*, UINT*);
static HRESULT mapWas(ID3D11Resource* r, D3D11_MAP how, D3D11_MAPPED_SUBRESOURCE* m) { return ((MapF)g_was[MAP])(g_c, r, 0, how, 0, m); } static void unmapWas(ID3D11Resource* r) { ((UnmapF)g_was[UNMAP])(g_c, r, 0); }

// ---------- memory ----------
static inline void put(U8* to, const U8* from, unsigned n) { for (unsigned i = 0; i < n; i += 64) { auto d = (__m128i*)(to + i); auto s = (const __m128i*)(from + i); __m128i a = _mm_load_si128(s), b = _mm_load_si128(s + 1), c = _mm_load_si128(s + 2), e = _mm_load_si128(s + 3); _mm_storeu_si128(d, a); _mm_storeu_si128(d + 1, b); _mm_storeu_si128(d + 2, c); _mm_storeu_si128(d + 3, e); } } // n: whole 256
static inline bool equal(const U8* a, const U8* b, unsigned n) { for (unsigned i = 0; i < n; i += 64) { auto x = (const __m128i*)(a + i); auto y = (const __m128i*)(b + i); __m128i r = _mm_and_si128(_mm_and_si128(_mm_cmpeq_epi8(x[0], y[0]), _mm_cmpeq_epi8(x[1], y[1])), _mm_and_si128(_mm_cmpeq_epi8(x[2], y[2]), _mm_cmpeq_epi8(x[3], y[3]))); if (_mm_movemask_epi8(r) != 0xFFFF) return false; } return true; }
static unsigned slotOf(const void* p) { return (unsigned)((uint32_t)(uintptr_t)p >> 3) * 2654435761u >> 20; }
static inline One* look(const void* p) { if (!p) return 0; for (unsigned i = slotOf(p);; i = (i + 1) % TABLE) { if (g_table[i].key == p) return g_table[i].one; if (!g_table[i].key) return 0; } }
static One* add(ID3D11Resource* r) { // a resource the client writes anew: one of ours from now on, if it is a plain small constant buffer
    if (g_ones == MOST) return 0; D3D11_RESOURCE_DIMENSION dim; r->GetType(&dim); if (dim != D3D11_RESOURCE_DIMENSION_BUFFER) return 0; auto b = (Buf*)r; D3D11_BUFFER_DESC d; b->GetDesc(&d);
    if (d.BindFlags != D3D11_BIND_CONSTANT_BUFFER || d.Usage != D3D11_USAGE_DYNAMIC || d.MiscFlags || !d.ByteWidth || d.ByteWidth > LARGEST) return 0; unsigned room = (d.ByteWidth + 255) & ~255u; if (g_used + 2 * room > ARENA) return 0;
    One& o = g_one[g_ones++]; memset(&o, 0, sizeof o); o.buf = b; b->AddRef(); o.size = d.ByteWidth; o.room = room; o.cur = g_arena + g_used; o.next = o.cur + room; g_used += 2 * room; memset(o.cur, 0, 2 * room); unsigned i = slotOf(b); while (g_table[i].key) i = (i + 1) % TABLE; g_table[i].one = &o; g_table[i].key = b;
    for (int s = 0; s < STAGES; s++) for (int k = 0; k < SLOTS; k++) if (g_at[s][k].buf == b) { g_at[s][k] = {b, &o, 0, 0}; o.bound[s] |= 1 << k; } return &o;
}

// ---------- the ring ----------
static bool placed(const One& o) { return o.gen && o.gen == g_gen; }
static void point(int s, int k) { Place& p = g_at[s][k]; One& o = *p.one; if (p.gen == o.gen && p.at == o.at) return; UINT first = o.at / 16, count = o.room / 16; ((Set1F)g_was[SET1[s]])(g_c1, k, 1, &g_ring, &first, &count); p.at = o.at; p.gen = o.gen; }
static bool store(One& o, bool carry = true) { // puts what it holds behind the last piece. At the end of the ring it begins anew, and all that is bound comes along: the old content is gone for new draws, not for those already asked for
    bool wrap = g_pos + o.room > RING; if (wrap && !carry) return false; D3D11_MAPPED_SUBRESOURCE m = {}; if (mapWas(g_ring, wrap || !g_gen ? D3D11_MAP_WRITE_DISCARD : D3D11_MAP_WRITE_NO_OVERWRITE, &m) < 0 || !m.pData) return false;
    if (wrap || !g_gen) { g_pos = 0; if (!++g_gen) g_gen = 1; g_wraps = g_wraps + 1; } put((U8*)m.pData + g_pos, o.cur, o.room); unmapWas(g_ring); o.at = g_pos; o.gen = g_gen; g_pos += o.room;
    if (wrap && !g_away) for (int s = 0; s < STAGES; s++) for (int k = 0; k < SLOTS; k++) if (One* p = g_at[s][k].one) { if (placed(*p) || store(*p, false)) point(s, k); } return true;
}
static void setReal(int s, int k, Buf* b) { ((SetF)g_was[SET[s]])(g_c, k, 1, &b); }
static void give(One& o, const U8* from) { D3D11_MAPPED_SUBRESOURCE m = {}; if (mapWas(o.buf, D3D11_MAP_WRITE_DISCARD, &m) >= 0 && m.pData) { memcpy(m.pData, from, o.size); unmapWas(o.buf); } }
static void real(One& o) { // its own content back, and from now on it is an ordinary buffer. A write that is under way follows at its end
    if (o.real) return; o.real = true; if (o.full) give(o, o.cur);
    for (int s = 0; s < STAGES; s++) for (int k = 0; o.bound[s]; k++) if (o.bound[s] & 1 << k) { Place& p = g_at[s][k]; o.bound[s] &= ~(1 << k); p.one = 0; if (p.gen && !g_away) { p.gen = 0; setReal(s, k, o.buf); } } // away: when the client's bindings are back
}
static void forget() { for (int i = 0; i < g_ones; i++) g_one[i].buf->Release(); g_ones = g_open = 0; g_used = g_pos = g_gen = 0; memset(g_table, 0, sizeof g_table); memset(g_at, 0, sizeof g_at); g_home = 0; g_away = false; }
static bool whole(Buf* b, UINT first, UINT count) { D3D11_BUFFER_DESC d; if (!b) return true; b->GetDesc(&d); return !first && count >= d.ByteWidth / 16; }
static void pin(Buf* b) { One* o = look(b); if (!o) o = add(b); if (o) real(*o); } // only a part of it is bound somewhere: it stays an ordinary buffer
static void read() { // what is bound now?
    for (int s = 0; s < STAGES; s++) { Buf* b[SLOTS] = {}; UINT first[SLOTS] = {}, count[SLOTS] = {}; ((Get1F)g_was[GET1[s]])(g_c1, 0, SLOTS, b, first, count); for (int k = 0; k < SLOTS; k++) g_at[s][k] = {b[k], 0, 0, 0}; for (int k = 0; k < SLOTS; k++) if (b[k]) { if (!whole(b[k], first[k], count[k])) pin(b[k]); b[k]->Release(); } }
}
static void begin() { forget(); read(); InterlockedCompareExchange(&g_state, ON, BEGIN); }
static void leave() { if (g_away) return; for (int i = 0; i < g_ones; i++) real(g_one[i]); forget(); if (InterlockedCompareExchange(&g_state, OFF, LEAVE) == ON) InterlockedExchange(&g_state, BEGIN); } // switched on again meanwhile
static inline bool ours(Ctx* c) { // is this for us? Ends too
    LONG s = g_state; if (s == OFF || s == LOST) return false; if (c != g_c) { if (g_ctx && c == *g_ctx) { forget(); g_state = LOST; } return false; }
    if (s == ON) return true; if (s == BEGIN) return false; if (!g_open) leave(); return g_state != OFF; // leaving waits until no write is under way
}
static void apart(ID3D11Resource* r) { if (One* o = look(r)) real(*o); }

// ---------- what the client calls ----------
#define HOOK_ATTR __attribute__((force_align_arg_pointer))
HOOK_ATTR static HRESULT WINAPI onMap(Ctx* c, ID3D11Resource* r, UINT sub, D3D11_MAP how, UINT flags, D3D11_MAPPED_SUBRESOURCE* m) {
    Here here; if (g_state == BEGIN && c == g_c && (((U8*)__builtin_return_address(0) >= g_from && (U8*)__builtin_return_address(0) < g_to) || ++g_foreign > 20000)) begin(); // with a write of the client itself, so that not somebody else's state is taken for the client's. (Unless all come through somebody else.)
    if (ours(c) && r && m) { One* o = look(r); if (g_away) { if (o) real(*o); } else if (!o && how == D3D11_MAP_WRITE_DISCARD && g_state == ON && here.mine) o = add(r); if (o && !o->real) { if (how == D3D11_MAP_WRITE_DISCARD && !sub && !o->open) { o->open = true; g_open++; *m = {o->next, o->size, o->size}; return S_OK; } if (!o->open) real(*o); } }
    return ((MapF)g_was[MAP])(c, r, sub, how, flags, m);
}
HOOK_ATTR static void WINAPI onUnmap(Ctx* c, ID3D11Resource* r, UINT sub) {
    Here here; if (g_open && c == g_c) if (One* o = look(r); o && o->open) {
        o->open = false; g_open--; if (o->real) { give(*o, o->next); return; } g_writes = g_writes + 1; if (o->full && equal(o->cur, o->next, o->room)) { g_same = g_same + 1; return; } U8* t = o->cur; o->cur = o->next; o->next = t; o->full = true;
        bool any = false; for (auto b : o->bound) any |= b != 0; if (!any || g_away) { o->gen = 0; if (g_away) real(*o); return; } if (!store(*o)) { real(*o); return; } // bound nowhere: it goes to the ring when it is
        for (int s = 0; s < STAGES; s++) for (unsigned b = o->bound[s]; b; b &= b - 1) point(s, __builtin_ctz(b)); return; }
    ((UnmapF)g_was[UNMAP])(c, r, sub);
}
// While somebody else's state is in (g_away) nothing of ours is bound: what he touches becomes an ordinary buffer.
template <int S> static void bind(int k, Buf* b) {
    One *o = look(b), *later = o; if (o && (o->real || !o->full)) o = 0; Place& p = g_at[S][k]; if (o && !placed(*o) && !store(*o)) { real(*o); o = 0; } if (p.one && p.one != o) p.one->bound[S] &= ~(1 << k);
    if (o) { if (p.one != o) p = {b, o, 0, 0}; o->bound[S] |= 1 << k; point(S, k); } else { if (later && later->real) later = 0; p = {b, later, 0, 0}; if (later) later->bound[S] |= 1 << k; setReal(S, k, b); } // later: ours, but nothing was written yet
}
template <int S> HOOK_ATTR static void WINAPI onSet(Ctx* c, UINT first, UINT n, Buf* const* b) {
    Here here; bool us = ours(c) && b && first < SLOTS && n <= SLOTS - first; if (us && !g_away) { for (UINT i = 0; i < n; i++) bind<S>(first + i, b[i]); return; }
    if (us) for (UINT i = 0; i < n; i++) apart(b[i]); ((SetF)g_was[SET[S]])(c, first, n, b);
}
template <int S> HOOK_ATTR static void WINAPI onSet1(Ctx1* c, UINT first, UINT n, Buf* const* b, const UINT* at, const UINT* count) {
    Here here; bool us = ours(c) && b && first < SLOTS && n <= SLOTS - first; if (!us || g_away) { if (us) for (UINT i = 0; i < n; i++) apart(b[i]); ((Set1F)g_was[SET1[S]])(c, first, n, b, at, count); return; }
    for (UINT i = 0; i < n; i++) { if (!at || !count || whole(b[i], at[i], count[i])) { bind<S>(first + i, b[i]); continue; }
        pin(b[i]); Place& p = g_at[S][first + i]; if (p.one) p.one->bound[S] &= ~(1 << (first + i)); p = {b[i], 0, 0, 0}; ((Set1F)g_was[SET1[S]])(c, first + i, 1, b + i, at + i, count + i); }
}
template <int S> HOOK_ATTR static void WINAPI onGet(Ctx* c, UINT first, UINT n, Buf** b) {
    Here here; ((GetF)g_was[GET[S]])(c, first, n, b); if (ours(c) && b && !g_away) for (UINT i = 0; i < n && first + i < SLOTS; i++) if (b[i] == g_ring) { b[i]->Release(); b[i] = g_at[S][first + i].buf; if (b[i]) b[i]->AddRef(); }
}
template <int S> HOOK_ATTR static void WINAPI onGet1(Ctx1* c, UINT first, UINT n, Buf** b, UINT* at, UINT* count) {
    Here here; Buf* own[SLOTS]; bool us = ours(c) && !g_away && first < SLOTS && n <= SLOTS - first; Buf** to = us && !b ? own : b; ((Get1F)g_was[GET1[S]])(c, first, n, to, at, count); if (!us) return;
    for (UINT i = 0; i < n; i++) { if (to[i] == g_ring) { to[i]->Release(); to[i] = g_at[S][first + i].buf; to[i]->AddRef(); D3D11_BUFFER_DESC d; to[i]->GetDesc(&d); if (at) at[i] = 0; if (count) count[i] = d.ByteWidth / 16; } if (!b && to[i]) to[i]->Release(); }
}
HOOK_ATTR static void WINAPI onCopyPart(Ctx* c, ID3D11Resource* to, UINT a, UINT x, UINT y, UINT z, ID3D11Resource* from, UINT d, const D3D11_BOX* box) { Here here; if (ours(c)) { apart(to); apart(from); } ((void (WINAPI*)(Ctx*, ID3D11Resource*, UINT, UINT, UINT, UINT, ID3D11Resource*, UINT, const D3D11_BOX*))g_was[COPYPART])(c, to, a, x, y, z, from, d, box); }
HOOK_ATTR static void WINAPI onCopy(Ctx* c, ID3D11Resource* to, ID3D11Resource* from) { Here here; if (ours(c)) { apart(to); apart(from); } ((void (WINAPI*)(Ctx*, ID3D11Resource*, ID3D11Resource*))g_was[COPY])(c, to, from); }
HOOK_ATTR static void WINAPI onUpdate(Ctx* c, ID3D11Resource* to, UINT sub, const D3D11_BOX* box, const void* p, UINT row, UINT depth) { Here here; if (ours(c)) apart(to); ((void (WINAPI*)(Ctx*, ID3D11Resource*, UINT, const D3D11_BOX*, const void*, UINT, UINT))g_was[UPDATE])(c, to, sub, box, p, row, depth); }
HOOK_ATTR static void WINAPI onCopyPart1(Ctx* c, ID3D11Resource* to, UINT a, UINT x, UINT y, UINT z, ID3D11Resource* from, UINT d, const D3D11_BOX* box, UINT f) { Here here; if (ours(c)) { apart(to); apart(from); } ((void (WINAPI*)(Ctx*, ID3D11Resource*, UINT, UINT, UINT, UINT, ID3D11Resource*, UINT, const D3D11_BOX*, UINT))g_was[COPYPART1])(c, to, a, x, y, z, from, d, box, f); }
HOOK_ATTR static void WINAPI onUpdate1(Ctx* c, ID3D11Resource* to, UINT sub, const D3D11_BOX* box, const void* p, UINT row, UINT depth, UINT f) { Here here; if (ours(c)) apart(to); ((void (WINAPI*)(Ctx*, ID3D11Resource*, UINT, const D3D11_BOX*, const void*, UINT, UINT, UINT))g_was[UPDATE1])(c, to, sub, box, p, row, depth, f); }
HOOK_ATTR static void WINAPI onDiscard(Ctx* c, ID3D11Resource* r) { Here here; if (ours(c)) apart(r); ((void (WINAPI*)(Ctx*, ID3D11Resource*))g_was[DISCARD])(c, r); }
static void nothing() { for (int i = 0; i < g_ones; i++) memset(g_one[i].bound, 0, sizeof g_one[i].bound); memset(g_at, 0, sizeof g_at); }
HOOK_ATTR static void WINAPI onClear(Ctx* c) { Here here; if (ours(c) && !g_away) nothing(); ((void (WINAPI*)(Ctx*))g_was[CLEAR])(c); }
HOOK_ATTR static void WINAPI onList(Ctx* c, ID3D11CommandList* l, BOOL keep) { Here here; bool us = ours(c); if (us) for (int i = 0; i < g_ones; i++) real(g_one[i]); ((void (WINAPI*)(Ctx*, ID3D11CommandList*, BOOL))g_was[RUNLIST])(c, l, keep); if (us && !keep && !g_away) nothing(); } // such a list names the client's buffers themselves
HOOK_ATTR static void WINAPI onSwap(Ctx1* c, ID3DDeviceContextState* to, ID3DDeviceContextState** old) {
    Here here; auto was = (void (WINAPI*)(Ctx1*, ID3DDeviceContextState*, ID3DDeviceContextState**))g_was[SWAP]; if (!ours(c)) { was(c, to, old); return; }
    if (!g_away && !old) { for (int i = 0; i < g_ones; i++) real(g_one[i]); nothing(); was(c, to, old); read(); return; } was(c, to, old); // the state that is left may never come back
    if (!g_away) { g_home = *old; g_away = true; } else if (to == g_home) { g_away = false; g_home = 0; for (int s = 0; s < STAGES; s++) for (int k = 0; k < SLOTS; k++) { Place& p = g_at[s][k]; One* o = p.one; if (!o && p.gen) { p.gen = 0; setReal(s, k, p.buf); } if (!o || !o->full) continue; if (placed(*o) || store(*o)) point(s, k); else real(*o); } } // the client's bindings are back; what was written meanwhile is pointed at now
}

// ---------- on and off ----------
static bool slot(void** at, void* to, void* was) { DWORD o; if (!VirtualProtect(at, 4, PAGE_EXECUTE_READWRITE, &o)) return false; /* with the right to run: such a table of Windows or a driver may share its page with code another thread is in */ bool ok = InterlockedCompareExchangePointer(at, to, was) == was; VirtualProtect(at, 4, o, &o); return ok; }
static void hooks() { int n = 0; auto h = [&](int i, void* f) { g_hook[n++] = {i, f, 0}; }; h(MAP, (void*)onMap); h(UNMAP, (void*)onUnmap); h(COPYPART, (void*)onCopyPart); h(COPY, (void*)onCopy); h(UPDATE, (void*)onUpdate); h(RUNLIST, (void*)onList); h(CLEAR, (void*)onClear); h(COPYPART1, (void*)onCopyPart1); h(UPDATE1, (void*)onUpdate1); h(DISCARD, (void*)onDiscard); h(SWAP, (void*)onSwap);
    void* s[] = {(void*)onSet<0>, (void*)onSet<1>, (void*)onSet<2>, (void*)onSet<3>, (void*)onSet<4>, (void*)onSet<5>, (void*)onGet<0>, (void*)onGet<1>, (void*)onGet<2>, (void*)onGet<3>, (void*)onGet<4>, (void*)onGet<5>}; void* one[] = {(void*)onSet1<0>, (void*)onSet1<1>, (void*)onSet1<2>, (void*)onSet1<3>, (void*)onSet1<4>, (void*)onSet1<5>, (void*)onGet1<0>, (void*)onGet1<1>, (void*)onGet1<2>, (void*)onGet1<3>, (void*)onGet1<4>, (void*)onGet1<5>};
    for (int i = 0; i < STAGES; i++) h(SET[i], s[i]), h(GET[i], s[STAGES + i]), h(SET1[i], one[i]), h(GET1[i], one[STAGES + i]); static_assert(HOOKS == 11 + 4 * STAGES, "every hook"); }
static bool able(ID3D11Device* d) { D3D11_FEATURE_DATA_D3D11_OPTIONS o = {}; return d && d->CheckFeatureSupport(D3D11_FEATURE_D3D11_OPTIONS, &o, sizeof o) >= 0 && o.ConstantBufferOffsetting && o.MapNoOverwriteOnDynamicConstantBuffer; } // not with drivers from before Windows 8
static bool can(char* why, int size) {
    using namespace patch; static bool looked; if (!looked) { looked = true; HMODULE m = client(); // where the client writes such a buffer: it names the context
        U8* f = only(m, "55 8B EC 8B 46 0C 8D 48 FF 83 EC 0C 83 F9 07 77 15 FF 24 8D ?? ?? ?? ?? B8 02 00 00 00 EB 0C B8 03 00 00 00 EB 05 B8 01 00 00 00 8B 0D ?? ?? ?? ?? 8B 11 57 8D 7D F4 57 6A 00 50 8B 46 14 6A 00 50 51 8B 4A 38 FF D1 5F 85 C0 78 27 8B 56 10 8B 46 08"); if (f && inside(*(void**)(f + 0x2D))) { g_ctx = *(Ctx***)(f + 0x2D); g_from = g_base; g_to = g_end; } }
    if (g_ctx && client() == GetModuleHandleA(0) && *g_ctx) { ID3D11Device* d = 0; (*g_ctx)->GetDevice(&d); bool ok = able(d); if (d) d->Release(); if (!ok) { snprintf(why, size, "this graphics driver cannot bind a part of a buffer"); return false; } }
    snprintf(why, size, g_ctx ? "where the client writes them was found" : NOT_FOUND); return g_ctx != 0;
}
static bool quiet() { Sleep(50); for (int i = 0; i < 200; i++) { if (!g_plain && !patch::g_in) { Sleep(20); return true; } Sleep(5); } patch::g_stayed = true; return false; }
static bool unhook() { bool ok = true; for (auto& h : g_hook) if (h.was) { if (slot(g_vt + h.slot, h.was, h.to)) h.was = 0; else ok = false; } return quiet() && ok; } // one that somebody else stands on stays, and only passes on
static void drop() { if (g_state != OFF) { forget(); g_state = OFF; } if (g_ring) g_ring->Release(); if (g_c1) g_c1->Release(); if (g_c) g_c->Release(); g_ring = 0; g_c1 = 0; g_c = 0; if (g_arena) VirtualFree(g_arena, 0, MEM_RELEASE); g_arena = 0; }
static bool tidy() { if (!g_c) return true; if (g_state == BEGIN || g_state == ON || g_state == LEAVE || !unhook()) return false; drop(); return true; } // the rest of a switching off that could not wait for the client's next call
static bool other(); // `calls` is on: it stands in the same places
static bool set(bool on) {
    if (!on) { InterlockedCompareExchange(&g_state, OFF, BEGIN); InterlockedCompareExchange(&g_state, LEAVE, ON); for (int i = 0; i < 600 && g_state == LEAVE; i++) Sleep(5); if (g_state == LEAVE) return false; // the client draws nothing: it is done at its next call, and this DLL must stay until then
        return tidy(); }
    if (g_state == BEGIN || g_state == ON || (g_state == LEAVE && InterlockedCompareExchange(&g_state, ON, LEAVE) == LEAVE)) return true; if (!tidy() || !*g_ctx || other()) return false;
    g_c = *g_ctx; g_c->AddRef(); ID3D11Device* d = 0; g_c->GetDevice(&d); bool ok = able(d) && g_c->QueryInterface(__uuidof(ID3D11DeviceContext1), (void**)&g_c1) >= 0 && (void*)g_c1 == (void*)g_c;
    D3D11_BUFFER_DESC b = {RING, D3D11_USAGE_DYNAMIC, D3D11_BIND_CONSTANT_BUFFER, D3D11_CPU_ACCESS_WRITE, 0, 0}; ok = ok && d->CreateBuffer(&b, 0, &g_ring) >= 0; if (d) d->Release(); if (ok) g_arena = (U8*)VirtualAlloc(0, ARENA, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE); if (!ok || !g_arena) { drop(); return false; }
    g_writes = g_same = g_wraps = g_foreign = 0; g_owner = (LONG)g_render; g_plain = 0; g_vt = *(void***)g_c; hooks(); memcpy(g_was, g_vt, sizeof g_was); for (auto& h : g_hook) { h.was = g_was[h.slot]; if (!slot(g_vt + h.slot, h.to, h.was)) { h.was = 0; unhook(); drop(); return false; } } Sleep(20); InterlockedExchange(&g_state, BEGIN); return true;
}
static int tell(char* o, int size) { unsigned w = g_writes; if (g_state == LOST) return snprintf(o, size, "the graphics device is another one now: switch it off and on"); return snprintf(o, size, "%d buffers, written %u, the same again %u%%, ring begun %u times", g_ones, w, w ? (unsigned)(g_same * 100ull / w) : 0, g_wraps); }
} }
