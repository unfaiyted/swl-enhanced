// "/perf record": the part of the recording that needs Windows. The arithmetic, the files' form and the report: rec.h. docs/performance.md, "A whole run".
// The drawing thread notes the time of each frame, as it always does while Perf counts. All the rest happens here, on a thread of its own that looks every 10 ms and writes once a second into files that stay open. So a crash loses the last second or two.
// Included in the middle of addon.cpp, as it needs what stands there: the ring of frames, tell(), the host.
#pragma once
#include "rec.h"
#include "scripts.h"
#include "awaited.h"
namespace record {
enum { FRAMES, SCRIPTS, HITCHES, SECONDS, STEPS, PARTS, MEMORY, EVENTS, DOWNLOADS, FILES_, WAITING = 96, A_MINUTE = 240, JOINED = 3500 }; // WAITING: long frames whose line is not written yet. A_MINUTE: so many lines at most. JOINED: ms after which all that belongs to one is known
static const char* const NAME[] = {"frames.bin", "scripts.bin", "hitches.csv", "seconds.csv", "steps.csv", "parts.csv", "memory.csv", "events.csv", "downloads.csv"};
static const char* const TOP[] = {rec::MAGIC, "SWLREC2\n", rec::HITCHES,
    "t_ms,frames,longest_ms,fight,loading,away,main_ms,render_ms,load_ms,gpu_ms,flash_ms,jobs_ms,draws,figures,meshes,shaders,tex_mb,ui_seconds,steps,ms,calls,worst_ms,worst_part,measuring_ms,signals,chat_drawn,players,enemies,window,opened,clips,chat_lines,recorder_ms,recorder_most_ms,script_ms,script_steps,script_turns,script_two,script_three,others_cores,wineserver_cores,cores,log_lines,log_ms,log_most_ms,log_main_ms,log_write_ms,log_kb,log_flush_ms,log_flush_most_ms,zone\r\n",
    "t_ms,step_ms,part,part_ms\r\n", "t_ms,kind,name,calls,ms,most_ms\r\n", "t_ms,mapped_mb,open_mb,gap_mb,resident_mb,card_mb,threads,handles,measured_ms\r\n", "t_ms,what,value\r\n", awaited::TOP};
struct File {
    HANDLE h = INVALID_HANDLE_VALUE; rec::Held held; int write(const char* p, int k) { DWORD w = 0; if (h == INVALID_HANDLE_VALUE) return k; return WriteFile(h, p, k, &w, 0) ? (int)w : 0; }
    void open(const std::string& path, const char* top) { h = CreateFileA(path.c_str(), FILE_APPEND_DATA, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_ALWAYS, 0, 0); if (h != INVALID_HANDLE_VALUE && !GetFileSize(h, 0)) put(top, (int)strlen(top)); }
    void flush() { held.flush([&](const char* p, int k) { return write(p, k); }); }
    void put(const void* p, int k) { held.put(p, k, [&](const char* q, int m) { return write(q, m); }); }
    void add(const char* f, ...) { char l[700]; va_list a; va_start(a, f); int k = vsnprintf(l, sizeof l, f, a); va_end(a); if (k > 0) put(l, std::min(k, (int)sizeof l - 1)); }
    void close() { flush(); if (h != INVALID_HANDLE_VALUE) CloseHandle(h); h = INVALID_HANDLE_VALUE; }
};
static volatile LONG g_over; static HANDLE g_quit, g_thread; static std::string g_dir, g_name; static LONGLONG g_from; static int g_most = 7200; // g_on, in addon.cpp: it runs. over: 1 the player ended it, 2 the time is up, 3 logged out. quit: the addon is let go, or a new recording wants the place
static HANDLE g_ways = INVALID_HANDLE_VALUE; static LONGLONG g_waysSize; enum { WAYS_MOST = 40 << 20 }; // written by the thread of watch.h, as frames.csv is
static SRWLOCK g_memLock = SRWLOCK_INIT; static char g_mem[200]; static std::string g_loads, g_marked; // marked: lines "time,word" of what the player marked.   loads: the lines about loading screens, until the next second
static double t_ms(LONGLONG at) { return (at - g_from) * 1000. / g_freq; }
static int know(const char* key) { char b[24]; return g_host->data(g_host, key, b, sizeof b) > 0 ? atoi(b) : -1; }

struct Pending { rec::Hitch h; LONG frame; int turn; bool client; };
struct State {
    File file[FILES_]; rec::Packer pack; rec::Usual usual; Pending wait[WAITING]; int waits; LONG at; double last; // last: the end of the last long frame
    unsigned marks; bool sync, front; double nextSync; std::string zone, zoneText; perf::Named named; double zoneAt; int loading, fight; std::string ui;
    int chatAt[11], chatN; int chat, had, sweeps, opened; double next100, next250, next1000, next50, loginAt; int minute, lines, left;
    rec::Clock clock; char part[2][200][48]; double each; rec::Second sum; int secs; double measuring; rec::Second lastSec; double heard, askNext, renew; int askWait; bool names, full; // what our interface says
    LONG stops; bool asked; LONG turns; double script; int scriptN[4], scriptSteps; grow::Before load; double nextLoad; int cores; char loads[48]; // scripts of this second: ms, turns of the main thread with so many steps; the other programs
    int frames; float longest; int client; float worked, most; double ran; // this second
};
static State* g_s;
static void event(const char* what, const char* value = "") { g_s->file[EVENTS].add("%.0f,%s,%s\r\n", t_ms(ticks()), what, value); }
static const char* partOf(int k, int id) { return id >= 0 && id < 200 && *g_s->part[k][id] ? g_s->part[k][id] : ""; }

// ---------- a long frame ----------
static void client(Pending& p, LONGLONG begun, float gpu = -1) { // the client's own times of it. begun: when its clock began. gpu: the wait for the graphics card, if nobody fills grow's table (moment.h)
    const bool own = gpu >= 0;
    using grow::g_total; using grow::value; using grow::g_gpu; using grow::g_uiMs; enum { SIZE = grow::SIZE }; p.client = true; rec::Hitch& h = p.h; if (scripts::g_play.at) { LONGLONG e = begun + (LONGLONG)(h.t * g_freq / 1000); scripts::Sum u = scripts::in(e - (LONGLONG)((h.ms + 5) * g_freq / 1000), e, g_freq); h.script = std::min(u.ms, (double)h.ms); h.scriptSteps = u.steps; } if (!g_total || p.turn < 0 || p.turn >= SIZE) return; auto at = [](int i) { return (i % SIZE + SIZE) % SIZE; }; int best = -1; float off = 1e9f; for (int k = -1; k < 4; k++) { int i = at(p.turn - k); float d = fabsf(grow::frame(i).total - h.ms); if (d < off) off = d, best = i; }
    if (best < 0 || off > .4f * h.ms) return; auto whole = [&](int i) { i = at(i); stutter::Frame f = grow::frame(i); f.gpu = own ? 0 : g_gpu[i]; if (!own) f.load += g_uiMs[i]; return f; }; int i = best; h.f = stutter::around(whole(i - 1), whole(i), whole(i + 1), h.usual); if (own) h.f.gpu = std::min(gpu, h.f.total); h.counted = true;
    auto most = [&](int c) { return (int)std::max(value(c, i), value(c, at(i + 1))); }; h.meshes = (int)(value(6, i) + value(6, at(i + 1))); h.texKb = most(8) - (int)value(8, at(i - 1)); h.figures = most(4); h.came = h.figures - (int)value(4, at(i - 1)); if (!own) h.uiFilesMs = g_uiMs[at(i - 1)] + g_uiMs[i] + g_uiMs[at(i + 1)];
    float gone = 0; int k = 1; for (; k < 250 && gone < 1000; k++) gone += grow::frame(at(i - k)).total; h.came1 = h.figures - (int)value(4, at(i - k));
}
static void scripted() { // each turn of the scripts since the last look: when it was over, how long, how many steps. Eight bytes
    State& s = *g_s; LONG h = scripts::g_head; if (h - s.turns > scripts::MANY / 2) s.turns = h - scripts::MANY / 2; for (; s.turns != h; s.turns++) { const scripts::Turn t = scripts::g_ring[s.turns & (scripts::MANY - 1)]; double at = t_ms(t.end); if (at < 0) continue; struct { rec::U32 at; rec::U16 ms; rec::U16 steps; } r = {(rec::U32)at, (rec::U16)std::min(65535u, t.us / 20), (rec::U16)t.steps}; s.file[SCRIPTS].put(&r, 8); s.script += t.us / 1000.; s.scriptSteps += t.steps; s.scriptN[std::min(3, t.steps)]++; }
}
static void stood() { // the main thread stood for a download
    State& s = *g_s; awaited::Wait w; char b[600]; while (awaited::take(&s.stops, &w)) if (double t = t_ms(w.to); t >= 0) s.file[DOWNLOADS].put(b, awaited::line(w, t, b, sizeof b));
}
static void write(Pending& p) { State& s = *g_s; std::string l = rec::line(p.h, partOf(0, p.h.part), s.zoneText.c_str()); s.file[HITCHES].put(l.data(), (int)l.size()); }
static void hitch(LONG n, const Frame& f, double t, float usual) {
    State& s = *g_s; int m = (int)(t / 60000); if (m != s.minute) { if (s.left) { char b[16]; snprintf(b, sizeof b, "%d", s.left); event("long frames without a line", b); } s.minute = m; s.lines = s.left = 0; } if (s.waits == WAITING || s.lines >= A_MINUTE) { s.left++; return; } s.lines++;
    Pending& p = s.wait[s.waits++]; p = Pending(); p.frame = n; p.turn = f.turn; rec::Hitch& h = p.h; h.t = t; h.ms = f.ms; h.usual = usual; h.since = s.last > 0 ? (float)(t - s.last) : -1; s.last = t; h.marks = s.marks; h.sinceZone = s.zoneAt >= 0 ? (int)((t - s.zoneAt) / 1000) : -1; h.chat = std::max(0, s.chat - s.chatAt[(s.chatN + 1) % 11]);
    if (int o = grow::g_opened; o != s.opened) h.uiFiles = o - s.opened;
    if (int w = know("sweeps"); w >= 0 && w != s.sweeps) { s.sweeps = w; int gone = (int)((GetTickCount() & 0x7FFFFFFF) - (unsigned)know("sweepat")); double at = t_ms(ticks()) - gone; if (at > t - h.ms - 20 && at < t + 20) h.sweep = know("sweepus") / 1000.; }
}

// ---------- what our interface says ----------
static void meter(double now) {
    State& s = *g_s; char b[480]; rec::Said o; for (int i = 0; i < 32 && g_host->data(g_host, "meter", b, sizeof b) >= 0; i++) if (rec::parse(b, &o)) { s.heard = now; s.askWait = 4000;
        if (o.what == 'b') { s.clock.begin(); event("our interface began to measure"); } else if (o.what == 'n') strcpy(s.part[o.kind == 'g'][o.id], o.name); else if (o.what == 'e') s.each = o.each;
        else if (o.what == 'm') for (int k = 0; k < o.n; k++) s.file[PARTS].add("%.0f,%s,%s,%d,%d,%d\r\n", now, o.kind == 'g' ? "signal" : "part", *partOf(o.kind == 'g', o.sums[k].id) ? partOf(o.kind == 'g', o.sums[k].id) : "?", o.sums[k].calls, o.sums[k].ms, o.sums[k].most);
        else if (o.what == 's') { rec::Second& e = o.sec; e.t = s.clock.take(e.t, now); for (int k = 0; k < e.slows; k++) { e.slow[k].t = s.clock.at(e.slow[k].t); s.file[STEPS].add("%.0f,%d,%s,%d\r\n", e.slow[k].t, e.slow[k].ms, partOf(0, e.slow[k].part), e.slow[k].own); } for (int k = 0; k < s.waits; k++) rec::join(&s.wait[k].h, e);
            rec::Second& a = s.sum; s.secs++; a.steps += e.steps; a.ms += e.ms; a.calls += e.calls; a.signals += e.signals; a.drawn += e.drawn; a.opened += e.opened; if (e.worst >= a.worst) a.worst = e.worst, a.part = e.part; s.measuring += e.calls * s.each / 1000; s.lastSec = e; } }
    if (!know("world") || !s.front) { s.askNext = std::max(s.askNext, now + 1500); return; } // nobody would read it
    bool silent = now - s.heard > 4000 && now >= s.askNext; if (!silent && now < s.renew) return; g_host->print(g_host, s.names ? "[meter] on names" : "[meter] on"); s.names = false; s.renew = now + 60000; if (silent) { s.askNext = now + s.askWait; s.askWait = std::min(30000, s.askWait * 2); }
}

// ---------- where we are, four times a second ----------
static void around(double now) {
    State& s = *g_s; char b[128], z[24]; DWORD p = 0; GetWindowThreadProcessId(GetForegroundWindow(), &p); bool front = p == GetCurrentProcessId(); if (front != s.front) event(front ? "the game is in front again" : "another window is in front"); s.front = front;
    if (g_host->data(g_host, "zone", b, sizeof b) <= 0) *b = 0; if (g_host->data(g_host, "zoneid", z, sizeof z) > 0) { char n[24]; perf::tidy(z, n, sizeof n); if (s.zone != n) { s.zoneAt = s.zone.empty() ? -1 : now; s.zone = n; } s.named.look(n, b, GetTickCount()); std::string t = s.zone + (s.named.name.empty() ? "" : " " + s.named.name); if (t != s.zoneText) { s.zoneText = t; event("zone", t.c_str()); } }
    if (g_host->data(g_host, "uistart", b, sizeof b) > 0 && s.ui != b) { if (!s.ui.empty()) event("our interface was loaded anew"); s.ui = b; } int world = know("world"), loading = world == 0, fight = know("combat") == 1; if (loading != s.loading) event(loading ? "loading" : "in the world"); s.loading = loading; if (fight != s.fight) event(fight ? "fight" : "fight over"); s.fight = fight;
    unsigned m = (fight ? rec::FIGHT : 0) | (loading ? rec::LOADING : 0) | (front ? 0 : rec::AWAY); if (m != s.marks) { s.marks = m; s.sync = true; }
    if (know("login") == 1) { if (s.loginAt < 0) s.loginAt = now; if (now - s.loginAt > 5000) InterlockedCompareExchange(&g_over, 3, 0); } else s.loginAt = -1; if (now > g_most * 1000.) InterlockedCompareExchange(&g_over, 2, 0);
}

// ---------- once a second ----------
static void second(double now) {
    State& s = *g_s; { std::string l; AcquireSRWLockExclusive(&g_memLock); l.swap(g_marked); ReleaseSRWLockExclusive(&g_memLock); if (!l.empty()) s.file[EVENTS].put(l.data(), (int)l.size()); } if (!s.asked) { s.asked = true; if (!awaited::g_wait.at) event("downloads are not counted"); } { std::string l; AcquireSRWLockExclusive(&g_memLock); l.swap(g_loads); ReleaseSRWLockExclusive(&g_memLock); for (size_t a = 0, e; (e = l.find('\n', a)) != l.npos; a = e + 1) { std::string v = l.substr(a, e - a); std::replace(v.begin(), v.end(), ',', ';'); event("loading screen", v.c_str()); } } { char m[200]; AcquireSRWLockExclusive(&g_memLock); strcpy(m, g_mem); *g_mem = 0; ReleaseSRWLockExclusive(&g_memLock); if (*m) s.file[MEMORY].add("%.0f,%s\r\n", now, m); }
    double c[13] = {}; int n = 0; if (grow::g_total) { int to = *grow::g_now; if (to >= 0 && to < grow::SIZE) { if (s.client < 0) s.client = to; for (; s.client != to; s.client = (s.client + 1) % grow::SIZE, n++) { int i = s.client; stutter::Frame f = grow::frame(i); double v[] = {f.main, f.render, f.load + grow::g_uiMs[i], grow::g_gpu[i], f.flash, f.jobs, grow::value(0, i), grow::value(4, i), grow::value(6, i), (double)f.shaders, grow::value(8, i) / 1024}; for (int k = 0; k < 11; k++) c[k] += v[k]; } } }
    char scr[64] = ",,,,"; if (scripts::g_play.at) snprintf(scr, sizeof scr, "%.2f,%d,%d,%d,%d", s.script, s.scriptSteps, s.scriptN[0] + s.scriptN[1] + s.scriptN[2] + s.scriptN[3], s.scriptN[2], s.scriptN[3]); if (now >= s.nextLoad) { bool first = !s.load.at; auto l = grow::load(s.load); s.nextLoad = now + 5000; if (!first) snprintf(s.loads, sizeof s.loads, "%.1f,%.2f,%d", l.others, l.server, s.cores); }
    int d = std::max(n, 1); const rec::Second &u = s.sum, &e = s.lastSec; int chat = s.chat; int lines = std::max(0, chat - s.had); s.had = chat; char ui[200] = ",,,,,,,,,,,,,"; if (s.secs) snprintf(ui, sizeof ui, "%d,%d,%d,%d,%d,%s,%.2f,%d,%d,%d,%d,%d,%d,%d", s.secs, u.steps, u.ms, u.calls, u.worst, partOf(0, u.part), s.measuring, u.signals, u.drawn, e.players, e.enemies, e.window, u.opened, e.clips);
    char logs[128] = ",,,,,,,"; if (tweak::logwait::g_users) { auto l = tweak::logwait::second(); snprintf(logs, sizeof logs, "%u,%.2f,%.2f,%.2f,%.2f,%.0f,%.2f,%.2f", l.lines, l.ms, l.most, l.main, l.writeMost, l.fill / 1024., l.flushMs, l.flushMost); } // the client's log: lines, what the game waited for them, and with the switch logwait what our thread needed for its longest write how much was waiting, and what the game waited for the flush after its lines
    s.file[SECONDS].add("%.0f,%d,%.1f,%d,%d,%d,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.0f,%.0f,%.0f,%.0f,%.0f,%s,%d,%.2f,%.2f,%s,%s,%s,%s\r\n", now, s.frames, s.longest, !!(s.marks & rec::FIGHT), !!(s.marks & rec::LOADING), !!(s.marks & rec::AWAY), c[0] / d, c[1] / d, c[2] / d, c[3] / d, c[4] / d, c[5] / d, c[6] / d, c[7] / d, c[8], c[9], c[10] / d, ui, lines, s.worked, s.most, scr, s.loads, logs, s.zoneText.c_str()); strcpy(s.loads, ",,"); s.script = 0; s.scriptSteps = 0; memset(s.scriptN, 0, sizeof s.scriptN);
    s.frames = 0; s.longest = 0; s.worked = s.most = 0; s.sum = rec::Second(); s.secs = 0; s.measuring = 0; s.file[FRAMES].put(s.pack.b, s.pack.n); s.pack.n = 0; if (s.pack.lost) event("frames were lost"), s.pack.lost = false; s.sync = true; for (auto& f : s.file) { f.flush(); if (f.held.failed && !s.full) { s.full = true; tell("Perf: a file of the recording cannot be written, the disk may be full. It goes on and tries again."); } }
}
static void turn() { // every 10 ms
    State& s = *g_s; double now = t_ms(ticks()); scripted(); stood(); if (now >= s.next250) { s.next250 = now + 250; around(now); } if (now >= s.next100) { s.next100 = now + 100; s.chat = std::max(0, know("chatlines")); s.chatN = (s.chatN + 1) % 11; s.chatAt[s.chatN] = s.chat; }
    LONG h = g_head; if (h - s.at > RING / 2) s.at = h - RING / 2, s.sync = true; for (; s.at != h; s.at++) { const Frame f = g_ring[s.at & (RING - 1)]; double t = t_ms(f.at); if (t - f.ms < 0) continue; if (s.sync || fabs(t - f.ms - s.nextSync) > 5) { s.pack.sync((rec::U32)(t - f.ms + .5), (unsigned short)s.marks); s.sync = false; } s.pack.frame(f.ms); s.nextSync = t; float usual = s.usual.now; if (s.usual.n >= 16 && rec::isHitch(f.ms, usual)) hitch(s.at, f, t, usual); s.usual.add(f.ms); s.frames++; s.longest = std::max(s.longest, f.ms); s.opened = grow::g_opened; }
    if (now >= s.next50) { s.next50 = now + 50; meter(now); } int left = 0; for (int i = 0; i < s.waits; i++) { Pending& p = s.wait[i]; if (!p.client && (h - p.frame > 4 || now - p.h.t > 300)) client(p, g_from); if (now - p.h.t > JOINED) { write(p); continue; } if (left != i) s.wait[left] = p; left++; } s.waits = left;
    double took = t_ms(ticks()) - now; s.worked += (float)took; s.most = std::max(s.most, (float)took); if (now >= s.next1000) { s.next1000 = now - s.next1000 > 1000 ? now + 1000 : s.next1000 + 1000; LONGLONG a = ticks(); second(now); float w = (float)((ticks() - a) * 1000. / g_freq); s.worked += w; s.most = std::max(s.most, w); }
}

// ---------- the end ----------
static std::string shown(const std::string& name) { const char* d = strstr(g_host->dir, "swlpad\\"); return std::string(d ? d : g_host->dir) + "recordings\\" + name + "\\report.txt"; }
static void conclude(const std::string& name, const char* why, bool patient) { // patient: nobody may be there to read it, so it waits until a character is in the world. It is kept until it was said
    std::string dir = std::string(g_host->dir) + "recordings\\" + name + "\\"; auto r = std::make_unique<rec::Report>(); std::string head; char b[700]; if (FILE* f = fopen((dir + "about.txt").c_str(), "rb")) { size_t n = fread(b, 1, sizeof b - 1, f); fclose(f); head.assign(b, n); } if (*why) head += std::string("It ended because ") + why + ".\r\n";
    if (!rec::read(dir, r.get())) { g_host->log(g_host, "the recording %s cannot be read", name.c_str()); g_host->save(g_host, "Recording", ""); if (!patient) tell("Perf: the recording ended, but its files cannot be read."); return; }
    std::string t = rec::text(*r, head); if (HANDLE h = CreateFileA((dir + "report.txt").c_str(), GENERIC_WRITE, FILE_SHARE_READ, 0, CREATE_ALWAYS, 0, 0); h != INVALID_HANDLE_VALUE) { DWORD w; WriteFile(h, t.data(), (DWORD)t.size(), &w, 0); CloseHandle(h); }
    if (patient) for (int there = 0; there < 16;) { if (WaitForSingleObject(g_quit, 500) == WAIT_OBJECT_0) return; there = know("world") == 1 ? there + 1 : 0; } if (*why) tell("Perf: the recording ended because %s.", why); for (auto& l : rec::summary(*r, shown(name).c_str())) tell("%s", l.c_str()); g_host->save(g_host, "Recording", "");
}
static DWORD WINAPI run(void*) {
    State& s = *g_s; bool quit; while (!(quit = WaitForSingleObject(g_quit, 10) == WAIT_OBJECT_0) && !g_over) turn(); { char b[8]; double now = t_ms(ticks()); stood(); if (s.waits) { for (int i = 0; i < s.waits; i++) { if (!s.wait[i].client) client(s.wait[i], g_from); write(s.wait[i]); } s.waits = 0; } snprintf(b, sizeof b, "%d", (int)g_over); event(quit ? "the addon was let go" : "end", b); second(now); for (auto& f : s.file) f.close(); }
    InterlockedExchange(&g_on, 0); HANDLE w = (HANDLE)InterlockedExchangePointer((void* volatile*)&g_ways, INVALID_HANDLE_VALUE); if (w != INVALID_HANDLE_VALUE) { Sleep(100); CloseHandle(w); } std::string kept = g_dir + "names.bin"; if (quit) { if (FILE* f = fopen(kept.c_str(), "wb")) { fwrite(s.part, 1, sizeof s.part, f); fclose(f); } return 0; } DeleteFileA(kept.c_str()); g_host->print(g_host, "[meter] off"); static const char* const W[] = {"", "", "its time was up", "you logged out"}; int o = g_over; conclude(g_name, W[o < 4 ? o : 0], o != 1); return 0;
}
static std::string g_before; static DWORD WINAPI late(void*) { conclude(g_before, "the game was closed or stopped", true); return 0; }
static bool join() { if (g_thread) { SetEvent(g_quit); if (WaitForSingleObject(g_thread, 6000) != WAIT_OBJECT_0) return false; CloseHandle(g_thread); g_thread = 0; } ResetEvent(g_quit); return true; }

// ---------- from the addon's own thread ----------
static void ways(const char* text) { // the lines of watch.h, each with the time of its frame in front
    if (!g_on || g_ways == INVALID_HANDLE_VALUE || g_waysSize > WAYS_MOST) return; char t[24]; int n = snprintf(t, sizeof t, "%.0f,", t_ms(g_ring[watch::g_of & (RING - 1)].at)); std::string o; for (const char* p = text; *p;) { const char* e = strchr(p, '\n'); e = e ? e + 1 : p + strlen(p); o.append(t, n); o.append(p, e - p); p = e; } DWORD w; WriteFile(g_ways, o.data(), (DWORD)o.size(), &w, 0); g_waysSize += o.size();
}
static void loading(const std::string& l) { if (!g_on) return; AcquireSRWLockExclusive(&g_memLock); g_loads += l + "\n"; ReleaseSRWLockExclusive(&g_memLock); } // from Perf's thread, as memory()
static void mark(LONGLONG at, const char* word) { char b[80]; int n = snprintf(b, sizeof b, "%.0f,mark,%s\r\n", t_ms(at), word); AcquireSRWLockExclusive(&g_memLock); g_marked.append(b, n); ReleaseSRWLockExclusive(&g_memLock); } // from Perf's thread
static void memory(const Size& z) { AcquireSRWLockExclusive(&g_memLock); snprintf(g_mem, sizeof g_mem, "%u,%u,%u,%u,%u,%u,%u,%u", z.mapped, z.open, z.gap, z.resident, z.card, z.threads, z.handles, z.ms); ReleaseSRWLockExclusive(&g_memLock); }
static std::string process() { FILETIME a, b, c, d; char t[24] = "0"; if (GetProcessTimes(GetCurrentProcess(), &a, &b, &c, &d)) snprintf(t, sizeof t, "%lx%08lx", a.dwHighDateTime, a.dwLowDateTime); return t; }
static bool open(const std::string& name, LONGLONG from, const char* waysHead, const char* first = 0) { // false: the folder cannot be written
    if (!g_quit) g_quit = CreateEventA(0, TRUE, FALSE, 0); if (!g_quit || !join()) return false; CreateDirectoryA((std::string(g_host->dir) + "recordings").c_str(), 0); g_name = name; g_dir = std::string(g_host->dir) + "recordings\\" + name + "\\"; CreateDirectoryA(g_dir.c_str(), 0); g_from = from; g_over = 0; delete g_s; g_s = new State(); State& s = *g_s;
    for (int i = 0; i < FILES_; i++) s.file[i].open(g_dir + NAME[i], TOP[i]); if (s.file[FRAMES].h == INVALID_HANDLE_VALUE) { for (auto& f : s.file) f.close(); return false; }
    s.at = g_head; s.sync = s.front = true; s.turns = scripts::g_head; s.stops = awaited::g_head; strcpy(s.loads, ",,"); { SYSTEM_INFO i; GetSystemInfo(&i); s.cores = (int)i.dwNumberOfProcessors; } s.zoneAt = s.loginAt = -1; s.client = -1; s.heard = -1e9; s.askWait = 4000; s.sweeps = know("sweeps"); s.minute = -1; s.opened = grow::g_opened; int chat = std::max(0, know("chatlines")); s.chat = s.had = chat; for (int& c : s.chatAt) c = chat; double now = t_ms(ticks()); s.next1000 = now + 1000; s.names = now > 2000; if (FILE* f = fopen((g_dir + "names.bin").c_str(), "rb")) { if (fread(s.part, 1, sizeof s.part, f) != sizeof s.part) memset(s.part, 0, sizeof s.part); for (auto& k : s.part) for (auto& p : k) p[sizeof p - 1] = 0; fclose(f); } // names: our interface has said them already, to the one before us, which has left them in a file
    g_ways = CreateFileA((g_dir + "ways.csv").c_str(), FILE_APPEND_DATA, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_ALWAYS, 0, 0); if (g_ways != INVALID_HANDLE_VALUE) { DWORD w; g_waysSize = GetFileSize(g_ways, 0); if (!g_waysSize) { std::string h = std::string("t_ms,") + waysHead; WriteFile(g_ways, h.data(), (DWORD)h.size(), &w, 0); } }
    if (first) event(first); InterlockedExchange(&g_on, 1); g_thread = CreateThread(0, 128 << 10, run, 0, STACK_SIZE_PARAM_IS_A_RESERVATION, 0); if (g_thread) return true; InterlockedExchange(&g_on, 0); for (auto& f : s.file) f.close(); return false;
}
static bool begin(const char* waysHead, const std::string& on) {
    SYSTEMTIME t; GetLocalTime(&t); char n[40], b[900]; snprintf(n, sizeof n, "%04d-%02d-%02d_%02d-%02d-%02d", t.wYear, t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond); LONGLONG from = ticks(); if (!open(n, from, waysHead)) return false; RECT r = {}; GetClientRect((HWND)(LONG_PTR)g_window, &r); SYSTEM_INFO i; GetSystemInfo(&i);
    snprintf(b, sizeof b, "Begun %04d-%02d-%02d %02d:%02d, picture %ld x %ld, %lu processors. Perf: %.500s.\r\n", t.wYear, t.wMonth, t.wDay, t.wHour, t.wMinute, r.right, r.bottom, i.dwNumberOfProcessors, on.c_str()); if (HANDLE h = CreateFileA((g_dir + "about.txt").c_str(), GENERIC_WRITE, FILE_SHARE_READ, 0, CREATE_ALWAYS, 0, 0); h != INVALID_HANDLE_VALUE) { DWORD w; WriteFile(h, b, (DWORD)strlen(b), &w, 0); CloseHandle(h); }
    snprintf(b, sizeof b, "%s %s %lld", n, process().c_str(), from); g_host->save(g_host, "Recording", b); return true;
}
static bool again(const char* waysHead, void (*before)()) { // before: what must be there first, as our thread reads it.  when the addon starts: true if a recording goes on. One of a game that is no more is brought to its end
    char b[120], n[40], p[24]; long long from; if (g_host->saved(g_host, "Recording", "", b, sizeof b) <= 0 || sscanf(b, "%39[0-9_-] %23s %lld", n, p, &from) != 3) return false; if (process() == p && ticks() > from && ticks() - from < g_most * g_freq) { before(); if (open(n, from, waysHead, "the addon was started again")) return true; tell("Perf: the recording could not go on, its files cannot be opened. What was written is in recordings."); return false; }
    if (!g_quit) g_quit = CreateEventA(0, TRUE, FALSE, 0); g_before = n; if (g_quit) g_thread = CreateThread(0, 0, late, 0, 0, 0); return false;
}
static int minutes() { return (int)(t_ms(ticks()) / 60000); }
}
