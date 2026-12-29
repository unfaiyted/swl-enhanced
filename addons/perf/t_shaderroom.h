// shaderroom: when it starts the client copies every ready-made shader that fits the options into its own memory, about 36,600 or 216 MB, and keeps them all. Only one or two thousand are ever used. This gives the code of the others back to the client's allocator; if one is wanted later, it comes from the file (t_shipped.h).
//  - Why nobody misses it: the code is read when the Direct3D object is made (0xDBD3A0), when a layout of vertices is added to one that has its object (0xDBD2E0), when shaders made on this computer are saved (0xDC05B0) or copied (0xDBDC9C). So we leave alone whatever has an object, waits to be made, or was noted for saving.
//  - Only what is the same in the file, byte for byte, compared right before.
//  - Where: between two frames on the thread that draws. It alone asks for shaders and puts them on the list for the client's second thread, so nobody can be in between "there is code" and using it. Under the entry's lock, and after the client itself has found the entry again by its key.
//  - Not after the client has started its shaders all over (it does that for some options of the picture): from then on it draws with simpler ones while a missing one is made, which would be seen.
// Switched off, it gives nothing back any more, but the way to the file stays open for what is gone. If our DLL goes altogether, the client makes what it misses itself.
#pragma once
#include "t_shipped.h"
namespace tweak { namespace shaderroom {
using namespace shipping; enum { JOB = 5, EACH = 48, FRAMES = 300 }; static HANDLE g_mover; static volatile LONG g_stop; static bool g_leaving; // leaving: the addon ends
struct One { U8 *map, *entry, *code; U len; ::shipped::Item* item; int kind; U8 key[32]; }; static One g_batch[EACH]; static int g_n;
static struct { volatile LONG given, bytes, kept, state; } g_did; enum { WAITS, WORKS, DONE, NOT }; // kept: not the same in the file, or changed meanwhile
static bool background() { return !at<volatile U8>(g_shaders, 0x3D); }
static void give() { // on the thread that draws
    if (background()) { g_did.kept += g_n; return; } U8** list = at<U8**>(g_shaders, 4); U n = at<U>(g_shaders, 8); typedef U8*(__stdcall * Find)(U8*, const U8*); typedef void(__cdecl * Free)(void*);
    for (int i = 0; i < g_n; i++) { One& o = g_batch[i]; bool is = false; for (U k = 0; k < n && !is; k++) for (int s = 0; s < 6; s++) is |= at<U8*>(list[k], s * 4) == o.map; auto e = o.entry; bool gone = false;
        if (is && ((Find)g_find)(o.map, o.key) == e && TryEnterCriticalSection(&at<CRITICAL_SECTION>(e, 0x30))) { if (!at<void*>(e, 0x24) && !at<U8>(e, 0x58) && at<U8*>(e, 0x28) == o.code && at<U>(e, 0x2C) == o.len) { o.item->given = 1; at<U8*>(e, 0x28) = 0; at<U>(e, 0x2C) = 0; ((Free)g_give)(o.code); gone = true; } LeaveCriticalSection(&at<CRITICAL_SECTION>(e, 0x30)); }
        if (gone) { g_did.given++; g_did.bytes += o.len; } else g_did.kept++; }
}
static DWORD WINAPI mover(void*) {
    SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL); LONG from = frame::g_count; g_did.state = WAITS; while (!g_stop && (g_ready == 0 || (g_ready > 0 && !g_full) || frame::g_count - from < FRAMES || !at<volatile U8>(g_shaders, 0x3C))) Sleep(50); if (g_stop) return 0; if (g_ready < 0 || background()) { g_did.state = NOT; return 0; }
    std::vector<One> v; std::vector<U8*> noted; bool whole; { Peek peek; whole = shipping::walk(peek, [&](U8* object, U8* m, Map& d, U8* e, Entry& x) { if (!x.code || x.object || x.queued || !x.len) return !g_stop; char name[64] = {}; U cap; char* far_ = 0; if (!peek(cap, object + 0x2C) || (cap >= 16 && !peek(far_, object + 0x18)) ) return false; for (int i = 0; i < 63; i++) if (!peek(name[i], (cap >= 16 ? far_ : (char*)object + 0x18) + i) || !name[i]) break;
            if (auto i = g_index.find(::shipped::id(name, d.kind, x.key)); i && i->len == x.len) { One o = {m, e, x.code, x.len, i, d.kind, {}}; memcpy(o.key, x.key, 32); v.push_back(o); } return !g_stop; });
        // what is noted for saving: a tree in each group, its nodes: smaller, above, larger, entry
        U8* last = 0; for (size_t i = 0; whole && i < v.size(); i++) if (v[i].map != last) { last = v[i].map; U8 *head, *n[4]; if (!peek(head, last + 0xD8) || !peek(n, head)) { whole = false; break; } std::vector<U8*> todo = {n[1]}; for (U k = 0; !todo.empty();) { U8* t = todo.back(); todo.pop_back(); if (t == head) continue; if (++k > 100000 || !peek(n, t)) { whole = false; break; } noted.push_back(n[3]); todo.push_back(n[0]); todo.push_back(n[2]); } } }
    if (g_stop) return 0; File f; if (!whole || !f.open(g_file)) { g_did.state = NOT; return 0; } std::sort(noted.begin(), noted.end()); std::sort(v.begin(), v.end(), [](const One& a, const One& b) { return a.item->at < b.item->at; }); g_did.state = WORKS; std::vector<U8> a(::shipped::KEY + 4 + ::shipped::MOST), b(::shipped::MOST);
    for (size_t i = 0; i < v.size() && !g_stop;) { g_n = 0; { Peek peek; for (; i < v.size() && g_n < EACH; i++) { One& o = v[i]; if (std::binary_search(noted.begin(), noted.end(), o.entry)) continue; if (f.read(o.item->at, a.data(), ::shipped::KEY + 4 + o.len) && !memcmp(a.data(), o.key, 32) && ::shipped::whole(a.data() + 36, o.len, o.kind) && peek.h && swlpad_peek(b.data(), o.code, o.len) && !memcmp(a.data() + 36, b.data(), o.len)) g_batch[g_n++] = o; else g_did.kept++; } }
        if (g_n) { frame::post(JOB, give); while (!frame::done(JOB, 50)) if (g_stop) return 0; } }
    if (!g_stop) g_did.state = DONE; return 0;
}
static bool set(bool on) {
    if (on) { g_did.state = WAITS; if (!frame::hold()) return false; if (!start(ROOM)) { frame::drop(); return false; } g_stop = 0; g_mover = CreateThread(0, 0, mover, 0, 0, 0); if (g_mover) return true; stop(ROOM); frame::drop(); return false; }
    g_stop = 1; bool ok = WaitForSingleObject(g_mover, 4000) == WAIT_OBJECT_0; CloseHandle(g_mover); g_mover = 0; frame::done(JOB, 200); bool idle = frame::drop(); frame::g_due[JOB] = 0; ok = ok && idle; if (g_did.given && !g_leaving) return ok; return stop(ROOM) && ok;
}
static bool leave() { g_leaving = true; return stop(ROOM); } // the addon ends: also if it was switched off before
static int tell(char* o, int size) { static const char* const S[] = {"waits for the list of the file and some frames", "at work", "done", "nothing done: the client's shaders or the file are not as expected"}; return snprintf(o, size, "%s; %ld shaders given back, %.1f MB, %ld left alone; %ld fetched again, %ld took too long", S[g_did.state], g_did.given, g_did.bytes / 1048576., g_did.kept, g_sum.again, g_sum.late); }
} }
