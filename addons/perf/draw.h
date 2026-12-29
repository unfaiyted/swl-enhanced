// What the switches about drawing decide, without Windows, so test/draw_test.cpp can check it.
#pragma once
#include <stdint.h>
#include <math.h>
#include <atomic>
namespace perf {
// ---------- a value of the client that we lower while a switch is on ----------
// The client may set it anew at any time (the player moves a slider): what is there and not from us is the player's own from then on, and is what comes back in the end.
// It cannot be told apart if the player moves it to exactly our value: then the old one comes back. The four or five places in the client that set each of them are not worth a hook for that.
template <class T> struct Held { T user{}, ours{}; bool on = false; };
template <class T> static inline T follow(Held<T>& h, T now, T target, bool more, bool on) { // target: what we would like. more: a higher value is less work. Returns what should be there. Never more work than the player asked for
    if (!h.on || now != h.ours) h.user = now;
    T to = !on ? h.user : more ? (target > h.user ? target : h.user) : (target < h.user ? target : h.user); h.on = to != h.user; h.ours = to; return to;
}

// ---------- which resource belongs to a view ----------
// Only one thread asks (the render thread); any thread may tell that an address has been given to a new view.
struct Views {
    enum { N = 4096 }; struct { std::atomic<uintptr_t> view; uintptr_t res; } at[N];
    static unsigned slot(uintptr_t v) { return (unsigned)((uint32_t)(v >> 3) * 2654435761u >> 20); }
    bool get(uintptr_t v, uintptr_t* r) { auto& s = at[slot(v)]; if (s.view.load(std::memory_order_acquire) != v) return false; *r = s.res; return true; }
    void put(uintptr_t v, uintptr_t r) { auto& s = at[slot(v)]; s.view.store(0, std::memory_order_relaxed); s.res = r; s.view.store(v, std::memory_order_release); }
    void forget(uintptr_t v) { auto& s = at[slot(v)]; uintptr_t was = v; s.view.compare_exchange_strong(was, 0); }
    void clear() { for (auto& s : at) s.view.store(0); }
};

// ---------- the same bytes again? ----------
// For one frame: how many uploads bring what this frame has uploaded already, and how many what their own buffer holds anyway.
struct Repeats {
    enum { N = 1 << 14 }; uint64_t seen[N]; int uploads, again, same; void start() { for (auto& s : seen) s = 0; uploads = again = same = 0; }
    static uint64_t hash(const void* p, int bytes) { const uint32_t* w = (const uint32_t*)p; uint64_t h = 1469598103934665603ull ^ (unsigned)bytes; for (int i = 0; i < bytes / 4; i++) h = (h ^ w[i]) * 1099511628211ull, h ^= h >> 29; return h ? h : 1; }
    bool find(uint64_t h) { for (unsigned i = (unsigned)h % N, k = 0; k < 64; k++, i = (i + 1) % N) { if (seen[i] == h) return true; if (!seen[i]) { seen[i] = h; return false; } } return false; }
    void add(uintptr_t buffer, const void* p, int bytes) { uint64_t h = hash(p, bytes), own = (h ^ buffer * 0x9E3779B97F4A7C15ull) | 1; uploads++; again += find(h); same += find(own); } // `own`: this buffer had these bytes before, in this frame
};

// ---------- which shaders of another kind can be used yet ----------
// One is made at a time, so that the client's own never wait long behind ours. What came back unfinished is not asked for again: that kind of thing is drawn singly for good. Only the render thread is here.
struct Wanted {
    enum { N = 4096 }; enum State : char { NONE, WAITS, ASKED, FAILED, READY }; struct { const void* id; State state; unsigned seen; } at[N]; int waiting, failed, finished; const void* flight; unsigned now; // flight: the one being made. now: the frame, set by whoever asks
    int slot(const void* id) { unsigned h = (unsigned)((uintptr_t)id >> 3) * 2654435761u >> 20; for (int k = 0; k < N; k++) { int i = (h + k) % N; if (at[i].id == id || !at[i].id) return i; } return -1; }
    // One the client has no use for yet. queued: its worker still has it on its list or in hand (read before `ready`). may: there is room for one of ours now. true: ask for it
    bool look(const void* id, bool queued, bool ready, bool may) {
        int i = slot(id); if (i < 0) return false; auto& e = at[i]; if (!e.id) { if (ready) return false; e.id = id; e.state = WAITS; waiting++; } e.seen = now;
        if (flight == id && (ready || !queued)) flight = 0;
        if (ready) { if (e.state != READY) { (e.state == FAILED ? failed : waiting)--; finished++; e.state = READY; } return false; }
        if (e.state == READY) { finished--; waiting++; e.state = WAITS; } // the client has thrown it away
        if (e.state == FAILED || queued) return false; if (e.state == ASKED) { waiting--; failed++; e.state = FAILED; return false; }
        if (flight || !may) return false; e.state = ASKED; flight = id; return true;
    }
    // How is the one being made? To be asked every frame, as nobody may ever draw it again: without this the next one would wait for that for ever. is: what the client has for it now, another one or 0 if it has thrown ours away
    void settle(const void* is, bool queued, bool ready) {
        if (!flight) return; if (is != flight) { auto& e = at[slot(flight)]; if (e.state == ASKED) e.state = WAITS; flight = 0; } else if (ready || !queued) { unsigned& s = at[slot(flight)].seen; unsigned was = s; look(flight, queued, ready, false); s = was; }
    }
    int here(unsigned frames) const { int n = 0; for (auto& e : at) n += (e.state == WAITS || e.state == ASKED) && now - e.seen < frames; return n; } // still to be made, of what was to be drawn lately
};
}
