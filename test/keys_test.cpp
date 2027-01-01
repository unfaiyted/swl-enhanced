// The keys of the hotbars for mouse and keyboard (src/keymap.h): a key that is held while another window was in front. Its press is over for us, and the keyboard goes on repeating it
#include <stdio.h>
#include <string>
#include "../src/settings.h"
#include "../src/keymap.h"
using namespace pad;
static int bad; static void ok(const char* what, bool yes) { printf("%s keys: %s\n", yes ? "ok  " : "FAIL", what); bad |= !yes; }
static void quiet(const char*, ...) {}
int main() {
    static Config c; static char t[] = "[Settings]\nMode=1\nHotbarTrial=1\n[Style1]\n"; parseConfig(t, &c, quiet); static GameKeys G; static KeyMap m; m.set(c.desk, G); const int E = KeyMap::EAT, P = KeyMap::PASS, YES = KeyMap::YES, REST = KeyMap::REST, NO = KeyMap::NO;
    auto dn = [&](int vk, int may, bool again = false, bool shift = false) { return m.down(vk, shift, false, false, again, may); }; auto events = [&] { int n = 0; for (KeyMap::Event e; m.take(e);) n++; return n; };
    ok("a key of a slot is ours, with its repeats", dn('1', YES) == E && dn('1', YES, true) == E && events() == 1); m.forget();
    ok("held over another window: its repeats are not the game's", dn('1', YES, true) == E && dn('1', REST, true) == E); ok("and press nothing", !events() && !m.turned('1')); ok("let go and pressed again it counts, once", m.up('1') == P && dn('1', YES) == E && events() == 1); m.up('1'); events();
    dn(9, YES); m.forget(); ok("Tab the same", dn(9, YES, true) == E); m.up(9); events(); ok("with Shift beside it, too", dn('1', YES, true, true) == E); ok("a letter that is on no slot goes on as ever: you walk", dn('W', YES) == P && dn('W', YES, true) == P && dn('W', REST, true) == P);
    ok("in a text field all of them repeat", dn('1', NO, true) == P && dn(9, NO, true) == P); m.forget();
    ok("begun in a text field it is a letter, and its repeats are, too, when the field is gone meanwhile", dn('1', NO) == P && dn('1', NO, true) == P && dn('1', YES, true) == P && dn('1', REST, true) == P && !events()); ok("until it is let go", m.up('1') == P && dn('1', YES) == E && events() == 1);
    ok("and begun for a slot it stays ours when a text field comes", dn('1', NO, true) == E && m.up('1') == E && events() == 1); ok("nor is a letter of then remembered after another window was in front", dn('1', NO) == P && (m.forget(), dn('1', YES, true) == E)); m.up('1'); events(); Desk none; m.set(none, G); ok("without our hotbars, too", dn('5', YES, true) == P && dn(9, YES, true) == P); return bad;
}
