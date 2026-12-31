// The keys of the hotbars for mouse and keyboard (Mode=1, or Mode=2 with extra ones; docs/styles.md): which slot a real key belongs to, and what the game gets instead of it. No Windows calls, so it can be tested natively.
// typing.h asks from the thread that takes the client's messages; the controller thread takes the answers out of the queue and sends the game's own keys. One press of a key is one press of the
// other, down and up; what the keyboard repeats while a key is held does nothing. A key that was let through when it went down is let through until it is up, and the other way round.
#pragma once
#include <atomic>
#include "mapper.h"
namespace pad {
// The keys the game really has for its own commands: as it comes, until our UI passes on what the game says (parseGameKeys in settings.h, names.h).
struct GameKeys {
    enum { USUAL = 0, TOLD = 1, UNREAD = -1 }; Bind key[GAMEMANY] = {}, second[GAMEMANY] = {}; signed char how[GAMEMANY] = {}; // UNREAD: the game said something we do not understand, so its usual key counts. The second key of a command it tells nobody
    GameKeys() { for (int i = 0; i < GAMEMANY; i++) { usual(i, &key[i]); parseBind(kGame[i].second, &second[i]); } }
    static void usual(int i, Bind* b) { *b = Bind(); parseBind(kGame[i].key, b); }
    bool tell(int i, const Bind* b) { signed char h = b ? TOLD : UNREAD; Bind v; if (b) v = *b; else usual(i, &v); if (how[i] == h && same(key[i], v)) return false; how[i] = h; key[i] = v; return true; } // b: vk 0 if there is no key, 0 if it cannot be read. true: something is new
    static bool same(const Bind& a, const Bind& b) { return plain(a.vk) == plain(b.vk) && a.shift == b.shift && a.ctrl == b.ctrl && a.alt == b.alt; }
    static int plain(int vk) { return vk == 0xA0 ? 0x10 : vk == 0xA2 ? 0x11 : vk == 0xA4 ? 0x12 : vk; } // messages do not tell left from right
    int what(int vk, bool shift, bool ctrl, bool alt) const { // what the game would do with it, as the client looks for it: that key with just these modifiers, and if there is none, the key alone. -1: nothing we know of
        for (int plainly = 0; plainly < 2; plainly++) for (int i = 0; i < GAMEMANY; i++) for (const Bind* b : {&key[i], &second[i]}) if (b->vk && plain(b->vk) == vk && (plainly ? !b->shift && !b->ctrl && !b->alt : b->shift == shift && b->ctrl == ctrl && b->alt == alt)) return i; return -1; }
    static int ability(const Bind& b) { if (b.shift || b.ctrl || b.alt) return 0; switch (b.vk) { case 'Q': return 1; case 1: return 2; case '1': return 3; case 2: return 4; case '2': return 5; case 'E': return 6; } return 0; } // which of the six abilities a slot stands for
    Bind real(const Bind& b) const { // what a slot stands for is written as the game's usual key for it; this is the one to press
        if (b.vk >= 0x100 && b.vk != DODGE) return b; Bind none = {}; int i = b.vk == DODGE ? gameKey("Movement_Dodge") : b.vk == 1 ? 1 : b.vk == 2 ? 3 : -1; if (int n = ability(b)) { i = n - 1; none.vk = ABILITY1 + i; if (b.vk < 3) none = b; } else none.vk = NOKEY;
        if (i < 0) for (int j = 0; j < GAMEMANY && i < 0; j++) { Bind u; usual(j, &u); if (u.vk && same(u, b)) i = j; } if (i < 0) return b; return key[i].vk ? key[i] : none; }
};
class KeyMap {
public:
    enum { PASS = 0, EAT = 1, THROUGH = 2, ALTKEY = 0x12, SIZE = 64, ALT_TAP = -1, TARGET = -2, TABKEY = 9, OURS = Desk::SLOTS, ALL = Desk::SLOTS + GAMEMANY }; enum { NO = 0, REST = 1, YES = 2 }; // THROUGH: a mouse button that the game gets after all, see ability(). NO, REST, YES: what a press may do now, see KeyGate
    struct Event { int slot; bool down; Bind act; }; // slot ALT_TAP: Alt was pressed alone, so the game gets it after all. TARGET: Tab, with act for the next or the last enemy, which is only chosen. From OURS on: another key for something of the game. act without a key: only to be shown
    void set(const Desk& d, const GameKeys& g) { tab = d.tabKey != 0; theirs = g; rests = d.instead; alt = false; // a hotbar that is off, a slot it does not have, and an empty one take no key
        for (int i = 0; i < ALL; i++) { key[i] = act[i] = Bind(); number[i] = 0; if (i >= OURS) { key[i] = d.move[i - OURS]; act[i] = g.key[i - OURS]; } else if (d.on[i / Desk::WIDE] && i % Desk::WIDE < d.count[i / Desk::WIDE] && d.act[i].vk && d.act[i].vk != NONE) { key[i] = d.keyOf(i); act[i] = g.real(d.act[i]); number[i] = (signed char)GameKeys::ability(d.act[i]); }
            if (key[i].vk == NONE || (key[i].vk < 3 && !d.instead)) key[i].vk = 0; /* beside the game's own bar the left and the right button stay the game's */ if (!key[i].vk) act[i].vk = 0; alt |= act[i].vk && key[i].vk && key[i].alt; } }
    // A real key goes down. again: the keyboard repeats it. may: it counts for the hotbars now
    int down(int vk, bool shift, bool ctrl, bool altHeld, bool again, int may) {
        vk &= 255; if (live[vk]) { if (again) return EAT; end(vk); } // its end was never seen
        if (again) return PASS; if (vk == ALTKEY) { if (may != YES || !alt) return PASS; live[vk] = ALTS; used = false; return EAT; }
        if (may == NO) return PASS; const bool a = altHeld || live[ALTKEY]; int s = -1; if (may == YES) { s = find(vk, shift, ctrl, a); if (s < 0 && ctrl) s = find(vk, shift, false, a); // Ctrl is the game's help with aiming, and is held while other keys are pressed
            if (s < 0 && vk == TABKEY && tab && !a) { live[vk] = TABS; Bind b = {}; b.vk = shift ? TARGETPREV : TARGETNEXT; push({TARGET, true, b}); return EAT; } } // Tab on a slot comes first; with Alt it changes windows
        if (s < 0 && rests && !(vk == TABKEY && a)) if (int w = theirs.what(vk, shift, ctrl, a); w >= 0 && w < BARKEYS) { live[vk] = DEAD; if (a) used = true; return EAT; } // the game's own bar is out of sight, so its keys do nothing by themselves
        if (s < 0) { if (live[ALTKEY]) used = true; return PASS; } if (a) used = true; live[vk] = (short)(s + 1); held[s] = act[s]; if (vk < 3 && number[s] && through) held[s] = Bind(); push({s, true, held[s]}); return held[s].vk ? EAT : THROUGH;
    }
    int up(int vk) { vk &= 255; int s = live[vk]; if (!s) return PASS; bool pass = s > 0 && s <= ALL && !held[s - 1].vk; end(vk); return pass ? THROUGH : EAT; }
    bool turned(int vk) const { return live[vk & 255] != 0; }
    int ability(int vk) const { int s = live[vk & 255]; return s > 0 && s <= ALL && !held[s - 1].vk ? number[s - 1] : 0; } // the left or the right button is held for that ability: the click goes to the game, which talks or opens if there is somebody or a door, and otherwise uses it (noattack.h). 0: it is not
    bool through = false; // that way is open: the places in the client were found
    bool take(Event& e) { unsigned r = out.load(std::memory_order_relaxed); if (r == in.load(std::memory_order_acquire)) return false; e = q[r % SIZE]; out.store(r + 1, std::memory_order_release); return true; }
    void forget() { for (auto& l : live) l = 0; used = false; } // another window is in front, or the style is left: whoever calls lets go of what is held
private:
    enum { ALTS = 1000, TABS, DEAD }; Bind key[ALL] = {}, act[ALL] = {}, held[ALL] = {}; signed char number[ALL] = {}; short live[256] = {}; bool alt = false, used = false, tab = false, rests = false; GameKeys theirs; Event q[SIZE]; std::atomic<unsigned> in{0}, out{0}; // held: what went down, which is what has to go up, also if the slot was changed meanwhile
    int find(int vk, bool shift, bool ctrl, bool a) const { for (int i = 0; i < ALL; i++) if (key[i].vk && act[i].vk && GameKeys::plain(key[i].vk) == vk && key[i].shift == shift && key[i].ctrl == ctrl && key[i].alt == a) return i; return -1; }
    void end(int vk) { int s = live[vk]; live[vk] = 0; if (s == ALTS) { if (!used) push({ALT_TAP, true, {}}); } else if (s && s < ALTS) push({s - 1, false, held[s - 1]}); }
    void push(const Event& e) { unsigned w = in.load(std::memory_order_relaxed); if (w - out.load(std::memory_order_acquire) >= SIZE) return; q[w % SIZE] = e; in.store(w + 1, std::memory_order_release); }
};
// May the keys belong to the hotbars now? NO: somebody may be typing, or the UI of this style is not there, so nothing at all is held back. REST: only the keys of the game's own bar are. YES: all of it. Enter and / may open the game's chat line before the
// UI can say so, so for a moment after them nothing is turned. With a pointer on the screen the keys go on: the UI also says that somebody types while a window is open that wants keys for itself.
struct KeyGate {
    enum { WAIT = 400, SETTLE = 300 }; uint32_t openedAt = 0, frontAt = 0; bool opened = false, front = false;
    void chat(uint32_t t) { openedAt = t; opened = true; }
    int may(bool style, bool inFront, bool world, int field, bool typing, bool window, uint32_t t) { // field: 0 no text field of the game has the keyboard, 1 one has, -1 nobody has said. window: one of ours that a controller works in
        if (inFront != front) { front = inFront; frontAt = t; } if (opened && t - openedAt >= WAIT) opened = false; if (!style || !front || !world || field != 0 || typing || opened) return KeyMap::NO; return window || t - frontAt < SETTLE ? KeyMap::REST : KeyMap::YES;
    }
};
// What a slot may ask of the core when it is clicked: keys of the game, items, mounts, pets, emotes and the dodge. Never Enter or Escape, nor a window of the controller's UI.
inline bool deskAct(const Bind& b) { return b.vk > 0 && (b.vk < 0x100 || b.vk >= TAG || b.vk == DODGE) && b.vk != 0x0D && b.vk != 0x1B && !b.alt && !(b.vk == 0x70 && b.ctrl); }
}
