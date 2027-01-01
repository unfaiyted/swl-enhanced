// The check of ourselves (src/selfcheck.h): what it says after how long, and above all when it says nothing.
#include <stdio.h>
#include <vector>
#include "../src/selfcheck.h"
using namespace selfcheck; static int bad, n; static void ck(const char* s, bool ok) { n++; if (!ok) { bad++; printf("FAIL %s\n", s); } }
struct Run { Check c; std::vector<int> codes; unsigned fine = 0, wrong = 0, t = 0, at = 0; int sums = 0;
    void go(const Facts& f, unsigned ms, unsigned step = 1000) { for (unsigned k = 0; k < ms; k += step) { t += step; if (c.look(f, step, [&](int code, int part) { if (codes.empty() || codes.back() != code) { codes.push_back(code); at = t; } wrong |= 1u << part; }, [&](int part) { fine |= 1u << part; })) sums++; } }
    bool says(std::vector<int> v) const { return codes == v; } };
int main() {
    const Facts out = {false, true, false, true, false, true, 0}; auto with = [](Facts f, auto g) { g(f); return f; }; const Facts in = with(out, [](Facts& f) { f.world = true; }), well = with(in, [](Facts& f) { f.pad = f.used = true; f.ui = 1; });
    { Run r; r.go(out, 7200000); ck("two hours at the login: nothing", r.says({}) && !r.sums); r.go(well, 7200000); ck("two hours of play with everything at work: nothing, and the sum once", r.says({}) && r.sums == 1 && !r.wrong && r.fine == (1u << parts::UI | 1u << parts::CONTROLLER | 1u << parts::USED | 1u << parts::FRONT)); }
    { Run r; r.go(out, 5000); r.go(with(in, [](Facts& f) { f.ui = 1; }), 59000); ck("no controller for 59 s: nothing yet", r.says({})); r.go(with(in, [](Facts& f) { f.ui = 1; }), 2000); ck("for a minute: 301", r.says({301}) && r.at == 65000); r.go(well, 10000); ck("and it came after all: both bits", r.wrong >> parts::CONTROLLER & r.fine >> parts::CONTROLLER & 1); }
    { Run r; r.go(well, 5000); r.go(with(well, [](Facts& f) { f.pad = false; }), 600000); ck("one that was there and is gone is not one that was never found", r.says({})); }
    { Run r; r.go(with(in, [](Facts& f) { f.mine = false; f.ui = 1; }), 600000); ck("the game's own controls: no word about controllers", r.says({})); }
    { Run r; const Facts f = with(well, [](Facts& f) { f.used = false; }); r.go(f, 119000); ck("nothing pressed for 119 s", r.says({})); r.go(f, 1000); ck("for two minutes: 303", r.says({303})); }
    { Run r; r.go(with(well, [](Facts& f) { f.used = f.front = false; }), 600000); ck("the game was never in front: 304, and not 303", r.says({304})); }
    { Run r; r.go(well, 1000); r.go(with(well, [](Facts& f) { f.front = false; }), 600000); ck("somebody looks at another window for ten minutes", r.says({})); }
    { Run r; const Facts f = with(well, [](Facts& f) { f.ui = 0; }); r.go(out, 3000); r.go(f, 59000); ck("our interface is silent for 59 s", r.says({})); r.go(f, 1000); ck("for a minute: 401", r.says({401})); }
    { Run r; const Facts f = with(well, [](Facts& f) { f.ui = 0; }); r.go(f, 600000); ck("the core came in the middle of the game: it cannot know", r.says({})); }
    { Run r; r.go(with(out, [](Facts& f) { f.tail = false; }), 3000); r.go(with(well, [](Facts& f) { f.ui = 0; }), 600000); ck("the client's log was not open when the world came: it cannot know", r.says({})); }
    { Run r; r.go(out, 3000); for (int i = 0; i < 40; i++) { r.go(with(well, [](Facts& f) { f.ui = 0; }), 30000); r.go(out, 2000); } ck("short visits do not add up for the interface", r.says({})); }
    { Run r; r.go(out, 3000); r.go(with(in, [](Facts& f) { f.ui = 1; }), 36000000, 3600000); ck("a computer that slept for hours: each look counts 2 s at most", r.says({}) && r.c.none == 20000); }
    printf(bad ? "FAIL %d of %d\n" : "PASS %d checks of our own check\n", bad ? bad : n, n); return bad != 0;
}
