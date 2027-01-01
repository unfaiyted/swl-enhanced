// The way a start has gone, as numbers: what began, what was there, how far it came. They lie in the box (session.h), a small file mapped into memory, so they are on the disk also after a crash or a kill. Texts for people are made from them afterwards.
// To note one is a counted number and three plain stores: no lock, no memory, no disk; any thread may do it at any time. docs/logging.md says who may rely on what; tools/swlbox.py reads this table, so keep one step a line.
// BEGINS and then the same step without it: done. BEGINS alone as the last one: that is where it broke. FAILED: tried, and it did not work.
#pragma once
#include <stdint.h>
#include <string.h>
namespace steps {
// name, number (never used again for another one), what the value is ("": nothing, "number", "hex", "ms", "name": steps::name() of a switch or addon), in words
#define SWL_STEPS(X) \
    X(LOADED, 1, "", "our loader is in the program") \
    X(GRAPHICS, 2, "", "the graphics are set up") \
    X(PICTURE, 3, "", "the first picture") \
    X(CORE, 4, "number", "our core, how many were loaded before") \
    X(WORLD, 5, "number", "in the world, zone") \
    X(QUIT, 6, "", "the program was asked to close") \
    X(ADDON, 10, "name", "addon") \
    X(SWITCH, 11, "name", "switch of Perf") \
    X(UI, 12, "number", "a part of our interface has answered, 1 large 2 small 3 desk 4 login") \
    X(LOGIN, 13, "number", "the client's login state") \
    X(LOADING, 14, "number", "a loading screen") \
    X(MODE, 15, "number", "controls, 0 controller 2 the game's own") \
    X(CONTROLLER, 16, "number", "a controller, 1 DualSense 2 XInput 0 gone") \
    X(FOCUS, 17, "number", "the program is in front") \
    X(DEVICE, 18, "hex", "the graphics device was lost") \
    X(CONNECTION, 19, "", "the connection to the server was lost") \
    X(STOOD, 20, "ms", "stood still for") \
    X(HOOKED, 21, "number", "programs of others in this one, how many we know") \
    X(ROOM, 22, "number", "the largest free piece of addresses is below, in MB") \
    X(PANELDLL, 30, "hex", "our part for the launcher, Windows' number if it failed") \
    X(KNOWN, 31, "", "the launcher is one we know") \
    X(WINDOW, 32, "", "the launcher's window") \
    X(FLASH, 33, "", "the launcher's own buttons were found") \
    X(PANEL, 34, "", "our panel was painted") \
    X(START, 35, "", "Start was pressed by us") \
    X(LETGO, 36, "", "our part has let go of the launcher")
enum Code : uint16_t { NONE = 0,
#define X(name, number, value, words) name = number,
    SWL_STEPS(X)
#undef X
    BEGINS = 0x8000, FAILED = 0x4000, WHICH = 0x3FFF };
struct Step { uint32_t ms; uint16_t code, nr; uint32_t value; }; // ms: since the start. nr: the lower half of its number, so that a half written one is known
enum { FIRST = 16, RING = 48, ALL = FIRST + RING, LAST = 16 };
struct Track { uint32_t count; Step first[FIRST], ring[RING]; }; // the beginning stays, of the rest the last ones
struct Sure { uint32_t count; Step last[LAST]; }; // those that were written into the file at once (session::sure), apart from the others: the file can know of them before it knows the rest
static_assert(sizeof(Step) == 12 && sizeof(Track) == 4 + 12 * ALL, "it lies in files");
inline constexpr uint32_t name(const char* s) { uint32_t h = 5381; for (; *s; s++) h = h * 33 + (uint8_t)(*s >= 'A' && *s <= 'Z' ? *s + 32 : *s); return h; } // of fixed names only; who reads it compares with those we have
inline Step add(Track& t, uint32_t code, uint32_t value, uint32_t ms) {
    const uint32_t n = __atomic_fetch_add(&t.count, 1, __ATOMIC_RELAXED); Step& s = n < FIRST ? t.first[n] : t.ring[(n - FIRST) % RING];
    __atomic_store_n(&s.code, (uint16_t)0, __ATOMIC_SEQ_CST); s.ms = ms; s.value = value; s.nr = (uint16_t)n; __atomic_store_n(&s.code, (uint16_t)code, __ATOMIC_RELEASE); return {ms, (uint16_t)code, (uint16_t)n, value}; }
inline int list(const Track& t, Step (&o)[ALL]) { // in their order; what was being written in that moment is left out
    int k = 0; const uint32_t n = t.count; for (uint32_t i = 0; i < n && i < FIRST; i++) if (t.first[i].code && t.first[i].nr == i) o[k++] = t.first[i];
    for (uint32_t i = n > ALL ? n - RING : FIRST; i < n; i++) { const Step& s = t.ring[(i - FIRST) % RING]; if (s.code && s.nr == (uint16_t)i) o[k++] = s; } return k; }
inline int list(const Track& t, const Sure& u, Step (&o)[ALL + LAST]) { // of a file: what had only reached it by session::sure comes behind the rest. nr tells where steps between are missing
    Step a[ALL]; int k = list(t, a); memcpy(o, a, sizeof a); for (uint32_t i = u.count > LAST ? u.count - LAST : 0; i < u.count; i++) { const Step& s = u.last[i % LAST]; if (s.code && (int16_t)(s.nr - (uint16_t)t.count) >= 0) { int at = k++; for (; at && (int16_t)(o[at - 1].nr - s.nr) > 0; at--) o[at] = o[at - 1]; o[at] = s; } } return k; }
inline bool pending(const Track& t, const Sure& u) { // has something begun that never came to an end?
    Step o[ALL + LAST]; const int n = list(t, u, o); for (int i = 0; i < n; i++) if (o[i].code & BEGINS) { bool done = false; for (int k = i + 1; k < n && !done; k++) done = !(o[k].code & BEGINS) && (o[k].code & WHICH) == (o[i].code & WHICH); if (!done) return true; } return false; }
inline const char* words(uint32_t code) { switch (code & WHICH) {
#define X(name, number, value, words) case number: return words;
    SWL_STEPS(X)
#undef X
    } return 0; }
}
