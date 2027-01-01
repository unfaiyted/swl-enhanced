// Are our parts at work? Looked at once a second by the controller's thread of the core (never one of the client's), from numbers that are there anyway: no file, no question to a device, nothing that grows. What is found goes as a code into the box, once (session::give).
// No Windows calls in here, so test/selfcheck_test.cpp can play hours of it.
#pragma once
#include "parts.h"
namespace selfcheck {
struct Facts { bool world /* in the world */, mine /* the controller plays */, pad /* one is there */, front /* the game's window is */, used /* anything of the controller, ever */, tail /* we hear the client's log */; unsigned ui; /* lines of our interface so far, without those of the login */; bool deck = false /* a Steam Deck, which has no keyboard: keys there come from a layout of Steam */, keys = false /* a key or a button of the mouse is down that is not from us */; };
struct Check {
    enum { NONE = 60000, IDLE = 120000, BEHIND = 120000, SILENT = 60000, TYPED = 20000, SUM = 130000, STEP = 2000 }; // ms in the world. STEP: no look counts for more, so a computer that slept, or a thread that stood, does not add up
    unsigned none = 0, idle = 0, behind = 0, silent = 0, sum = 0, typed = 0; bool quiet = false /* the controller has said nothing for two minutes: a word in the log, no fault, as somebody may play with mouse and keyboard */, everPad = false, everFront = false, heard = false; // heard: the client's log was open to us before the world came
    template <class Code, class Fine> bool look(const Facts& f, unsigned ms, Code code, Fine fine) { // code(number, part), fine(part). True: it is time to say what was found, once
        if (ms > STEP) ms = STEP; if (f.pad) { everPad = true; fine(parts::CONTROLLER); if (f.front) { everFront = true; fine(parts::FRONT); } if (f.used) fine(parts::USED); } if (f.ui) fine(parts::UI);
        if (!f.world) { silent = 0; heard = f.tail; return false; } if (!f.tail) heard = false;
        if (!f.front) silent = 0; /* the client's log is only read in front: behind, nothing was heard because nobody listened */ else if (heard && !f.ui && (silent += ms) >= SILENT) code(401, parts::UI);
        if (f.mine && !f.pad && !everPad && (none += ms) >= NONE) code(301, parts::CONTROLLER);
        if (f.mine && f.pad && f.front && !f.used) { idle += ms; if (f.keys) typed += ms; quiet = idle >= IDLE; if (quiet && f.deck && typed >= TYPED) code(303, parts::USED); } // only with proof: keys arrive where only the controller can have made them
        if (f.mine && f.pad && !f.front && !everFront && (behind += ms) >= BEHIND) code(304, parts::FRONT);
        const bool before = sum < SUM; if (before) sum += ms; return before && sum >= SUM; }
};
}
