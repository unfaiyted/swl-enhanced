// src/due.h at every awkward value of the clock: 0, the turn of the sign after 24.9 days, the new beginning after 49.7 days. Together with what uses it: the controller in the launcher (launch.h), the repeat of a held direction (settings.h) and the feel of little life (feel.h)
#include <initializer_list>
#include <stdio.h>
#include "../src/due.h"
#include "../src/launch.h"
#include "../addons/rumble/feel.h"
static int bad; static void ok(const char* what, bool yes, uint32_t at) { if (!yes) { bad++; printf("FAIL %s, clock %08x\n", what, at); } }
int main() {
    const uint32_t from[] = {0, 1, 1000, 0x7FFFFF00, 0x7FFFFFFF, 0x80000000, 0x80000001, 0x9A7EC800, 0xF33383BA, 0xFFFFFF00, 0xFFFFFFFF};
    for (uint32_t t : from) {
        ok("a gate never used is open", due::at(t, 0), t); ok("a stamp is never 0", due::stamp(t) && due::in(t, 0) && due::in(0u - t, t), t);
        for (uint32_t ms : {1u, 250u, 60000u, 86400000u}) { const uint32_t n = due::in(t, ms); ok("not before its time", !due::at(t, n) && !due::reached(t, n), t); ok("not one ms before", ms < 3 || !due::at(t + ms - 1, n), t); ok("at its time, one later at most", due::at(t + ms + 1, n) && due::reached(t + ms + 1, n), t); ok("long after it", due::at(t + ms + 3000000000u, n), t); }
        uint32_t next = 0; int n = 0; for (uint32_t i = 0; i < 60000; i += 16) if (due::at(t + i, next)) { n++; next = due::in(t + i, 250); } ok("four times a second", n > 220 && n <= 241, t);
        ok("age", due::age(t + 400, t) == 400 && due::age(t, t) == 0 && due::age(t, t + 5) == 0 && due::age(t + 3000000000u, t) == 0x7FFFFFFF, t); ok("never is long ago", due::since(t, 0) == 0x7FFFFFFF && due::since(due::stamp(t) + 400, due::stamp(t)) == 400, t);
        // the controller in the launcher: the pointer is sent to learn its places
        { using namespace launch; Brain b; int moves = 0; for (int i = 0; i < 600; i++) { View v; v.screen = MAIN; v.pointer = true; v.mx = v.my = 5; In in; in.now = t + i * 16; in.front = in.pad = true; in.pressed = i == 1 ? A : 0; Out o; b.step(v, in, o); moves += o.n; } ok("the launcher's places are learned", moves > 10, t); }
    }
    puts(bad ? "FAIL the clock" : "ok   the clock: every gate opens, at any time since Windows began"); return bad != 0;
}
