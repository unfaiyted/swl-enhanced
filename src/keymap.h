// The keys of the hotbars for mouse and keyboard (Mode=1, or Mode=2 with extra ones; docs/styles.md): which slot a real key belongs to, and what the game gets instead of it. No Windows calls, so it can be tested natively.
// typing.h asks from the thread that takes the client's messages; the controller thread takes the answers out of the queue and sends the game's own keys. One press of a key is one press of the
// other, down and up; what the keyboard repeats while a key is held does nothing. A key that was let through when it went down is let through until it is up, and the other way round.
#pragma once
#include <atomic>
#include "mapper.h"
namespace pad {
class KeyMap {
public:
    enum { PASS = 0, EAT = 1, ALTKEY = 0x12, SIZE = 64, ALT_TAP = -1, TARGET = -2, TABKEY = 9 };
    struct Event { int slot; bool down; Bind act; }; // slot ALT_TAP: Alt was pressed alone, so the game gets it after all. TARGET: Tab, with act for the next or the last enemy, which is only chosen
    void set(const Desk& d) { tab = d.tabKey != 0; // a hotbar that is off, a slot it does not have, and an empty one take no key
        for (int i = 0; i < Desk::SLOTS; i++) { key[i] = d.on[i / Desk::WIDE] && i % Desk::WIDE < d.count[i / Desk::WIDE] ? d.keyOf(i) : Bind(); act[i] = d.act[i]; if (act[i].vk == NONE || key[i].vk == NONE) act[i].vk = 0; }
        alt = false; for (int i = 0; i < Desk::SLOTS; i++) alt |= act[i].vk && key[i].vk && key[i].alt; }
    // A real key goes down. again: the keyboard repeats it. may: it counts for the hotbars now
    int down(int vk, bool shift, bool ctrl, bool altHeld, bool again, bool may) {
        vk &= 255; if (live[vk]) { if (again) return EAT; end(vk); } // its end was never seen
        if (again) return PASS; if (vk == ALTKEY) { if (!may || !alt) return PASS; live[vk] = ALTS; used = false; return EAT; }
        if (!may) return PASS; const bool a = altHeld || live[ALTKEY]; int s = find(vk, shift, ctrl, a); if (s < 0 && ctrl) s = find(vk, shift, false, a); // Ctrl is the game's help with aiming, and is held while other keys are pressed
        if (s < 0 && vk == TABKEY && tab && !a) { live[vk] = TABS; Bind b = {}; b.vk = shift ? TARGETPREV : TARGETNEXT; push({TARGET, true, b}); return EAT; } // Tab on a slot comes first; with Alt it changes windows
        if (s < 0) { if (live[ALTKEY]) used = true; return PASS; } if (a) used = true; live[vk] = (signed char)(s + 1); held[s] = act[s]; push({s, true, act[s]}); return EAT;
    }
    int up(int vk) { vk &= 255; if (!live[vk]) return PASS; end(vk); return EAT; }
    bool turned(int vk) const { return live[vk & 255] != 0; }
    bool take(Event& e) { unsigned r = out.load(std::memory_order_relaxed); if (r == in.load(std::memory_order_acquire)) return false; e = q[r % SIZE]; out.store(r + 1, std::memory_order_release); return true; }
    void forget() { for (auto& l : live) l = 0; used = false; } // another window is in front, or the style is left: whoever calls lets go of what is held
private:
    enum { ALTS = 127, TABS = 126 }; Bind key[Desk::SLOTS] = {}, act[Desk::SLOTS] = {}, held[Desk::SLOTS] = {}; signed char live[256] = {}; bool alt = false, used = false, tab = false; Event q[SIZE]; std::atomic<unsigned> in{0}, out{0}; // held: what went down, which is what has to go up, also if the slot was changed meanwhile
    int find(int vk, bool shift, bool ctrl, bool a) const { for (int i = 0; i < Desk::SLOTS; i++) if (key[i].vk && act[i].vk && plain(key[i].vk) == vk && key[i].shift == shift && key[i].ctrl == ctrl && key[i].alt == a) return i; return -1; }
    static int plain(int vk) { return vk == 0xA0 ? 0x10 : vk == 0xA2 ? 0x11 : vk == 0xA4 ? ALTKEY : vk; } // messages do not tell left from right
    void end(int vk) { int s = live[vk]; live[vk] = 0; if (s == ALTS) { if (!used) push({ALT_TAP, true, {}}); } else if (s && s != TABS) push({s - 1, false, held[s - 1]}); }
    void push(const Event& e) { unsigned w = in.load(std::memory_order_relaxed); if (w - out.load(std::memory_order_acquire) >= SIZE) return; q[w % SIZE] = e; in.store(w + 1, std::memory_order_release); }
};
// May the keys belong to the hotbars now? Only while the UI of this style is there and says that nobody is typing. Enter and / may open the game's chat line before the UI can say so, so for a moment after them nothing is turned.
struct KeyGate {
    enum { WAIT = 400, SETTLE = 300 }; uint32_t openedAt = 0, frontAt = 0; bool opened = false, front = false;
    void chat(uint32_t t) { openedAt = t; opened = true; }
    bool may(bool style, bool inFront, bool world, int field, bool typing, bool pointer, uint32_t t) { // field: 0 no text field of the game has the keyboard, 1 one has, -1 nobody has said
        if (inFront != front) { front = inFront; frontAt = t; } if (opened && t - openedAt >= WAIT) opened = false; return style && front && t - frontAt >= SETTLE && world && field == 0 && !typing && !pointer && !opened;
    }
};
// What a slot may ask of the core when it is clicked: keys of the game, items, mounts, pets and emotes. Never Enter or Escape, nor a window of the controller's UI.
inline bool deskAct(const Bind& b) { return b.vk > 0 && (b.vk < 0x100 || b.vk >= TAG) && b.vk != 0x0D && b.vk != 0x1B && !b.alt && !(b.vk == 0x70 && b.ctrl); }
}
