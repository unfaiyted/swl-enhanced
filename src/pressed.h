// Did the player press something? Our interface asks the DLL for a key, a journey or an Enter with a line in the game's log, and every other Flash addon of the game can write such a line, too. So the lines that act in the world count only shortly after a real press, and each press carries out one of each kind.
// Presses are keys and mouse buttons as they reach the client's queue, without the ones we send ourselves (typing.h), and the buttons of the controller. Letting go counts as the same press, later: our slots act when the button goes up. No Windows in here, so it can be tested by itself (test/pressed_test.cpp).
#pragma once
#include <stdint.h>
#include "due.h"
namespace realpress {
enum Kind { ACT, TRAVEL, ENTER, PROBE, KINDS }; enum { KEEP = 8, PAD = 0x1000 };
static const int WITHIN[KINDS] = {1000, 2000, 10000, 10000}; // ms. ACT: a slot that was clicked; the way through the UI and the log takes 50 to 100, a second leaves room for a hitch. TRAVEL: the same through a list of the map. ENTER: a line waits for its turn, for a window to close, or 1.5 s for the one you follow to be your target. A line finished in our typing bar needs none of this: it is proof itself, however old (finished() in typing.h). PROBE: the Enter for /padecho, with which the UI finds out how lines get to the game. It goes before the first line of a session, and must not use up the press that line needs
struct Book {
    struct One { volatile int code; volatile uint32_t when, at; } last[KEEP] = {}; volatile uint32_t n = 0; uint32_t spent[KINDS] = {};
    void down(int code, uint32_t when, uint32_t now) { // when: the time of the message, as one and the same may be seen twice
        const uint32_t have = n; if (have) { const One& o = last[(have - 1) % KEEP]; if (o.code == code && o.when == when) return; }
        One& o = last[__atomic_load_n(&n, __ATOMIC_ACQUIRE) % KEEP]; o.code = code; o.when = when; o.at = now; __atomic_add_fetch(&n, 1, __ATOMIC_RELEASE); // two threads at the same moment (a key and the controller): one of the two presses may be lost, nothing else
    }
    void up(int code, uint32_t now) { const uint32_t have = n; for (uint32_t i = 1; i <= KEEP && i <= have; i++) if (One& o = last[(have - i) % KEEP]; o.code == code) { o.at = now; return; } }
    bool take(Kind k, uint32_t now) { // asked by one thread only
        const uint32_t have = __atomic_load_n(&n, __ATOMIC_ACQUIRE); uint32_t i = spent[k]; if (have - i > KEEP) i = have - KEEP;
        for (; i != have; i++) if (due::age(now, last[i % KEEP].at) < WITHIN[k]) { spent[k] = i + 1; return true; }
        spent[k] = have; return false;
    }
};
static Book g_book; static volatile uint32_t g_fight; // fight: when the UI has last said whether you are in one
// The game's own key for the sprint. The addon Sprint leaves a sprint alone that you have ended yourself, and only here is it known whether you have. key: 0 for none. at: when it was last pressed, by you or by a button or slot that stands for it
struct Toggle { volatile int key = 'X'; volatile uint32_t at = 0; uint32_t seen = 0; void down(int vk, uint32_t when) { if (vk && vk == key) at = due::stamp(when); } bool news() { const uint32_t a = at; if (a == seen) return false; seen = a; return true; } }; // news: once for each, also if one message was seen twice. Asked by one thread only
static Toggle g_sprint;
static void buttons(uint32_t now, uint32_t held) { static uint32_t was; if (held == was) return; for (int i = 0; i < 32; i++) if ((held ^ was) >> i & 1) { if (held >> i & 1) g_book.down(PAD + i, now, now); else g_book.up(PAD + i, now); } was = held; }
static bool allowed(Kind k, uint32_t now, bool sees, void (*log)(const char*, ...)) { // sees: our hook sits in the client's queue. Without it nobody knows of presses, and everything goes on as before
    if (!sees || g_book.take(k, now)) return true; static int lines; static const char* const WHAT[KINDS] = {"a click on a slot", "a journey", "an Enter", "an Enter to try the way"}; if (lines++ < 20) log("asked for %s, but nothing was pressed: left out", WHAT[k]); return false; }
static void fight(const char* key, uint32_t now) { if (key[0] == 'c' && key[1] == 'o' && key[2] == 'm' && key[3] == 'b') g_fight = due::stamp(now); }
}
