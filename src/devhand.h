// The Windows side of dev.h: runs the commands of tools/dev, collects what is answered, and puts back what a sequence has changed. Nothing here sends anything to the game or presses a key, but for reloadui, which the core does as AutoReload would (reloadStep in core.cpp).
// Three threads come here: the addon "stage" with what the tool asks (dev), the one that looks after the addons twice a second (tick), and whoever writes a line (heard, line).
#pragma once
#include "addons.h"
#include "dev.h"
#include "due.h"
namespace dev {
static void (*g_facts)(Facts*); static bool (*g_ours)(int vk); static bool (*g_setMode)(int); static void (*g_reload)(bool); // of the core: how things are; is this key down because we hold it; writes Mode into swlpad.ini; the interface starts anew at the next calm moment, or (false) not after all
static SRWLOCK g_do = SRWLOCK_INIT, g_jobLock = SRWLOCK_INIT; static Job g_job; static volatile LONG g_waits; // g_do: one at a time, never taken by who writes a line. g_waits: g_job wants lines
static bool g_seq, g_back, g_blocked; static DWORD g_beat, g_cleanAt, g_backNext; static int g_wantMode = -1; static std::string g_sign; static DWORD g_signAt; // all under g_do. g_seq: a sequence runs. g_back: what it changed is still to be put back. g_blocked: /dev stop
enum { DEAD = 15000, SHOWN = 6000, STILL = 3000 };

static void heard(const char* who, const char* text) { if (!g_waits) return; AcquireSRWLockExclusive(&g_jobLock); g_job.hear(who, text, GetTickCount()); ReleaseSRWLockExclusive(&g_jobLock); }
static bool line(const char* s) { // of the UI's log, controller thread. True: it is dealt with. "cost: ...", and "dev <n> <job> ok | no <why> | over". Longer than what others get
    if (!g_waits) return false; const char* c = pad::uiLine(s); if (c && !strncmp(c, "cost: ", 6)) { heard("ui", c + 6); return true; }
    if (c && !strncmp(c, "started, potion icon", 20)) { AcquireSRWLockExclusive(&g_jobLock); if (g_job.on && g_job.who == "ui") g_job.end("our interface was loaded anew meanwhile"); ReleaseSRWLockExclusive(&g_jobLock); return false; }
    c = pad::uiCommand(s, "dev"); if (!c) return false; char w[8] = "", why[64] = ""; unsigned id = 0; int n = sscanf(c, "%u %7s %63[a-z ]", &id, w, why); AcquireSRWLockExclusive(&g_jobLock);
    if (n >= 2 && g_job.on && g_job.who == "ui" && id == g_job.id) { if (!strcmp(w, "over")) g_job.end(""); else if (!strcmp(w, "no")) g_job.end(*why ? why : "the interface refuses"); } ReleaseSRWLockExclusive(&g_jobLock); return true;
}
static void reloaded(const char* why) { // controller thread: what came of reloadui, "" if our interface is there again
    if (!*why) { heard("core", "Our interface has started anew."); return; } AcquireSRWLockExclusive(&g_jobLock); if (g_job.on && g_job.who == "core") g_job.end(why); ReleaseSRWLockExclusive(&g_jobLock);
}
static int game(char* b, int cap) { int n = addons::hData(0, "window", b, cap); return n <= 0 || !*b ? -1 : strcmp(b, "none") ? 1 : 0; } // is a window of the game open? The interface says so, see SwlPadTheirs.as
static Facts facts() { Facts f; if (g_facts) g_facts(&f); char b[16]; int n = addons::hData(0, "combat", b, sizeof b); f.fight = n > 0 && (*b == '0' || *b == '1') ? *b - '0' : -1; f.window = game(b, sizeof b); return f; }

// ---------- when did somebody touch anything? The controller is always known. Keys and mouse only while the tool asks, and for two minutes after: looking costs a little ----------
static DWORD g_askedAt, g_watchFrom, g_touchAt; static bool g_watch;
static void watch() {
    DWORD t = GetTickCount(); static POINT was; if (g_watch && t - g_askedAt > 120000) g_watch = false; if (!g_watch) return; POINT p = was; GetCursorPos(&p); bool any = t != g_watchFrom && (abs(p.x - was.x) > 2 || abs(p.y - was.y) > 2) && cursor::shown(); was = p; // without a pointer it is the client that moves it
    for (int i = 1; i < 255; i++) if (GetAsyncKeyState(i) < 0 && !(g_ours && g_ours(i))) any = true; if (any) g_touchAt = t;
}

// ---------- what was set before a sequence ----------
static void keptFile(char* p, const char* more) { snprintf(p, MAX_PATH + 80, "%sstage\\before.txt%s", addons::g_root, more); }
static std::string now(const char* addon, const addons::Option& o) { char f[MAX_PATH + 80], v[24]; snprintf(f, sizeof f, "%s%s\\addon.ini", addons::g_root, addon); GetPrivateProfileStringA("Settings", o.key, o.def, v, sizeof v, f); return v; }
static bool keepAll(std::string* why) {
    std::vector<Kept> k; for (auto a : SETTABLE) for (auto& o : addons::options(a)) if (!o.act) { auto v = now(a, o); if (v.find_first_of("\r\n") == v.npos) k.push_back({a, o.key, v}); }
    char p[MAX_PATH + 80], n[MAX_PATH + 80]; keptFile(p, ""); keptFile(n, ".new"); if (!inifile::write(n, keep(k, facts().mode), true) || !MoveFileExA(n, p, MOVEFILE_REPLACE_EXISTING)) { *why = "what is set now could not be written down, so nothing begins"; return false; } return true;
}
static bool putBack(bool* clean) { // writes only what is different. False: it could not all be written, or the file is no good
    char p[MAX_PATH + 80]; keptFile(p, ""); std::string t; std::vector<Kept> k; int mode; *clean = true; auto f = inifile::read(p, &t); if (f == inifile::BUSY) return *clean = false; if (f == inifile::NONE) return true;
    if (!kept(t, &k, &mode)) { addons::say("dev: before.txt is damaged and is left out"); DeleteFileA(p); return true; } bool ok = true;
    for (auto a : SETTABLE) { inifile::Keys w; for (auto& o : addons::options(a)) if (!o.act) for (auto& x : k) if (x.addon == a && x.key == o.key && x.value != now(a, o)) { char* e; double v = strtod(x.value.c_str(), &e); if (x.value.empty() || *e || !(o.number ? v >= o.min && v <= o.max : v == 0 || v == 1)) continue; w.push_back({x.key, x.value}); }
        if (w.empty()) continue; *clean = false; char i[MAX_PATH + 80]; snprintf(i, sizeof i, "%s%s\\addon.ini", addons::g_root, a); const char* why = inifile::set(i, w, 0); addons::say("dev: %s, %d settings put back%s%s", a, (int)w.size(), why ? " in vain: " : "", why ? why : ""); ok &= !why; }
    if (mode >= 0 && mode != facts().mode && g_setMode) { *clean = false; ok &= g_setMode(mode); } return ok;
}
static void back() { // until all is as it was, and has stayed so for a moment: Perf writes a configuration on a thread of its own
    if (!g_back || g_seq || !due::at(GetTickCount(), g_backNext)) return; Facts f = facts(); if (!f.login && uncalm(f)) return; g_backNext = GetTickCount() + 1000; bool clean; if (!putBack(&clean)) { g_backNext += 4000; return; } if (!clean) { g_cleanAt = 0; return; }
    if (!g_cleanAt) { g_cleanAt = due::stamp(GetTickCount()); return; } if (GetTickCount() - g_cleanAt < STILL) return; char p[MAX_PATH + 80]; keptFile(p, ""); DeleteFileA(p); g_back = false; addons::say("dev: everything is as it was before the sequence");
}
static void give(const char* why) { // ends what is under way
    AcquireSRWLockExclusive(&g_jobLock); Job j = g_job; g_job.end(why); g_waits = 0; ReleaseSRWLockExclusive(&g_jobLock);
    if (j.on && j.who == "perf" && j.rule->flags & LASTS) addons::typed("perf", "stop"); if (j.on && j.who == "core" && g_reload) g_reload(false); if (j.on && j.who == "ui") addons::addLine("stop", (int)j.id);
}
static bool g_paged; // a sequence, or the last command, has opened the page of the small interface
static void over(const char* why) { give(why); if (g_paged) { g_paged = false; addons::addLine("page end", 1000000000); /* a number no command has: with 0 it would be a line for the chat */ } if (!g_seq) return; g_seq = false; if (LONG v = hand::g_live; *why && v && v != stage::PLAYING) { char a[128]; hand::run(0, "stop", a, sizeof a); } /* what it had opened */ g_back = true; g_cleanAt = 0; g_backNext = GetTickCount() + 1500; addons::say("dev: the sequence is over, %s", *why ? why : "done"); } // Perf may still be writing what the last command asked for

static void tick() { // twice a second, on the thread that looks after the addons: goes on also when "stage" is switched off
    static bool first = true; AcquireSRWLockExclusive(&g_do); if (first) { first = false; char p[MAX_PATH + 80]; keptFile(p, ""); g_back = GetFileAttributesA(p) != INVALID_FILE_ATTRIBUTES; } // the game, or our core, ended in the middle of one
    if (g_waits) { AcquireSRWLockExclusive(&g_jobLock); if (g_wantMode >= 0 && g_job.who == "core" && facts().mode == g_wantMode) { g_job.hear("core", g_wantMode ? "Mode: the game's own controls." : "Mode: the controller.", GetTickCount()); g_wantMode = -1; } g_job.step(GetTickCount()); if (!g_job.on) g_waits = 0; ReleaseSRWLockExclusive(&g_jobLock); }
    if (g_seq && GetTickCount() - g_beat > DEAD) over("no word from the tool"); back(); watch(); ReleaseSRWLockExclusive(&g_do);
}

// ---------- what the tool asks ----------
static bool order(const char* s, bool seq, std::string* o) {
    Order c; std::string why; auto no = [&](const std::string& t) { *o = "text=" + t + "\n"; return false; }; if (!parse(s, &c, &why)) return no(why); const Rule& r = *c.rule; Facts f = facts();
    if (g_blocked) return no("the player has stopped it in the game; /dev go there allows it again"); if (g_seq != seq && !(r.flags & STOPS)) return no(seq ? "the sequence is over" : "a sequence is running: tools/dev stop ends it"); if (seq && r.flags & ALONE) return no("not in a sequence, as it could not be put back");
    if (g_back) return no("what the last sequence changed is not put back yet"); if (!f.world) return no(f.login ? "no character is in the world" : "no character is in the world, or a zone is loading"); if (hand::g_live && (r.where != UI || hand::g_live == stage::PLAYING)) return no(hand::g_live == stage::PLAYING ? "somebody is being filmed" : "the stage is on, and addons rest meanwhile: tools/stage stop");
    if (r.flags & CALM) if (auto u = uncalm(f)) return no(u); if (r.where == UI && (!f.front || f.mode != 0)) return no(f.mode ? "only with the controller's interface" : "the game is not in front, so its answer would not be seen"); if (r.where == SMALL && (!f.front || f.mode != pad::NATIVE)) return no(f.front ? "only with the game's own controls; with the controller there is tools/stage" : "the game is not in front, so its answer would not be seen");
    const char* who = r.where == ADDON ? r.name : r.where == UI || r.where == SMALL ? "ui" : r.where == MODE ? "core" : 0; if (!who) for (auto a : SETTABLE) if (c.addon == a) who = a; // a word that stays
    AcquireSRWLockExclusive(&g_jobLock); bool busy = g_job.on, joins = busy && r.flags & STOPS && g_job.who == who; size_t at = g_job.lines.size(); std::string of = g_job.line; ReleaseSRWLockExclusive(&g_jobLock); if (busy && !joins) return no("still waiting for the answer to " + of + ". tools/dev answer shows it, tools/dev stop gives it up");
    std::string key; if (r.where == SET) { auto k = addons::cardsOf(who); for (auto& q : addons::options(who)) { auto* w = k.find(q.key); if (!q.act && (pad::ieq(q.key, c.key.c_str()) || (w && pad::ieq(w->name.c_str(), c.key.c_str())))) { key = std::string(who) + "." + q.key; why = now(who, q); } } if (key.empty()) return no(std::string("there is no setting ") + c.key + " in " + who); }
    if (r.where == ADDON && addons::state(who) != 1) return no(std::string("the addon ") + who + " is off");
    if (!joins) { AcquireSRWLockExclusive(&g_jobLock); g_job.begin(c, who, GetTickCount()); at = 0; g_waits = 1; ReleaseSRWLockExclusive(&g_jobLock); }
    addons::say("dev: %s", c.line.c_str()); g_sign = "Assistant: " + c.line; g_signAt = GetTickCount(); bool ok = true;
    if (r.where == ADDON) ok = addons::typed(r.name, c.words.c_str()); else if (r.where == UI) addons::addLine(("cost " + std::to_string(c.n)).c_str(), (int)g_job.id);
    else if (r.where == SMALL) { addons::addLine(c.line.c_str(), (int)g_job.id); g_paged = c.words != "close"; }
    else if (r.where == MODE && !strcmp(r.name, "reloadui")) { g_wantMode = -1; ok = g_reload != 0; if (ok) g_reload(true); } else if (r.where == MODE) { g_wantMode = c.words == "game" ? pad::NATIVE : 0; ok = g_setMode && g_setMode(g_wantMode); } else { ok = addons::setOption(key.c_str(), c.value.c_str()); if (ok) heard(who, (key + "=" + c.value + ", was " + why).c_str()); }
    if (!ok) { if (!joins) { AcquireSRWLockExclusive(&g_jobLock); g_job.end("it could not be done"); g_waits = 0; ReleaseSRWLockExclusive(&g_jobLock); } return no(r.where == SET ? "not a value for " + key + ", or its file cannot be written now" : r.where == ADDON ? "the addon has not started yet" : "swlpad.ini cannot be written now"); }
    *o = "from=" + std::to_string(at) + "\n"; return true;
}
static std::string state() {
    DWORD t = GetTickCount(); if (!g_watch) { g_watch = true; g_watchFrom = t; g_askedAt = t; } g_askedAt = t; watch(); Facts f = facts(); char b[700], id[16] = "", zone[128] = ""; addons::hData(0, "zoneid", id, sizeof id); addons::hData(0, "zone", zone, sizeof zone); for (char* c = zone; *c; c++) if ((BYTE)*c < 32) *c = ' ';
    DWORD seen = t - g_watchFrom, last = g_touchAt && due::reached(g_touchAt, g_watchFrom) ? t - g_touchAt : seen; if (f.padUsed && t - f.padAt < last) last = t - f.padAt; bool still = !uncalm(f) && !f.moving && !f.typing && !covered(f) && !f.screen && seen >= STILL && last >= STILL;
    AcquireSRWLockShared(&g_jobLock); std::string of = g_job.on ? g_job.line : ""; ReleaseSRWLockShared(&g_jobLock); auto n = stage::screen(f.screen); // names only of zones
    snprintf(b, sizeof b, "world=%s\nfront=%d\nzoneid=%s\nzone=%s\nmode=%s\nfight=%s\nmoving=%d\nwindow=%s\ntyping=%d\nuntouched=%lu\nstill=%d\nwaits=%s\nseq=%d\nback=%d\nstopped=%d\n", f.world ? "yes" : f.login ? "login" : "no", f.front, f.world ? id : "", f.world ? zone : "", f.mode ? "game" : "controller", f.fight < 0 || !f.front ? "unknown" : f.fight ? "yes" : "no", f.moving, n ? n->name : f.screen ? "other" : f.window > 0 ? "game" : covered(f) ? "pointer" : "none", f.typing, last / 1000, still, of.c_str(), g_seq, g_back, g_blocked); return b;
}
static std::string said(size_t from) { // what was answered from that line on
    AcquireSRWLockShared(&g_jobLock); std::string o; size_t i = from, n = 0; for (; i < g_job.lines.size() && n < 12000; i++) { o += "line=" + g_job.lines[i] + "\n"; n += g_job.lines[i].size() + 6; } bool all = i >= g_job.lines.size(); o = "of=" + g_job.line + "\nnext=" + std::to_string(i) + "\nbusy=" + (g_job.on || !all ? "1" : "0") + "\nnote=" + (all ? g_job.note : "") + "\n" + o; ReleaseSRWLockShared(&g_jobLock); return o;
}
static bool waits() { AcquireSRWLockShared(&g_jobLock); bool on = g_job.on; ReleaseSRWLockShared(&g_jobLock); return on; }
static bool ask(const char* w, std::string* o) { // under g_do
    std::string why; Order c; auto no = [&](const char* t) { *o = std::string("text=") + t + "\n"; return false; };
    if (!strcmp(w, "sign")) { *o = waits() || g_seq || (!g_sign.empty() && GetTickCount() - g_signAt < SHOWN) ? "sign=" + g_sign + "\n" : ""; return true; } // no word of the tool's
    if (!strcmp(w, "block")) { g_blocked = true; over("the player has stopped it"); return true; } if (!strcmp(w, "allow")) { g_blocked = false; return true; } if (!strcmp(w, "leave")) { over("the addon was switched off"); return true; } // nor these
    g_beat = GetTickCount(); if (!strcmp(w, "ping")) { *o = g_seq ? "seq=1\n" : "seq=0\n"; return true; } if (!strcmp(w, "state")) { *o = state(); return true; } if (!strcmp(w, "list")) { *o = list(); return true; }
    if (!strcmp(w, "look") || !strcmp(w, "looked")) { // before and after a picture. The rest of it is in the addon
        if (g_blocked) return no("the player has stopped it in the game; /dev go there allows it again"); if (auto u = unseen(facts())) return no(u); if (!w[4]) { g_sign = "Assistant: a picture of the game"; g_signAt = GetTickCount(); addons::say("dev: a picture"); } return true; }
    if (!strncmp(w, "said ", 5) && w[5] >= '0' && w[5] <= '9') { *o = said(strtoul(w + 5, 0, 10)); return true; }
    if (!strncmp(w, "do ", 3)) return order(w + 3, false, o); if (!strncmp(w, "in ", 3)) return order(w + 3, true, o);
    if (!strncmp(w, "check ", 6)) { if (!parse(w + 6, &c, &why)) return no(why.c_str()); return c.rule->flags & ALONE ? no("not in a sequence, as it could not be put back") : true; }
    if (!strcmp(w, "stop")) { bool any = g_seq || waits(); over("stopped"); *o = any ? "line=stopped\n" : "line=nothing was running\n"; return true; } if (!strcmp(w, "end")) { if (!g_seq) return no("the sequence is over"); over(""); return true; }
    if (!strcmp(w, "begin")) { if (g_blocked) return no("the player has stopped it in the game; /dev go there allows it again"); if (g_seq || waits()) return no("something is running already: tools/dev stop ends it"); if (g_back) return no("what the last sequence changed is not put back yet"); if (!facts().world) return no("no character is in the world"); if (!keepAll(&why)) return no(why.c_str()); g_seq = true; g_sign = "Assistant: a sequence begins"; g_signAt = GetTickCount(); addons::say("dev: a sequence begins"); return true; }
    return no("not a command of tools/dev");
}
static void start(void (*facts)(Facts*), bool (*ours)(int), bool (*setMode)(int), void (*reload)(bool)) { g_reload = reload; g_facts = facts; g_ours = ours; g_setMode = setMode; addons::g_heard = heard; addons::g_tick = tick; } // before the addons
}
static bool hand::dev(const AddonHost*, const char* words, char* answer, int size) { AcquireSRWLockExclusive(&::dev::g_do); std::string o; bool ok = ::dev::ask(words, &o); ReleaseSRWLockExclusive(&::dev::g_do); if (size > 0) lstrcpynA(answer, o.c_str(), size); return ok; }
