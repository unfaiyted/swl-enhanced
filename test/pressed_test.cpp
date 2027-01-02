// The rule that lines from the log act only after a real press (src/pressed.h), and that following ends when nobody says any more whether you fight (addons/follow/follow.h)
#include <stdio.h>
#include <initializer_list>
#include "../src/pressed.h"
#include "../addons/follow/follow.h"
using namespace realpress; static int bad; static void ok(const char* what, bool yes) { printf("%s pressed: %s\n", yes ? "ok  " : "FAIL", what); bad |= !yes; }
static int told; static void log_(const char*, ...) { told++; }
int main() {
    for (uint32_t t : {5000u, 0xFFFFFF00u, 0x7FFFFFF0u}) { // also where the clock turns over
        Book b; ok("a line without a press does nothing", !b.take(ACT, t) && !b.take(TRAVEL, t) && !b.take(ENTER, t));
        b.down(1, t, t); ok("one press, two lines: one act", b.take(ACT, t + 60) && !b.take(ACT, t + 61)); ok("one of each kind", b.take(ENTER, t + 70) && b.take(TRAVEL, t + 80) && !b.take(ENTER, t + 90));
        b.down(1, t + 200, t + 200); b.down(1, t + 280, t + 280); ok("two quick clicks before we look: both", b.take(ACT, t + 320) && b.take(ACT, t + 320) && !b.take(ACT, t + 320));
        b.down(1, t + 400, t + 400); b.down(1, t + 400, t + 401); ok("the same message seen twice is one press", b.take(ACT, t + 420) && !b.take(ACT, t + 420));
        b.down(1, t + 1000, t + 1000); ok("too late", !b.take(ACT, t + 2000) && b.take(TRAVEL, t + 2000)); b.down(1, t + 3000, t + 3000); b.up(1, t + 5000); ok("held long and let go: from the letting go", b.take(ACT, t + 5100) && !b.take(ACT, t + 5100));
        for (uint32_t i = 0; i < 50; i++) b.down('A' + i % 20, t + 6000 + i, t + 6000 + i); int n = 0; while (n < 99 && b.take(ENTER, t + 6100)) n++; ok("many presses earn no more than eight", n == KEEP);
    }
    for (uint32_t t : {5000u, 0xFFFFFF00u}) { Book b; b.down(13, t, t); ok("to try the way uses up no press of the line behind it, and only once", b.take(PROBE, t + 500) && !b.take(PROBE, t + 600) && b.take(ENTER, t + 1700) && !b.take(ENTER, t + 1800)); }
    buttons(100, 1); buttons(110, 1); buttons(120, 0); ok("a button of the controller is a press", allowed(ACT, 130, true, log_) && !allowed(ACT, 131, true, log_) && told == 1); ok("without our hook nobody knows: as before", allowed(ACT, 9000, false, log_) && told == 1);
    for (uint32_t t : {5000u, 0u, 0xFFFFFFF0u}) { Toggle s; s.down('W', t); ok("sprint: another key is not it", !s.news()); s.down('X', t); s.down('X', t); ok("sprint: its key, once though seen twice", s.news() && !s.news()); s.down('X', t + 90); ok("sprint: and the next press", s.news()); s.key = 5; s.down('X', t + 200); ok("sprint: another key in the game", !s.news()); s.down(5, t + 300); ok("sprint: a button of the mouse", s.news()); s.key = 0; s.down(0, t + 400); ok("sprint: no key at all", !s.news()); }
    fight("zone", 50); ok("how old the word about a fight is", !g_fight && due::since(60, g_fight) > 30000); fight("combat", 50); ok("and when it came", due::since(90, g_fight) == 40);
    ok("follow: nobody says whether you fight any more", follow::known(0, 29000) == 0 && follow::known(1, 100) == 1 && follow::known(0, 30000) == -1 && follow::known(-1, 0) == -1); return bad;
}
