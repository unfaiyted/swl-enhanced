// The click of a button in our own screens, given at the press and not when the UI has answered. Which presses count is known in Menu (settings.h); how it feels is the rumble addon's (host->feel). No Windows calls, tested in test/mapper_test.cpp.
// The UI only corrects, with "felt <n> <what> <press>": refused, done. "Nothing there to move to" is understood, but the UI does not say it yet. A direction it called empty makes no click any more until something else is pressed, another screen comes, or the UI says that it did something after all.
#pragma once
#include "settings.h"
#include "addon.h"
namespace click {
enum { MOVED = 1, REFUSED, END, DONE }; // what the UI says
class Clicks {
    int dead = -1, open = 0; unsigned id = 0;
    static int button(const pad::Menu& m, unsigned press) { unsigned back = m.count - press; return back < 8 ? m.last[7 - back] : -1; }
    void look(const pad::Menu& m) { if (m.open != open || m.id != id) { dead = -1; open = m.open; id = m.id; } }
public:
    int step(pad::Menu& m) { // every round, after the buttons: one of FEEL_..., or 0
        int f = m.felt; m.felt = 0; look(m); if (!f) return 0; if (f == FEEL_BACK || f == FEEL_PRESS) { dead = -1; return f; }
        int b = m.last[7]; if (b == dead) return 0; dead = -1; return f;
    }
    int told(const pad::Menu& m, unsigned press, unsigned what) { // from the UI
        look(m); if (what == REFUSED) return FEEL_REFUSED; if (what == DONE) return FEEL_DONE; int b = button(m, press); if (b < 0 || b != m.last[7]) return 0; // something else was pressed since
        if (what == END && dead != b) { dead = b; return FEEL_END; } if (what == MOVED && dead == b) { dead = -1; return FEEL_MOVE; } return 0;
    }
};
}
