// "Mark this moment" without a recording: the last 20 seconds are always there, and a mark writes them and the next 10 into a small folder that reads like a recording (rec.h, tools/recording). docs/performance.md, "A marked moment".
// It costs the game's threads next to nothing: the drawing thread notes each frame, as with /perf, two calls more are led through us for the scripts and some for the waits for downloads, and our interface takes the time of its step.
// Everything else is looked at four times a second, on Perf's own thread. The memory is there from the start and never grows; only a mark takes some for a moment, to write. Nothing is noted while a zone loads or before the world, and nothing is written then.
// While a recording, a comparison or a try runs all of this rests: a mark is then a line of the recording.
#pragma once
namespace moment {
enum { BEFORE = 20000, AFTER = 10000, LATE = 1500 /* for what our interface still has to say */, WAITS = 120000 /* a zone that loads for longer than this is not waited for */, HITCHES = 128, STOPS = 64, TURNS = 64, STEPS = 96, SECONDS = 16, NAMES = 24, KEPT = 20 };
struct Long { record::Pending p; float gpu; char zone[48]; };
struct Stop { LONGLONG at; char text[420]; }; struct Turn { LONGLONG at; unsigned marks; }; struct Step { double t; int ms, part, own; };
struct State {
    Long longs[HITCHES]; Stop stops[STOPS]; Turn turns[TURNS]; Step steps[STEPS]; rec::Second secs[SECONDS]; char part[NAMES][48]; // all of it: rings, and so many were written so far
    unsigned nLong, nStop, nTurn, nStep, nSec; LONG at, took; rec::Usual usual; rec::Clock clock; int chat[5], chatN, sweeps; double sweepEnd, sweepMs, last, nextChat; // last: the end of the last long frame. sweep: the last clean-up of the Flash windows
    LONGLONG mark, asked; char word[25]; struct { LONGLONG at; char word[25]; } more[8]; int others; bool noted; // mark: of what is being kept, 0: nothing. more: further marks in the same seconds. noted: the frames were, when it last looked
    char ui[24]; DWORD askAt; int asks; bool heard; double worked, most; LONGLONG since; };
static State g_s; static bool g_on, g_scripts, g_stops, g_looked; static LONGLONG g_base; static volatile LONGLONG g_askedAt; static volatile LONG g_ask; static char g_word[25];
static double ms(LONGLONG t) { return (t - g_base) * 1000. / g_freq; }
static bool busy() { return g_s.mark != 0; }

static bool rest() { // everything it stands in is given back. Before a switch of Perf changes too, as `keepui` may stand at the same call (scripts.h)
    if (!g_on) return true; g_on = false; g_notes = false; bool ok = true; if (g_scripts) ok = scripts::unhook(); if (g_stops) ok = awaited::unhook() && ok; g_scripts = g_stops = false; if (!ok) tweak::g_stuck = true; return ok;
}
static void begin() {
    if (g_on) return; State& s = g_s; if (!g_looked) { g_looked = true; g_base = ticks(); if (!grow::g_total) { into("the client's own times, for marked moments"); grow::find(); } }
    static bool said; if (!said) into("the count of the interface's scripts, for marked moments"); g_scripts = num("RecordScripts", 1, 0, 1) && scripts::hook(); if (!said) into("the count of waits for downloads, for marked moments"); g_stops = num("RecordDownloads", 1, 0, 1) && awaited::hook();
    if (!said) g_host->log(g_host, "the last seconds are kept for a mark: %u KB besides the %u for the frames; the client's own times %s, the scripts of the interface %s, waits for downloads %s", (unsigned)(sizeof(State) >> 10), (unsigned)(sizeof g_ring >> 10), grow::g_total ? "read" : "not found", g_scripts ? "counted" : "not counted", g_stops ? "counted" : "not counted"); said = true;
    s.at = g_head; s.took = awaited::g_head; s.usual = rec::Usual(); s.sweeps = record::know("sweeps"); s.nTurn = 0; *s.ui = 0; s.heard = false; s.asks = 0; s.askAt = 0; s.since = ticks(); s.worked = s.most = 0; g_on = true;
}

// ---------- our interface ----------
// It notes its slow steps by itself and says nothing ("[meter] light"). After a mark it is asked for them ("[meter] tell") and says for 12 seconds what each second cost. ui/SwlPadRecord.as
static void listen(double now) {
    State& s = g_s; char b[480]; rec::Said o; for (int i = 0; i < 32 && g_host->data(g_host, "meter", b, sizeof b) >= 0; i++) if (rec::parse(b, &o)) { s.heard = true; if (o.what == 'b') s.clock.begin(); if (o.what == 'n') { if (o.kind == 'p' && o.id < NAMES) strcpy(s.part[o.id], o.name); continue; }
        s.clock.take(o.t, now); if (o.what == 's') s.secs[s.nSec++ % SECONDS] = o.sec; if (o.what == 's' || o.what == 'o') for (int k = 0; k < o.sec.slows; k++) { const rec::Slow& w = o.sec.slow[k]; s.steps[s.nStep++ % STEPS] = {w.t, w.ms, w.part, w.own}; } }
}
static void ask() { // once for each start of our interface, and again if it has not answered
    State& s = g_s; if (!*g_ui || tweak::gathering::g_out) return; if (strcmp(s.ui, g_ui)) { strcpy(s.ui, g_ui); s.heard = false; s.asks = 0; s.askAt = 0; } if (s.heard || (s.askAt && GetTickCount() - s.askAt < (s.asks < 5 ? 10000u : 300000u))) return; s.askAt = due::stamp(GetTickCount()); s.asks++; g_host->print(g_host, "[meter] light");
}

// ---------- four times a second ----------
static void hitch(const Frame& f, LONG n, double t, float usual) {
    State& s = g_s; Long& l = s.longs[s.nLong++ % HITCHES]; l = Long(); l.gpu = f.gpu * GPU_UNIT; snprintf(l.zone, sizeof l.zone, "%s%s%s", g_zone, g_named.name.empty() ? "" : " ", g_named.name.c_str()); l.p.frame = n; l.p.turn = f.turn; rec::Hitch& h = l.p.h; h.t = t; h.ms = f.ms; h.usual = usual; h.since = s.last > 0 ? (float)(t - s.last) : -1; s.last = t;
    h.marks = s.nTurn ? s.turns[(s.nTurn - 1) % TURNS].marks : 0; h.sinceZone = since(g_zoneAt); h.chat = std::max(0, s.chat[s.chatN] - s.chat[(s.chatN + 1) % 5]); if (s.sweepMs > 0 && s.sweepEnd > t - f.ms - 20 && s.sweepEnd < t + 20) h.sweep = s.sweepMs;
}
static void look(bool away) {
    State& s = g_s; const double now = ms(ticks()); unsigned m = (g_fight ? rec::FIGHT : 0) | (away ? rec::AWAY : 0); if (!s.nTurn || s.turns[(s.nTurn - 1) % TURNS].marks != m) s.turns[s.nTurn++ % TURNS] = {ticks(), m};
    if (now >= s.nextChat) { s.nextChat = now + 200; s.chatN = (s.chatN + 1) % 5; s.chat[s.chatN] = std::max(0, record::know("chatlines")); if (int w = record::know("sweeps"); w >= 0 && w != s.sweeps) { s.sweeps = w; s.sweepEnd = now - (int)((GetTickCount() & 0x7FFFFFFF) - (unsigned)record::know("sweepat")); s.sweepMs = record::know("sweepus") / 1000.; } }
    awaited::Wait w; while (awaited::take(&s.took, &w)) { Stop& p = s.stops[s.nStop++ % STOPS]; p.at = w.to; awaited::line(w, 0, p.text, sizeof p.text); }
    LONG h = g_head; if (h - s.at > RING / 2) s.at = h - RING / 2; for (; s.at != h; s.at++) { const Frame f = g_ring[s.at & (RING - 1)]; float usual = s.usual.now; if (s.usual.n >= 16 && rec::isHitch(f.ms, usual)) hitch(f, s.at, ms(f.at), usual); s.usual.add(f.ms); }
    for (unsigned i = s.nLong > 32 ? s.nLong - 32 : 0; i < s.nLong; i++) { Long& l = s.longs[i % HITCHES]; if (!l.p.client && (h - l.p.frame > 4 || now - l.p.h.t > 300)) record::client(l.p, g_base, l.gpu); } // the client keeps its times for 300 frames
}

// ---------- a mark ----------
static std::string g_shown; static bool put(const std::string& path, const std::string& t) { HANDLE h = CreateFileA(path.c_str(), GENERIC_WRITE, FILE_SHARE_READ, 0, CREATE_ALWAYS, 0, 0); if (h == INVALID_HANDLE_VALUE) return false; DWORD w = 0; bool ok = WriteFile(h, t.data(), (DWORD)t.size(), &w, 0) && w == t.size(); CloseHandle(h); return ok; }
static const char* const FILES[] = {"frames.bin", "hitches.csv", "steps.csv", "seconds.csv", "events.csv", "downloads.csv", "about.txt", "report.txt"};
static void tidy(const std::string& marks) { // the oldest go, and of them only what we have written
    std::vector<std::string> v; WIN32_FIND_DATAA f; HANDLE h = FindFirstFileA((marks + "*").c_str(), &f); if (h == INVALID_HANDLE_VALUE) return; do if (f.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY && !(f.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT)) v.push_back(f.cFileName); while (FindNextFileA(h, &f)); FindClose(h); for (auto& n : rec::tooMany(v, KEPT)) { for (auto* x : FILES) DeleteFileA((marks + n + "\\" + x).c_str()); RemoveDirectoryA((marks + n).c_str()); }
}
static void keep() { // writes it all. Some 50 KB
    State& s = g_s; const LONGLONG a = ticks(), mark = s.mark; s.mark = 0; double to = ms(mark) + AFTER, from = ms(mark) - BEFORE; auto pack = std::make_unique<rec::Packer>(); std::string frames(rec::MAGIC, 8), t; char b[700]; LONG h = g_head; int many = 0; double first = -1, next = -1e9; unsigned was = ~0u;
    auto marksAt = [&](LONGLONG at) { unsigned m = 0; for (unsigned i = s.nTurn > TURNS ? s.nTurn - TURNS : 0; i < s.nTurn; i++) { const Turn& u = s.turns[i % TURNS]; if (u.at <= at || i == 0) m = u.marks; } return m; };
    for (LONG i = std::max(0L, h - (RING - 1024)); i < h; i++) { const Frame f = g_ring[i & (RING - 1)]; double e = ms(f.at), b = e - f.ms; if (b < from || e > to) continue; if (first < 0) first = b; unsigned m = marksAt(f.at); if (m != was || fabs(b - next) > 5 || many % 256 == 0) pack->sync((rec::U32)(b - first + .5), (rec::U16)(was = m)); pack->frame(f.ms); next = e; many++; if (pack->n > 30000) frames.append((char*)pack->b, pack->n), pack->n = 0; } frames.append((char*)pack->b, pack->n);
    if (!many) { tell("Perf: there was nothing to keep of %s: only what happens in the world is.", s.word); return; } auto at = [&](double v) { return v - first; }; const double off = s.clock.off; auto there = [&](double v) { return v >= first && v <= to; };
    SYSTEMTIME l; GetLocalTime(&l); snprintf(b, sizeof b, "%04d-%02d-%02d_%02d-%02d-%02d_%s", l.wYear, l.wMonth, l.wDay, l.wHour, l.wMinute, l.wSecond, s.word); std::string name = b, marks = std::string(g_host->dir) + "marks\\", dir = marks + name + "\\"; CreateDirectoryA(marks.c_str(), 0); CreateDirectoryA(dir.c_str(), 0); bool ok = put(dir + "frames.bin", frames); auto partOf = [&](int i) { return i >= 0 && i < NAMES ? s.part[i] : ""; };
    std::vector<rec::Second> sec; for (unsigned i = s.nSec > SECONDS ? s.nSec - SECONDS : 0; i < s.nSec; i++) { rec::Second e = s.secs[i % SECONDS]; e.slows = 0; e.t += off; if (there(e.t - 500)) sec.push_back(e); } std::vector<rec::Slow> slow; for (unsigned i = s.nStep > STEPS ? s.nStep - STEPS : 0; i < s.nStep; i++) { const Step& e = s.steps[i % STEPS]; if (there(e.t + off)) slow.push_back({e.t + off, e.ms, e.part, e.own}); }
    std::string rows = rec::HITCHES; for (unsigned i = s.nLong > HITCHES ? s.nLong - HITCHES : 0; i < s.nLong; i++) { Long& g = s.longs[i % HITCHES]; rec::Hitch c = g.p.h; if (!there(c.t)) continue; for (auto& e : slow) { rec::Second one; one.slows = 1; one.slow[0] = e; rec::beside(&c, one); } for (auto& e : sec) rec::join(&c, e); c.t = at(c.t); rows += rec::line(c, partOf(c.part), g.zone); } ok = put(dir + "hitches.csv", rows) && ok;
    t = "t_ms,step_ms,part,part_ms\r\n"; for (auto& e : slow) snprintf(b, sizeof b, "%.0f,%d,%s,%d\r\n", at(e.t), e.ms, partOf(e.part), e.own), t += b; put(dir + "steps.csv", t);
    t = "t_ms,ui_seconds,steps,ms,calls,worst_ms,worst_part,chat_drawn,window,opened,clips\r\n"; for (auto& e : sec) snprintf(b, sizeof b, "%.0f,1,%d,%d,%d,%d,%s,%d,%d,%d,%d\r\n", at(e.t), e.steps, e.ms, e.calls, e.worst, partOf(e.part), e.drawn, e.window, e.opened, e.clips), t += b; put(dir + "seconds.csv", t);
    snprintf(b, sizeof b, "t_ms,what,value\r\n0,a moment,\r\n0,zone,%s%s%s\r\n%.0f,mark,%s\r\n", g_zone, g_named.name.empty() ? "" : " ", g_named.name.c_str(), at(ms(mark)), s.word); t = b; for (int i = 0; i < s.others; i++) snprintf(b, sizeof b, "%.0f,mark,%s\r\n", at(ms(s.more[i].at)), s.more[i].word), t += b; if (!g_stops) t += "0,downloads are not counted,\r\n"; put(dir + "events.csv", t);
    t = awaited::TOP; for (unsigned i = s.nStop > STOPS ? s.nStop - STOPS : 0; i < s.nStop; i++) { const Stop& p = s.stops[i % STOPS]; if (!there(ms(p.at))) continue; snprintf(b, sizeof b, "%.0f%s", at(ms(p.at)), strchr(p.text, ',')); t += b; } put(dir + "downloads.csv", t);
    const double ago = (ms(mark) - first) / 1000, later = (next - ms(mark)) / 1000, ran = std::max(1., (a - s.since) / (double)g_freq); snprintf(b, sizeof b, "Kept %04d-%02d-%02d %02d:%02d:%02d, %.0f s before the mark and %.0f after it. Perf: %.300s.\r\nKeeping the last seconds took %.2f ms of each second on Perf's own thread, at most %.1f ms at a time.\r\n%s", l.wYear, l.wMonth, l.wDay, l.wHour, l.wMinute, l.wSecond, ago, std::max(0., later), names(tweak::now(), ", ").c_str(), s.worked / ran, s.most, sec.empty() && slow.empty() ? "Our interface has told of no slow step.\r\n" : "Of our interface: the steps from 6 ms on, also those before the mark, and what each second after it cost. Its smaller parts are only measured in a recording.\r\n"); std::string head = b; put(dir + "about.txt", head);
    auto r = std::make_unique<rec::Report>(); if (!ok || !rec::read(dir, r.get())) { tell("Perf: %s could not be kept, its folder cannot be written.", s.word); return; } put(dir + "report.txt", rec::text(*r, head)); tidy(marks);
    const rec::Each* top = 0; for (auto& e : r->each) if (!top || e.ms > top->ms) top = &e; const char* d = strstr(g_host->dir, "swlpad\\"); char what[200] = "no long frame"; if (top) snprintf(what, sizeof what, "%d long frame%s, the longest %.0f ms (%s)", (int)r->each.size(), r->each.size() == 1 ? "" : "s", top->ms, rec::SAID[top->why]); tell("Perf: kept %s: %.0f s before it and %.0f after, %s. %smarks\\%s\\report.txt", s.word, ago, std::max(0., later), what, d ? d : g_host->dir, name.c_str()); g_host->log(g_host, "a marked moment was written in %.0f ms", (ticks() - a) * 1000. / g_freq);
}
static void marked() { // somebody has marked. From Perf's thread
    State& s = g_s; if (!InterlockedExchange(&g_ask, 0)) return; char w[25]; lstrcpynA(w, g_word, sizeof w); LONGLONG at = InterlockedCompareExchange64(&g_askedAt, 0, 0); if (record::g_on) { record::mark(at, w); tell("Perf: marked as %s in the recording.", w); return; } if (!g_on) { tell("Perf: nothing is kept of %s while something is compared.", w); return; }
    if (s.mark && ms(at) < ms(s.mark) + AFTER) { if (s.others < 8) { s.more[s.others].at = at; lstrcpynA(s.more[s.others++].word, w, 25); } tell("Perf: %s is noted beside %s.", w, s.word); return; } if (s.mark) keep(); s.mark = at; s.others = 0; lstrcpynA(s.word, w, sizeof s.word); s.nSec = 0; tell("Perf: marked as %s. The seconds before it are kept, and the next ten.", w); if (s.heard) g_host->print(g_host, "[meter] tell");
}
static void turn(bool may, bool away) { // in each round of Perf's thread
    marked(); if (!may) { if (g_s.mark) keep(); rest(); return; } begin(); g_notes = !tweak::gathering::g_out; State& s = g_s; const bool looks = g_notes || s.noted; if (g_notes && !s.noted) s.usual = rec::Usual(); s.noted = g_notes; LONGLONG a = ticks(); listen(ms(a)); ask(); if (looks) look(away); double took = (ticks() - a) * 1000. / g_freq; s.worked += took; s.most = std::max(s.most, took);
    if (s.mark) { double gone = ms(ticks()) - ms(s.mark); if (gone >= AFTER + LATE && (g_notes || gone > WAITS)) keep(); }
}
static void stop() { if (!g_on) return; if (g_s.mark) keep(); if (g_s.heard) g_host->print(g_host, "[meter] off"); rest(); }
}
