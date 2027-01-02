// Clothes, weapons and figures while the launcher is open: fetch.h decides, launcherorder.h has the launcher do it, and here they are put together. The launcher's thread calls picture() after each of its pictures; a thread of ours reads the lists, looks at the disk and saves.
// Start is held back only while holds() says so, and that needs all of this alive: the launcher's thread, our thread (its sign of life is three seconds old at most) and something that still moves. docs/client/launcher.md, "Clothes, weapons and figures"
#pragma once
#include <windows.h>
#include "fetch.h"
#include "launcherorder.h"
#include "updater.h"
namespace extras {
class Work {
    enum Phase { FREE, LOOK /* ours now: snap */, FOUND /* the launcher's thread: want */, NOTE /* ours: failed */ }; enum Found { HAS, NOTFULL, NOTLISTS, CLOSED, PLAYS };
    order::Launcher hands; order::Saver saver; fetch::Job job; std::string dir; void (*log)(const char*, ...) = 0; HANDLE wake = 0, thread = 0;
    std::atomic<uint32_t> beat{0}; std::atomic<int> phase{FREE}, percent{0}, done{0}; std::atomic<long> room{-1} /* MB free */; std::atomic<bool> stop{false} /* the look is no longer wanted */, over{false}, plays{false}, getting{false}, unsaved{false} /* files have come since the index was last written */; bool check = false, full = false, on = true, wants = false, fresh = true, other = false, quiet = true; Found found = HAS; // check: only whether this is a full client, as it is switched off
    Index snap; std::vector<Want> want, failed; uint32_t pressedAt = 0, wantedAt = 0, savedAt = 0, inked = 0; int seen = 0; U saved = 0; fetch::State was = fetch::OFF; std::string text, row;
    void look() { // our thread. Nothing here can hurt the launcher: it reads files, and what it finds is only a list
        found = HAS; want.clear(); if (!fetch::complete(snap)) { found = NOTFULL; return; } if (check) return; if (updater::gameRuns()) { found = PLAYS; return; }
        const std::string rdb = dir + "RDB\\", kept = dir + "swlpad\\extras.bin"; Book old, now; load(kept, old); auto data = std::make_shared<Data>(rdb); const DWORD t = GetTickCount();
        const Result r = make(old, snap.lists, [data](const Entry& e, U8* to) { return (*data)(e, to); }, [&](U i, U all) { beat = GetTickCount(); done = (int)i; percent = all ? (int)(i * 100ull / all) : 0; return !stop && !over; }, now); if (r == STOPPED) { found = CLOSED; return; }
        if (r == ODD) { found = NOTLISTS; return; } if (r == MADE) { CreateDirectoryA((dir + "swlpad").c_str(), 0); const bool ok = save(kept, now); log("clothes and figures: %u lists looked at in %lu ms, %u not readable%s", (unsigned)now.lists.size(), GetTickCount() - t, now.unread, ok ? "" : ", and nothing could be kept"); }
        readZones(snap, [&](const Entry& e, U8* to) { beat = GetTickCount(); return (*data)(e, to); }); beat = GetTickCount(); Sum s; want = missing(now, snap, &s); fetch::Fails f = fails(); const size_t n = want.size(); f.sift(want, snap); log("clothes and figures: %u files are missing, %u MB to load: for loading screens %u, clothes %u, weapons %u, figures %u; %u more are left out as they failed before", s.all(), fetch::Job::mb(s.allNet()), s.files[LOADING], s.files[CLOTHES], s.files[WEAPONS], s.files[FIGURES], (unsigned)(n - want.size())); space(); }
    std::string failFile() const { return dir + "swlpad\\extras.txt"; }
    fetch::Fails fails() { fetch::Fails f; File r(failFile()); const U64 n = r.good() ? r.size() : 0; if (n && n < 2u << 20) { std::string t((size_t)n, 0); if (r.read(0, &t[0], (U)n)) f.read(t.c_str()); } return f; }
    void note() { fetch::Fails f = fails(); f.add(failed, snap); const std::string t = f.text(); if (FILE* o = fopen(failFile().c_str(), "wb")) { fwrite(t.data(), 1, t.size(), o); fclose(o); } log("clothes and figures: %u files did not come", (unsigned)failed.size()); failed.clear(); }
    long roomHere = -1; // a test's
    void space() { if (roomHere >= 0) { room = roomHere; return; } ULARGE_INTEGER f; room = GetDiskFreeSpaceExA((dir + "RDB").c_str(), &f, 0, 0) ? (long)(f.QuadPart / 1000000 > 0x7FFFFFFF ? 0x7FFFFFFF : f.QuadPart / 1000000) : -1; }
    static DWORD WINAPI run(void* p) { ((Work*)p)->works(); return 0; }
    void works() { DWORD looked = 0; while (!over) {
#ifdef STANDIN
            { static const DWORD since = GetTickCount(); static char f[24]; static const DWORD silent = GetEnvironmentVariableA("FAKE_FAULT", f, sizeof f) && !strncmp(f, "silent:", 7) ? atoi(f + 7) : 0; if (silent && GetTickCount() - since > silent) { log("a fault of the test: this thread says nothing more"); Sleep(INFINITE); } }
            { static char r[16]; static const bool full_ = GetEnvironmentVariableA("FAKE_ROOM", r, sizeof r); if (full_) { roomHere = atol(r); } }
#endif
            beat = GetTickCount(); saver.work(hands); if (phase == LOOK) { look(); phase = FOUND; } else if (phase == NOTE) { note(); phase = FREE; }
            if ((getting || unsaved) && due::since(GetTickCount(), looked) > 2000) { space(); plays = updater::gameRuns(); looked = due::stamp(GetTickCount()); } WaitForSingleObject(wake, getting || phase != FREE ? 200 : 1000); } }
    void say(const char* what) { log("clothes and figures: %s, %u of %u files, %u of %u MB", what, job.have, job.files, fetch::Job::mb(job.got), fetch::Job::mb(job.all)); }
public:
    bool begin(void* program, const LauncherOrders* known, order::ReadableFn can, const char* folder, bool wanted, void (*line)(const char*, ...)) { dir = folder; log = line; on = wanted; if (!(wake = CreateEventA(0, FALSE, FALSE, 0)) || !(thread = CreateThread(0, 0, run, this, 0, 0))) return false; beat = GetTickCount(); hands.begin(program, known, can); return true; }
    void end() { over = true; if (wake) SetEvent(wake); } HANDLE worker() const { return thread; }
    void pressed(uint32_t now) { pressedAt = due::stamp(now); } // something the player pressed went on to the launcher, with its options or a question open. Repair and "Apply" begin so
    // ---------- what the player chooses, in the launcher's thread ----------
    void pause() { job.pause(); } void play() { job.play(); } void off() { on = false; job.off(); } void fetch() { on = true; job.again(); wants = true; wantedAt = GetTickCount(); }
    bool nothing() const { return row.empty(); }
    bool canFetch() const { return hands.set() && !wants && (job.is == fetch::OFF ? full && !on : job.can() && job.left()); } bool canStop() const { return on && (job.is == fetch::GETS || (job.can() && job.left())); } bool soon() const { return hands.set() && on && (wants || (fresh && !other && hands.idle())); } // the look is about to begin: "Start by itself" waits for that, too. Ten seconds at most, and a memory that is not as expected ends it at once
    bool holds(uint32_t now) const { return job.holds(now, beat); } bool covers(uint32_t now) const { return job.covers(now, beat); } int share() const { return job.is == fetch::LOOKS ? (int)percent : job.percent(); }
    const char* line(uint32_t now) { if (!inked || due::age(now, inked) >= 500) { char t[160]; job.line(t, sizeof t, now, percent); text = t; inked = due::stamp(now); } return text.c_str(); } // twice a second is often enough to paint words
    const char* words() { char t[160] = ""; if (job.is == fetch::OFF) { if (full && !on) snprintf(t, sizeof t, "Clothes, weapons and figures are not fetched"); } else job.rest(t, sizeof t); row = t; return row.c_str(); }
    void picture(uint32_t now, bool enabled) { // enabled: no message box of the launcher is open
        if (!hands.set()) return; const bool idle = hands.idle(); quiet = enabled && due::since(now, pressedAt) > 3000; if (quiet) pressedAt = 0;
        if (!idle) { hands.drop(); if (hands.done()) other = true; /* a mark is set, or it ends: it says "done" until it has begun, and so another state has to come first */ else other = false, fresh = true; }
        const bool may = idle && !other; if (may && fresh && quiet && !hands.take()) { fresh = false; log("clothes and figures: the launcher's memory is not as expected, nothing is fetched"); } else if (may && fresh && quiet) { fresh = false; full = false; if (job.is == fetch::OFF || job.is == fetch::ALL || job.why == fetch::BUSY) wants = true, wantedAt = now; }
        if (wants && due::age(now, wantedAt) > 10000) { wants = false; log("clothes and figures: the launcher is busy with its index, nothing is fetched"); }
        if (wants && may && quiet && !fresh && phase == FREE && hands.same() && hands.snapshot(snap)) { wants = false; if (snap.lists.empty()) log("clothes and figures: the launcher's index is not as expected, nothing is fetched"); else { check = !on; stop = plays = false; percent = done = seen = 0; if (on) job.look(now); phase = LOOK; SetEvent(wake); } }
        if (job.is == fetch::LOOKS) { if (const int d = done; d != seen) seen = d, job.sign(now); }
        if (phase == FOUND) { const Found f = found; if (f == HAS && !check && job.is == fetch::LOOKS) { const U64 need = [&] { U64 d = 0; for (auto& w : want) d += w.disk(); return d; }(); job.found(std::move(want), now); if (job.is == fetch::GETS && (room < 0 || (U64)room < need / 1000000 + fetch::MARGIN)) job.give(fetch::ROOM); }
            else if (f == NOTFULL || (check && f == HAS)) { full = f == HAS; if (!check) { job = fetch::Job(job.chose()); log("clothes and figures: this is not the full client, so nothing is fetched"); } } else if (f == NOTLISTS) job.give(fetch::UNSURE); else if (f == PLAYS) job.give(fetch::BUSY); want.clear(); phase = FREE; }
        if (job.is == fetch::GETS && plays) job.give(fetch::BUSY); if (job.is == fetch::GETS && room >= 0 && room < fetch::MARGIN / 4) job.give(fetch::ROOM);
        hands.shut = !quiet; job.step({now, may, !quiet || !may || hands.same()}, hands); if (job.is != fetch::LOOKS) stop = true; getting = job.is == fetch::GETS; unsaved = job.have > saved;
        if (job.is != was) { const fetch::State s = job.is; if (s == fetch::GETS) { saved = 0; savedAt = due::stamp(now); say("they are fetched"); } else if (s == fetch::ALL) { if (job.files) say("done"); } else if (s == fetch::STOPPED) say(fetch::said(job.why)); was = s; if ((s == fetch::ALL || s == fetch::STOPPED) && !job.failed.empty() && phase == FREE) { failed.swap(job.failed); phase = NOTE; SetEvent(wake); } }
        // not beside a game: that writes its own files into the same index, and ours would be older. The launcher writes it at its end, as ever
        if (job.have > saved && !plays && quiet && may && due::since(now, savedAt) > 61000 && hands.same()) { savedAt = due::stamp(now); if (saver.ask(hands, [&] { SetEvent(wake); })) saved = job.have; }
    }
};
}
