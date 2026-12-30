// tide: in a place with water the client draws a hidden picture of the water's surface in every frame, asks the graphics card whether any of it can be seen, and a little later stands and waits for the answer. While water is in view this does not wait: it takes the answer if it is there, and otherwise goes on as if the water were still in view.
//  - The client goes by its last answer in all later steps of a frame: the mirror and the water itself. So water must never be missing: if the last answer was "not in view", we wait for the new one as the client does, also at the very first question.
//  - So the only thing that comes late is that water is out of view: it is drawn up to three frames longer than needed, behind whatever hides it.
//  - A question that is still open is not put a second time, or its answer would be lost. An answer from an earlier frame is only taken before a new question is put, never in place of the new answer. After two frames without one the client waits for it.
//  - One frame in 64 is the client's alone, to have the time it waits.
// Ours stand at two calls, both on the drawing thread: where the question is put, and where the answer is wanted first. The client's note "I am waiting for an answer" is taken back when we go on without one, so its later steps read `known` and do not wait either. The client puts such questions and waits at four more calls (0xC91982; 0xC90DC6, 0xC91013, 0xC91AA0), but only for the surfaces of its named mirrors, which it makes and keeps apart: never one of these.
#pragma once
extern "C" { __attribute__((used)) void *swlpad_tideAsk, *swlpad_tideWait; }
namespace tweak { namespace tide {
using patch::U8; enum { QUERY = 0x128, OPEN = 0x12C, KNOWN = 0x12D, MOST = 16, PATIENCE = 2, OWN = 64, FORGET = 3 }; // of one surface: its question, whether an answer is still to come, the last answer. FORGET: seconds
struct Late { U8* who; void* query; int age; LONGLONG seen; }; static Late g_late[MOST]; // answers we did not wait for. The client goes by "in view" meanwhile
static void*** g_context; static patch::Call g_call[2]; static unsigned g_turn; static bool g_alone; static U8* g_lead; static int g_since; // the surface with which a round begins
static struct { volatile unsigned there, went, old, hidden, alone; volatile LONGLONG ours, dark, theirs; } g_did; // there: the answer had come. went: gone on without. old: too old, the client waited. hidden: not in view before, so waited too, and how long (dark)
static LONGLONG now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return t.QuadPart; }
static LONGLONG (*g_clock)(), g_long; // a clock of the test's; how long a place is kept
static Late* late(U8* s, bool add) { Late* spare = 0; LONGLONG t = g_clock ? g_clock() : now(); for (auto& l : g_late) { if (l.who == s) { if (l.query == *(void**)(s + QUERY)) { l.seen = t; return &l; } l.who = 0; } else if (l.who && t - l.seen > g_long) l.who = 0; /* that water is gone for good */ if (!l.who && !spare) spare = &l; } if (!add || !spare) return 0; *spare = {s, *(void**)(s + QUERY), 0, t}; return spare; } // a new question in its place: the old one is gone
static bool answer(U8* s) { // is it there? Then it is noted as the client does it. Never waits
    void* q = *(void**)(s + QUERY); if (!q) return true; unsigned long long n = 0; typedef HRESULT (__stdcall *Get)(void*, void*, void*, UINT, UINT); void** c = *g_context; HRESULT r = (*(Get**)c)[0x74 / 4](c, *(void**)((U8*)q + 8), &n, 8, 1); if (r == S_FALSE) return false; if (r >= 0) s[KNOWN] = n != 0; return true;
}
static bool wait(U8* s) { bool r; __asm__ volatile("call *_swlpad_tideWait" : "=a"(r), "+S"(s) :: "ecx", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); return r; }
static void ask(U8* s) { __asm__ volatile("call *_swlpad_tideAsk" : "+D"(s) :: "eax", "ecx", "edx", "memory", "cc", "xmm0", "xmm1", "xmm2", "xmm3", "xmm4", "xmm5", "xmm6", "xmm7"); }
extern "C" { __attribute__((used, force_align_arg_pointer)) void swlpad_tidePut(U8* s) { // the client puts its question
    if (s == g_lead || !g_lead || ++g_since > OWN) { g_lead = s; g_since = 0; g_alone = ++g_turn % OWN == 0; }
    if (Late* l = late(s, false)) { if (!answer(s)) { if (++l->age < PATIENCE && !g_alone) return; s[OPEN] = 1; wait(s); g_did.old = g_did.old + 1; } l->who = 0; } // not put again: `known` still says "in view"
    ask(s); }
__attribute__((used, force_align_arg_pointer)) int swlpad_tideWant(U8* s) { // and wants the answer
    if (!s[OPEN]) return s[KNOWN]; LONGLONG a = now(); // nothing was asked, or only in an earlier frame
    if (g_alone) { bool r = wait(s); g_did.theirs = g_did.theirs + (now() - a); g_did.alone = g_did.alone + 1; return r; }
    if (!s[KNOWN]) { bool r = wait(s); g_did.dark = g_did.dark + (now() - a); g_did.hidden = g_did.hidden + 1; return r; }
    if (answer(s)) { s[OPEN] = 0; g_did.there = g_did.there + 1; } else if (late(s, true)) { s[OPEN] = 0; g_did.went = g_did.went + 1; } else return wait(s);
    g_did.ours = g_did.ours + (now() - a); return s[KNOWN]; } }
__attribute__((naked)) static void onAsk() { __asm__(PATCH_IN "pushl %edi; call _swlpad_tidePut; addl $4,%esp; " PATCH_OUT "ret"); } // the surface in edi
__attribute__((naked)) static void onWant() { __asm__(PATCH_IN "pushl %esi; call _swlpad_tideWant; addl $4,%esp; " PATCH_OUT "ret"); } // in esi; the answer in al
static bool can(char* why, int size) {
    using namespace patch; static bool looked, found; if (!looked) { looked = true; HMODULE m = client(); U8 *p = only(m, "50 8B C6 E8 ?? ?? ?? ?? 8B F8 E8 ?? ?? ?? ?? 46 3B F3 7C E9 5F 5E 5B 5D C2 04 00"), *q = only(m, "52 8B C7 E8 ?? ?? ?? ?? 8B F0 E8 ?? ?? ?? ?? 47 0A D8 3B 7D FC 7C E6 8B 45 08 88 98 02 02 00 00"), *a = p ? target(p + 10) : 0, *w = q ? target(q + 10) : 0;
        found = a && w && target(p + 3) == target(q + 3) && same(a, "53 8B DC 83 EC 08 83 E4 F0 83 C4 04 55 8B 6B 04 89 6C 24 04 8B EC 81 EC 8C 03 00 00 83 BF 28 01 00 00 00 56 0F 84 4F 01 00 00") && same(a + 0x16D, "C6 87 2C 01 00 00 01")
            && same(w, "55 8B EC 83 EC 18 80 BE 2C 01 00 00 00 53 57 0F 84 EF 00 00 00 83 BE 28 01 00 00 00") && same(w + 0x3D, "8B 0D ?? ?? ?? ?? 8B 40 08 8B 11 6A 01 6A 08 8D 7D F0 57 50 51 8B 4A 74") && inside(*(void**)(w + 0x3F));
        if (found) { g_call[0] = {p + 10, (void*)onAsk, a}; g_call[1] = {q + 10, (void*)onWant, w}; swlpad_tideAsk = a; swlpad_tideWait = w; g_context = *(void****)(w + 0x3F); } }
    snprintf(why, size, found ? "changes how it looks" : NOT_FOUND); return found;
}
static bool set(bool on) {
    using namespace patch; bool ok = true; if (on) { LARGE_INTEGER f; QueryPerformanceFrequency(&f); g_long = f.QuadPart * FORGET; memset(g_late, 0, sizeof g_late); g_lead = 0; g_since = 0; g_alone = false; for (int i = 1; i >= 0; i--) ok = lead(g_call[i]) && ok; if (ok) return true; }
    for (auto& c : g_call) ok = undo(c) && ok; return quiet() && ok && !on; // a question still open is simply put again by the client
}
static int tell(char* o, int size) { // since the last time
    static struct { unsigned there, went, old, hidden, alone; LONGLONG ours, dark, theirs; } was; decltype(was) n = {g_did.there, g_did.went, g_did.old, g_did.hidden, g_did.alone, g_did.ours, g_did.dark, g_did.theirs}, w = was; was = n; unsigned in = n.there - w.there + n.went - w.went, hid = n.hidden - w.hidden, own = n.alone - w.alone;
    if (!in && !hid && !own) return snprintf(o, size, "no water about"); LARGE_INTEGER q; QueryPerformanceFrequency(&q); double f = 1e3 / q.QuadPart; auto each = [&](LONGLONG t, unsigned k) { return k ? t * f / k : 0; };
    return snprintf(o, size, "the client takes %.3f ms for an answer about water. In view, %u times: %.3f ms, %u of them without the answer. Out of view, %u times: waited as the client does, %.3f ms. Too old and waited for: %u times", each(n.theirs - w.theirs, own), in, each(n.ours - w.ours, in), n.went - w.went, hid, each(n.dark - w.dark, hid), n.old - w.old);
}
} }
