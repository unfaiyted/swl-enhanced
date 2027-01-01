// The check of ourselves (src/selfcheck.h): what it says after how long, and above all when it says nothing.
#include <stdio.h>
#include <vector>
#include "../src/selfcheck.h"
#include "../src/still.h"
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
    { Run r; const Facts f = with(well, [](Facts& f) { f.used = false; }); r.go(f, 119000); ck("nothing pressed for 119 s: not a word", r.says({}) && !r.c.quiet); r.go(f, 1000); ck("for two minutes: a word, and no code", r.says({}) && r.c.quiet); r.go(f, 3600000); ck("nor after an hour", r.says({})); }
    { Run r; const Facts f = with(well, [](Facts& f) { f.used = false; f.keys = true; }); r.go(f, 3600000); ck("somebody plays with mouse and keyboard, and a controller lies beside it: no code", r.says({}) && r.c.quiet); }
    { Run r; const Facts f = with(well, [](Facts& f) { f.used = false; f.deck = true; }), k = with(f, [](Facts& f) { f.keys = true; }); r.go(k, 19000); r.go(f, 600000); ck("on a Steam Deck, a few keys: no code", r.says({}) && r.c.quiet); r.go(k, 1000); ck("keys again and again where no keyboard is: 303", r.says({303})); }
    { Run r; const Facts k = with(well, [](Facts& f) { f.used = false; f.deck = f.keys = true; }); r.go(k, 119000); ck("there too only after two minutes", r.says({})); r.go(k, 1000); ck("then 303", r.says({303})); }
    { Run r; r.go(with(well, [](Facts& f) { f.used = f.front = false; }), 600000); ck("the game was never in front: 304, and not 303", r.says({304})); }
    { Run r; r.go(well, 1000); r.go(with(well, [](Facts& f) { f.front = false; }), 600000); ck("somebody looks at another window for ten minutes", r.says({})); }
    { Run r; const Facts f = with(well, [](Facts& f) { f.ui = 0; }); r.go(out, 3000); r.go(f, 59000); ck("our interface is silent for 59 s", r.says({})); r.go(f, 1000); ck("for a minute: 401", r.says({401})); }
    { Run r; const Facts f = with(well, [](Facts& f) { f.ui = 0; }); r.go(f, 600000); ck("the core came in the middle of the game: it cannot know", r.says({})); }
    { Run r; r.go(with(out, [](Facts& f) { f.tail = false; }), 3000); r.go(with(well, [](Facts& f) { f.ui = 0; }), 600000); ck("the client's log was not open when the world came: it cannot know", r.says({})); }
    { Run r; r.go(out, 3000); for (int i = 0; i < 40; i++) { r.go(with(well, [](Facts& f) { f.ui = 0; }), 30000); r.go(out, 2000); } ck("short visits do not add up for the interface", r.says({})); }
    { Run r; r.go(out, 3000); r.go(with(in, [](Facts& f) { f.ui = 1; }), 36000000, 3600000); ck("a computer that slept for hours: each look counts 2 s at most", r.says({}) && r.c.none == 20000); }
    { Run r; const Facts away = with(well, [](Facts& f) { f.ui = 0; f.front = f.mine = false; }); r.go(out, 3000); r.go(away, 600000); ck("somebody looks at another window while it loads: nobody listened to our interface, so nothing", r.says({})); r.go(with(away, [](Facts& f) { f.front = true; }), 59000); ck("back in front it begins anew", r.says({})); r.go(with(away, [](Facts& f) { f.front = true; }), 1000); ck("and after a minute there: 401", r.says({401})); }
    ck("what was fine again is settled", parts::settled(401, 1u << parts::UI) && parts::settled(301, 1u << parts::CONTROLLER) && !parts::settled(401, 1u << parts::USED) && !parts::settled(502, ~0u) && !parts::settled(203, ~0u));
    { using still::Look; Look l; unsigned now = 300000, last = 299995; auto run = [&](unsigned ms, bool lives) { Look::Is is = Look::NO; for (unsigned k = 0; k < ms; k += 500) { now += 500; if (lives) last = now - 5; is = l.step(now, last); } return is; };
      ck("it draws", run(10000, true) == Look::NO); ck("it stands for 2.5 s: not worth a word", run(2500, false) == Look::NO); run(500, true); ck("it stands", run(9000, false) == Look::STANDS && l.ms >= 8500 && l.ms <= 9500); ck("and goes on", run(500, true) == Look::OVER && l.ms >= 9000 && l.ms <= 10000); l.from = 0;
      run(5000, true); now += 28800000; ck("the computer slept for 8 hours, and our thread is the first one awake: not counted", l.step(now, last) == Look::SLEPT && run(1000, true) == Look::NO); run(9000, false); now += 28800000; ck("it slept while the game stood: begins anew", l.step(now, last) == Look::SLEPT && !l.from); }
    printf(bad ? "FAIL %d of %d\n" : "PASS %d checks of our own check\n", bad ? bad : n, n); return bad != 0;
}
