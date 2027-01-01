// The controller's buttons and the player's own keys. In swlpad.ini a button has the key that the game's command has when nobody has changed any. Somebody who has the dodge on G would then press Shift for nothing, or for something else.
// So such a key is only the name of the command, and what goes out is the key the game really has for it, which our UI passes on ("gamekeys", keynames.h). A key that the player has put into the file on purpose stays as it is. No Windows calls, so it can be tested natively.
#pragma once
#include "keymap.h"
namespace pad {
struct Shipped { const char *layer, *button, *key; };
static const Shipped kShipped[] = { // the buttons beside the hotbar as swlpad.ini comes, whatever is a key of the game's; the core tests compare them with the file
    {"Buttons","A","F"},{"Buttons","Y","SPACE"},{"Buttons","X","X"},{"Buttons","LB","CTRL"},{"Buttons","RB","SHIFT"},{"Buttons","R3","ALT"},{"Buttons","Touch","M"},{"TabTarget","L3","X"},
    {"HoldBack","A","I"},{"HoldBack","B","N"},{"HoldBack","Y","L"},{"HoldBack","LB","G"},{"HoldBack","RB","B"},{"HoldBack","R3","V"},{"HoldStart","DpadUp","SHIFT+V"},{"HoldStart","DpadRight","SHIFT+F"},{"HoldStart","DpadDown","SHIFT+G"},{"HoldStart","DpadLeft","O"},{"HoldStart","RB","K"},
    {"HoldTouch","A","Y"},{"HoldTouch","B","P"},{"HoldTouch","X","SHIFT+J"},{"HoldTouch","Y","SHIFT+I"},{"HoldTouch","RB","H"}};
enum { SURE = 0x80, FREE = GAMEMANY + 1 }; static_assert(SURE == NAMED && FREE + 1 < SURE, "Bind::as is too small"); // as: the number of the command and 1. SURE: the key is certainly meant as its name. FREE and the one after it: G and K, which are in the file though the game has nothing on them
inline Bind usualOf(int as) { int i = (as & ~SURE) - 1; Bind b = {}; if (i >= FREE - 1) b.vk = i == FREE - 1 ? 'G' : 'K'; else if (i == 1 || i == 3) b.vk = i == 1 ? 1 : 2; else if (i >= 0) GameKeys::usual(i, &b); return b; } // abilities 2 and 4 are on the mouse
inline int nameOf(const Bind& b) { // which command has this key when nobody has changed any, as in Bind::as; 0: none
    if (b.vk == DODGE) return gameKey("Movement_Dodge") + 1; if (b.vk <= 0 || b.vk >= 0x100) return 0; for (int as = 1; as < FREE; as++) { Bind u = usualOf(as); if (u.vk && GameKeys::same(u, b)) return as; } return 0; }
inline void nameKeys(Config* c) { // after parseConfig, with a controller. Not [Cursor] and [FrontEnd]: there a key is a key
    auto put = [](Bind& b, bool sure, bool shipped) { if (b.as & SURE) return; /* written as a word, see kWords */ int as = nameOf(b); if (!as && shipped && !b.shift && !b.ctrl && !b.alt) as = b.vk == 'G' ? FREE : b.vk == 'K' ? FREE + 1 : 0; if (b.vk < 3 && !sure) as = 0; b.as = (unsigned char)(as ? as | (sure || shipped || b.vk == DODGE ? SURE : 0) : 0); };
    for (int l = 0; l < c->layers; l++) { if (l && l == c->cursorLayer) continue; Layer& L = c->layer[l]; const bool side = L.mask == 1u << LT || L.mask == 1u << RT;
        for (int i = 0; i < NBTN; i++) { bool shipped = false; for (auto& s : kShipped) { Bind k; if (ieq(s.layer, L.name) && button(s.button) == i && parseBind(s.key, &k) && GameKeys::same(k, L.tap[i])) shipped = true; } put(L.tap[i], side && slot(i), shipped); put(L.hold[i], side && slot(i), false); } }
    for (auto& p : c->page) for (auto& s : p) for (Bind& b : s) put(b, true, false);
}
enum { OWN, REAL, NOTHING, STRAIGHT }; // press the key as it stands in the file; another one, in out; or there is none. STRAIGHT: no key at all, see order.h
inline bool straight(int i) { // may this command of the game be given to it without a key? Not where the client looks at the key itself, or may do so, or where the key has another duty: the reasons are in docs/controls.md
    static const char* const no[] = {"Shortcutbar_2","Shortcutbar_4","Movement_Dodge","Movement_Forward","Movement_Backward","Movement_StrafeLeft","Movement_StrafeRight","Movement_TurnLeft","Movement_TurnRight","Movement_4everForwardToggle","Target_AutoAim","Toggle_Target_Mode","Chat_FastReply","Chat_FastTell"};
    if (i < 0 || i >= GAMEMANY) return false; for (auto n : no) if (!strcmp(n, kGame[i].id)) return false; return true; }
inline int realKey(const GameKeys& g, int as, Bind* out) {
    const int i = (as & ~SURE) - 1; const Bind own = usualOf(as); auto other = [&] { int w = g.exact(GameKeys::plain(own.vk), own.shift, own.ctrl, own.alt); return w >= 0 && w != i && g.how[w] == GameKeys::TOLD; }; *out = own;
    if (i < 0) return OWN; if (i >= GAMEMANY || g.how[i] == GameKeys::UNREAD) return other() ? NOTHING : OWN; if (g.how[i] != GameKeys::TOLD) return OWN; // nobody has said anything: as it comes
    if (!(as & SURE) && other()) return OWN; // somewhere else in the file, and the key does something: then that is what it is there for
    if (!g.key[i].vk) return own.vk < 3 ? OWN : NOTHING; if (GameKeys::same(g.key[i], own)) return OWN; *out = g.key[i]; int& v = out->vk; v = v == 0x10 ? 0xA0 : v == 0x11 ? 0xA2 : v == 0x12 ? 0xA4 : v; return REAL;
}
enum { DIRECT, KEY, SHIFT_, NOROLL }; // the dodge: the client's own command, the key the game has for it, Shift, or the game has no key for it
inline int rollWay(const GameKeys& g, bool direct, Bind* key) { if (direct) return DIRECT; const int d = gameKey("Movement_Dodge"), r = realKey(g, (d + 1) | SURE, key); return r == REAL ? KEY : r == OWN || g.how[d] == GameKeys::UNREAD ? SHIFT_ : NOROLL; }
inline int walkKey(const GameKeys& g, int i) { // of forward, back, left, right, in this order; a key alone
    static const int id[4] = {gameKey("Movement_Forward"), gameKey("Movement_Backward"), gameKey("Movement_StrafeLeft"), gameKey("Movement_StrafeRight")}; Bind b; return realKey(g, (id[i] + 1) | SURE, &b) == REAL && b.vk > 6 && !b.shift && !b.ctrl && !b.alt ? b.vk : usualOf(id[i] + 1).vk; }
}
