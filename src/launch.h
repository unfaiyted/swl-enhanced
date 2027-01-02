// What the controller does in Funcom's launcher: which button is chosen, and when a press is given on to it. No Windows calls, so the same code runs in the program,
// in test/launch_test.cpp and against the launcher's own Flash (test/launcherui.sh). Study: docs/client/launcher.md
#pragma once
#include <stdint.h>
#include <string.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include "due.h"
namespace launch {
enum { W = 792, H = 692, NAME = 160 }; // the window, and the stage Patcher.swf was drawn for
enum { UP = 1, DOWN = 2, LEFT = 4, RIGHT = 8, START = 0x10, A = 0x1000, B = 0x2000, X = 0x4000, PRESSES = A | B | X | START };
enum Place { ALWAYS, OPTIONS, LICENCE };
enum Screen { NONE, MAIN, PANEL, LIST, TERMS, QUESTION };
struct Box { float x0, y0, x1, y1; float cx() const { return (x0 + x1) / 2; } float cy() const { return (y0 + y1) / 2; } };
// Under _root.patcher. Where it is on the stage, and the _x and _y it has in the version this was made for: another place means another launcher.
struct Ctl { const char* name; Place place; Box at; float x, y; };
enum { C_START, C_ACCOUNT, C_NOTES, C_OPTIONS, C_MIN, C_QUIT, C_REPAIR, C_LANG, C_AUDIO, C_RES, C_MODE, C_DX9, C_DX11, C_SOUND, C_MUSIC, C_FULL, C_SLIDER, C_RESET, C_APPLY, C_ACCEPT, C_DECLINE, CTLS, YES = 100, NO, OURS = 150, NEWS, WHATS, AUTO, OLDNEWS, STARTS, REPORT, ASKYES, ASKNOT, ASKNEVER, PAUSE, PLAYNOW, FETCH, DONT, LASTOURS = DONT, ROW = 200 };
static const Ctl ctls[CTLS] = {
    {"m_StartButton", ALWAYS, {272,458,519,490}, 272, 458.15f}, {"m_AccountButton", ALWAYS, {327,516,464,537}, 326.95f, 516}, {"m_NotesButton", ALWAYS, {469,516,606,537}, 468.95f, 516},
    {"m_OptionsButton", ALWAYS, {610,516,747,537}, 610.15f, 516}, {"i_MinimizePatcherButton", ALWAYS, {730,26,746,42}, 730, 25.85f}, {"i_ExitPatcherButton", ALWAYS, {750,26,766,42}, 750, 25.8f},
    {"m_Options.m_RepairBrokenDataButton", OPTIONS, {65,157,268,179}, 21.5f, 75.9f}, {"m_Options.m_LanguageDropdown", OPTIONS, {63,225,269,245}, 20, 144}, {"m_Options.m_AudioLanguageDropdown", OPTIONS, {63,290,269,310}, 20, 209},
    {"m_Options.m_ResolutionDropdown", OPTIONS, {292,181,498,201}, 249, 100}, {"m_Options.m_DisplayOptionDropdown", OPTIONS, {292,247,498,267}, 249, 166},
    {"m_Options.m_DirectX9RdBtn", OPTIONS, {292,320,499,342}, 249, 239}, {"m_Options.m_DirectX11RdBtn", OPTIONS, {292,340,499,362}, 249, 259},
    {"m_Options.m_SoundChkBox", OPTIONS, {519,156,728,177}, 476, 75}, {"m_Options.m_MusicChkBox", OPTIONS, {519,179,728,200}, 476, 98}, {"m_Options.m_FullClientCheckbox", OPTIONS, {519,275,728,296}, 476, 194},
    {"m_Options.m_ThrottleSlider", OPTIONS, {525,334,720,349}, 482.3f, 254.35f}, {"m_Options.m_ResetButton", OPTIONS, {224,409,389,430}, 180.85f, 327.7f}, {"m_Options.m_ApplyButton", OPTIONS, {399,409,564,430}, 356.1f, 327.7f},
    {"m_EULA.m_AcceptButton", LICENCE, {252,402,379,424}, 209.35f, 321.45f}, {"m_EULA.m_DeclineButton", LICENCE, {414,402,541,424}, 371.35f, 321.45f}};
// Where a place of the Flash is in the window. All places in this file are the Flash's own; what goes to the window (pointer, frame, hints) goes through this. The framework stretches the launcher's Flash to the window
// by what is painted in it: 675 of the 692 lines, so in the version of 2021 it is 1.025 times as high. That is not written down here but learned from the launcher (Brain::learn).
struct Map {
    float sx = 1, tx = 0, sy = 1, ty = 0; float x(float v) const { return v * sx + tx; } float y(float v) const { return v * sy + ty; } float backX(float v) const { return (v - tx) / sx; } float backY(float v) const { return (v - ty) / sy; }
    Box box(const Box& b) const { return {roundf(x(b.x0)), roundf(y(b.y0)), roundf(x(b.x1)), roundf(y(b.y1))}; }
    bool plausible() const { if (!(sx >= .8f && sx <= 1.25f && sy >= .8f && sy <= 1.25f)) return false; for (auto& c : ctls) { Box b = box(c.at); if (b.x0 < 0 || b.y0 < 0 || b.x1 > W || b.y1 > H) return false; } return true; } // a little larger or smaller, and every button in the window
};
static const float spots[3][2] = {{120, 60}, {700, 480}, {200, 470}}; // in the window: where the pointer is sent to learn it. No button is there, and it is only moved
static const int lists[4] = {C_LANG, C_AUDIO, C_RES, C_MODE};
static const char* const asks[4] = {"m_QuitPrompt", "m_Options.m_ResetPrefsPrompt", "m_Options.m_LanguageSelectionPrompt", "m_Options.m_BrokenDataPrompt"};
static const Box askYes = {221,401,396,446}, askNo = {396,401,571,446}, notesText = {66,102,732,420};
// Our own panel, over the dead advertising field below: from the lower edge of the launcher's box to the end of its Flash. Under the button for the controls lie two smaller ones, only while there is a newer version: to update, and what is new. At the right end of the line with the hints: "Update automatically", before it "Show news", and before that "Start by itself". Beside the name: "Report a problem". After a game that did not close properly its question takes the place of the newer version, until it is answered.
static const Box ourPanel = {16, 549, 775, 675}, ourButton = {469, 587, 747, 610}, newsButton = {469, 614, 605, 635}, whatsButton = {611, 614, 747, 635}, autoButton = {585, 645, 747, 665}, pageButton = {470, 645, 575, 665}, startButton = {352, 645, 467, 665}, reportButton = {333, 565, 459, 585}, askButtons[3] = {{485, 614, 535, 635}, {541, 614, 631, 635}, {637, 614, 747, 635}}, adField = {33, 563, 760, 654};
// While clothes, weapons and figures are fetched (fetch.h) this lies over Start, between the launcher's page and its grey line: what goes on, and two buttons. Neither is over Start itself, so a click of habit there means nothing. In the row of the newer version: the two about fetching, if that row is free.
static const Box cover = {43, 445, 747, 502}, pauseButton = {57, 476, 133, 496}, playButton = {141, 476, 265, 496};
// What a click with the mouse is meant for: the button with all the room around it, up to half way to its neighbour. They touch and never overlap, and all lie on our panel, so nothing here can reach a button of the launcher.
enum Hit { N_NONE, N_BUTTON, N_NEWS, N_WHATS, N_AUTO, N_PAGE, N_START, N_REPORT, N_YES, N_NOTNOW, N_NEVER, N_PAUSE, N_PLAY, N_FETCH, N_DONT, HITS }; enum { M_COVER = 1, M_FETCH = 2, M_DONT = 4 }; // what there is for the last four
static const Box zones[HITS] = {{}, {466, 581, 760, 612}, {463, 612, 608, 640}, {608, 612, 760, 640}, {580, 640, 760, 675}, {468.5f, 640, 580, 675}, {340, 640, 468.5f, 675}, {325, 556, 466, 590}, {479, 612, 538, 640}, {538, 612, 634, 640}, {634, 612, 760, 640}, {43, 472, 137, 502}, {137, 472, 271, 502}, {463, 612, 608, 640}, {608, 612, 760, 640}};
inline int hit(const Map& m, float x, float y, bool news, bool only, bool asks, int more = 0) { // x, y in the window. news: a newer version is offered, only: without the button to update; asks: the question about the last game stands there instead
    for (int i = 1; i < HITS; i++) { if (i >= N_PAUSE ? !(more & (i <= N_PLAY ? M_COVER : i == N_FETCH ? M_FETCH : M_DONT)) : i >= N_YES ? !asks : i == N_NEWS ? !news || only : i == N_WHATS && !news) continue; const Box b = m.box(zones[i]); if (x >= b.x0 && x < b.x1 && y >= b.y0 && y < b.y1) return i; }
    return N_NONE;
}
// The launcher puts its window in the middle of the whole screen and does not ask for the taskbar. On a laptop with 1920 x 1080 at 150 % there are 720 lines for a window of 692, and the taskbar lies over our lowest row. So the window goes up as far as needed; at the top 16 lines may go, the launcher's own buttons begin at 26.
inline long lifted(long top, long freeTop, long freeBottom) { const long fits = freeBottom - H, most = freeTop - 16, to = fits > most ? fits : most; return to < top ? to : top; }
static const float panelX = 43.15f, panelY = 80.9f;
static const float nowhereX = 180, nowhereY = 527; // the bare grey left of the buttons: where a press is let go that must not count

// ---------- what is read ----------
// Numbers and yes/no only, never a text: nothing that is written in the launcher is ever looked at.
enum { V_SHOWN = CTLS * 2, L_OPEN = 0, L_X, L_Y, L_W, L_SEL, L_ROWS, L_ALL, L_SCROLL, L_R0, L_R1, L_N, Q_X = 0, Q_YES, Q_BUTTONS, Q_N, V_LIST = V_SHOWN, V_ASK = V_LIST + 4 * L_N, V_OPT = V_ASK + 4 * Q_N, V_NOTES, V_LIC, V_MX, V_MY, V_THUMB, V_X, V_Y, V_SX, V_SY, V_DX9, VALUES };
struct Values { char kind[VALUES] = {}; double v[VALUES] = {}; bool is(int i) const { return kind[i] == 'b' && v[i]; } bool num(int i) const { return kind[i] == 'n' && isfinite(v[i]); } };
inline void nameOf(int i, char* out, size_t n) {
    static const char* const l[] = {"isOpen", "_dropdown._x", "_dropdown._y", "_dropdown._width", "selectedIndex", "_dropdown.rowCount", "_dropdown.dataProvider.length", "_dropdown.scrollPosition", "_dropdown.renderers.0._y", "_dropdown.renderers.1._y"};
    static const char* const q[] = {"_x", "promptButton.m_PositiveAnswer", "promptButton.m_NumButtons"};
    static const char* const rest[] = {"m_Options._visible", "m_Notes._visible", "m_EULA._visible", "_xmouse", "_ymouse", "m_Options.m_ThrottleSlider.thumb._x", "_x", "_y", "_xscale", "_yscale", "m_Options.m_DirectX9RdBtn.selected"};
    if (i < V_LIST) snprintf(out, n, "_root.patcher.%s.%s", ctls[i / 2].name, i & 1 ? "disabled" : "_visible");
    else if (i < V_ASK) snprintf(out, n, "_root.patcher.%s.%s", ctls[lists[(i - V_LIST) / L_N]].name, l[(i - V_LIST) % L_N]);
    else if (i < V_OPT) snprintf(out, n, "_root.patcher.%s.m_PromptContainer.%s", asks[(i - V_ASK) / Q_N], q[(i - V_ASK) % Q_N]);
    else snprintf(out, n, "_root.patcher.%s", rest[i - V_OPT]);
}
// The places it was made for: CTLS * 2 numbers and 6 of the panels. 1: all as expected, 0: not there yet, -1: another launcher.
enum { PLACES = CTLS * 2 + 6 };
inline void placeOf(int i, char* out, size_t n, float* want) {
    static const char* const p[] = {"m_Options", "m_Notes", "m_EULA"}; static const float at[] = {43.15f, 80.9f, 43.05f, 80.9f, 42.95f, 81.25f};
    if (i < CTLS * 2) { snprintf(out, n, "_root.patcher.%s.%s", ctls[i / 2].name, i & 1 ? "_y" : "_x"); *want = i & 1 ? ctls[i / 2].y : ctls[i / 2].x; }
    else { i -= CTLS * 2; snprintf(out, n, "_root.patcher.%s.%s", p[i / 2], i & 1 ? "_y" : "_x"); *want = at[i]; }
}
inline int placesFit(const char* kind, const double* v, int* bad) {
    int there = 0; *bad = -1; for (int i = 0; i < PLACES; i++) { char n[NAME]; float want; placeOf(i, n, sizeof n, &want); if (kind[i] != 'n') continue; there++; if (!(fabs(v[i] - want) <= 1.5)) *bad = i; }
    return there < PLACES ? 0 : *bad < 0 ? 1 : -1;
}

struct View { Screen screen = NONE; int ask = -1, list = -1, rows = 0, shownRows = 0, scroll = 0, picked = 0; bool on[CTLS] = {}, notes = false, single = false; int yes = -1; float listX = 0, listY = 0, pitch = 0, mx = -1, my = -1, thumb = -1; bool pointer = false, laid = false, dx9 = false, dx11 = false, ours = false, news = false, only = false, asks = false, hold = false; int more = 0; Map own; uint32_t sig = 0; }; // own, laid: where the launcher's own numbers say its Flash lies. dx11: it says that DirectX 9 is not chosen; both false: it says nothing. ours: our button can be chosen, news: the two for a newer version, only: without the one to update. hold: Start is held back, more: as for hit
inline View look(const Values& v) {
    View o; auto L = [&](int l, int k) { return V_LIST + l * L_N + k; }; auto Q = [&](int q, int k) { return V_ASK + q * Q_N + k; };
    if (v.kind[V_OPT] != 'b' || v.kind[V_LIC] != 'b' || v.kind[V_NOTES] != 'b') return o;
    if (v.num(V_MX) && v.num(V_MY)) { o.mx = (float)v.v[V_MX]; o.my = (float)v.v[V_MY]; o.pointer = true; } if (v.num(V_THUMB)) o.thumb = 532.5f + (float)v.v[V_THUMB]; o.dx9 = v.is(V_DX9); o.dx11 = v.kind[V_DX9] == 'b' && !v.v[V_DX9];
    if (v.num(V_X) && v.num(V_Y) && v.num(V_SX) && v.num(V_SY)) { o.own = {(float)v.v[V_SX] / 100, (float)v.v[V_X], (float)v.v[V_SY] / 100, (float)v.v[V_Y]}; o.laid = o.own.plausible(); }
    const bool panel = v.is(V_OPT), terms = v.is(V_LIC); o.notes = v.is(V_NOTES) && !panel && !terms;
    for (int i = 0; i < CTLS; i++) o.on[i] = v.is(i * 2) && v.kind[i * 2 + 1] == 'b' && !v.v[i * 2 + 1] && (ctls[i].place == ALWAYS || (ctls[i].place == OPTIONS ? panel : terms));
    if (terms && panel) memset(o.on, 0, sizeof o.on); // two panels in one place: only while one fades out
    o.screen = terms && panel ? NONE : terms ? TERMS : panel ? PANEL : MAIN;
    if (panel && !terms) for (int l = 0; l < 4; l++) if (v.is(L(l, L_OPEN))) {
        o.screen = LIST; o.list = l; for (int k = L_X; k < L_N; k++) if (!v.num(L(l, k)) && k != L_R1) { o.screen = NONE; break; }
        if (o.screen == LIST) { auto n = [&](int k) { return v.v[L(l, k)]; }; o.rows = (int)n(L_ALL); o.shownRows = (int)n(L_ROWS); o.scroll = (int)n(L_SCROLL); o.picked = (int)n(L_SEL); o.pitch = v.num(L(l, L_R1)) ? (float)(n(L_R1) - n(L_R0)) : 18.8f;
            o.listX = panelX + (float)(n(L_X) + n(L_W) / 2); o.listY = panelY + (float)(n(L_Y) + n(L_R0));
            if (o.rows < 1 || o.rows > 500 || o.shownRows < 1 || o.scroll < 0 || o.pitch < 8 || o.pitch > 60 || o.listX < 0 || o.listX > W || o.listY < 0 || o.listY > H) o.screen = NONE; }
        break; }
    for (int q = 0; q < 4; q++) if (v.num(Q(q, Q_X))) { o.screen = QUESTION; o.ask = q; o.list = -1; o.yes = v.kind[Q(q, Q_YES)] == 'b' ? v.v[Q(q, Q_YES)] != 0 : -1; o.single = v.num(Q(q, Q_BUTTONS)) && v.v[Q(q, Q_BUTTONS)] < 2; break; }
    uint32_t h = 2166136261u; auto add = [&](int x) { h = (h ^ (uint32_t)x) * 16777619u; }; add(o.screen); add(o.ask); add(o.list); add(o.rows); add(o.single); if (o.screen != QUESTION) for (int i = 0; i < CTLS; i++) add(o.on[i]);
    o.sig = h; return o;
}
inline void withhold(View& v) { v.hold = true; v.on[C_START] = false; v.sig ^= 0x5A17C3; } // Start is held back for the files that are still missing: as if the launcher had no Start yet. Only what we make of its numbers is changed, nothing in the launcher

// ---------- what is done ----------
struct In { uint32_t now = 0; bool front = false, pad = false, mouse = false, panel = false /* ours is there */, news = false /* with a newer version in it */, asks = false /* the question about the last game instead */, only = false /* it is being installed by itself, or is: no button to update */, given = false /* the real pointer's place was the last the launcher was told: gx, gy in the window */; int more = 0; float gx = 0, gy = 0; uint16_t held = 0, pressed = 0; float lx = 0, ly = 0, ry = 0; };
struct Act { enum T { MOVE, PRESS, RELEASE, WHEEL } t; float x, y; int wheel; };
enum { H_CHOOSE = 1, H_BACK = 2, H_OPTIONS = 4, H_SCROLL = 8, H_NO = 16, H_ADJUST = 32, H_PICK = 64, H_QUIT = 128 };
struct Out { Act acts[6]; int n = 0; bool ours = false /* our button was pressed */, news = false /* the one to update was */, whats = false /* the one for what is new was */, autos = false /* "Update automatically" was */, page = false /* "Show news" was */, starts = false /* "Start by itself" was */, report = false /* "Report a problem" was */; int answer = 0 /* 1 yes, 2 not now, 3 never */, fetch = 0 /* 1 pause, 2 play now anyway, 3 fetch, 4 do not */; bool laid = false /* map is good enough to draw by */, able = false /* our button can be used */, asleep = false /* the mouse was used last */; bool show = false, refused = false /* it cannot be learned where things are */; Box frame = {}; int hints = 0; Map map; char note[280] = ""; /* acts and frame: places in the window */ void add(Act::T t, float x, float y, int w = 0) { if (n < 6) acts[n++] = {t, x, y, w}; } };
static const uint32_t SETTLE = 500, LOST = 400; // a new screen counts this long as not seen yet; a gap between two pictures as long as this one and presses of before are forgotten

// A press without the player, for the two below: move, look twice, down, look, up, away, each in a picture of its own. Without a controller the launcher's own numbers say where the button is, and nothing is pressed before the launcher has said that the pointer is there.
class Poke {
    int phase = 0; bool blind = false; // blind: nothing could be read while it was down, so nobody knows what is there now
public:
    enum Is { GOING, DONE, DROPPED, AWAY }; // DONE, DROPPED: let go on the button, or over a bare place; one picture later AWAY, and it is over
    void stop() { phase = 0; blind = false; } bool down() const { return phase >= 3; } // down: it has to be let go, whatever happens
    Is step(const View& v, int c, bool may, Out& o) { // may: it is still wanted, and the button is there
        const float x = floorf(ctls[c].at.cx()), y = floorf(ctls[c].at.cy()); auto act = [&](Act::T t, float ax, float ay) { o.add(t, roundf(v.own.x(ax)), roundf(v.own.y(ay))); }; if (!v.laid) blind = true; const bool there = may && !blind && v.laid && v.on[c] && v.pointer && fabsf(v.mx - x) <= 2 && fabsf(v.my - y) <= 2;
        if (phase == 4) { if (v.laid) act(Act::MOVE, nowhereX, nowhereY); stop(); return AWAY; }
        if (phase == 3) { if (!v.laid) return GOING; if (!there) act(Act::MOVE, nowhereX, nowhereY); act(Act::RELEASE, there ? x : nowhereX, there ? y : nowhereY); phase = 4; return there ? DONE : DROPPED; }
        if (!phase || !there) { act(Act::MOVE, x, y); phase = 1; } else if (phase == 1) phase = 2; else { act(Act::PRESS, x, y); phase = 3; } blind = false;
        return GOING;
    }
};
// Funcom's page with the news is open whenever the launcher starts. Unless the player wants to see it, it is closed once, by a press on the launcher's own button for it, which opens it again at any time. No other button can be meant.
class Tidy {
    int want = -1; Poke poke; bool wait = false; uint32_t until = 0;
public:
    void ask(bool show, uint32_t now, bool start) { if (poke.down()) return; poke.stop(); want = show; wait = start; until = now + 10000; } // start: the page may not be there yet
    bool step(const View& v, uint32_t now, bool down, Out& o) { // true: this picture was used, the controller waits. down: the player holds the mouse button
        if (want < 0) return false; const bool ready = v.laid && v.screen == MAIN && v.on[C_NOTES];
        if (!poke.down()) {
            if (due::reached(now, until)) { snprintf(o.note, sizeof o.note, "the page with the news stays as it is"); want = -1; poke.stop(); return false; }
            if (!ready || down || (wait && !v.notes)) { poke.stop(); if (!wait && v.screen != MAIN) want = -1; return false; }
            if (v.notes == (want == 1)) { want = -1; poke.stop(); return false; } }
        const Poke::Is is = poke.step(v, C_NOTES, ready, o); if (is == Poke::DONE || is == Poke::DROPPED) snprintf(o.note, sizeof o.note, is == Poke::DROPPED ? "the page with the news: the press was dropped" : want ? "the page with the news is opened" : "the page with the news is closed"); if (is == Poke::AWAY) want = -1;
        return true;
    }
};

// "Play now anyway": the press counts for Start as well, which is pressed for the player as soon as it is back. If that does not work within three seconds, Start is simply there.
class Play {
    Poke poke; bool want = false; uint32_t until = 0;
public:
    void ask(uint32_t now) { if (poke.down()) return; poke.stop(); want = true; until = due::in(now, 3000); }
    bool step(const View& v, uint32_t now, Out& o) { // true: this picture was used, the controller waits
        if (!want) return false; const bool may = v.laid && v.pointer && (v.screen == MAIN || v.screen == PANEL) && v.on[C_START];
        if (!poke.down()) { if (due::reached(now, until)) { want = false; poke.stop(); snprintf(o.note, sizeof o.note, "play now: the launcher does not follow, Start is there to be pressed"); return false; } if (!may) { poke.stop(); return false; } }
        const Poke::Is is = poke.step(v, C_START, may, o); if (is == Poke::DONE || is == Poke::DROPPED) snprintf(o.note, sizeof o.note, is == Poke::DONE ? "play now: Start is pressed" : "play now: the press was dropped"); if (is == Poke::AWAY) want = false; return true;
    }
};

// A click of the mouse on our panel: one click is one change, and what does not count has a reason for the log.
struct Beside { int n = 0; long x = 0, y = 0; bool look(long dx, long dy, bool scaled) { // of each click: how far the place in its message is from the pointer. True: clicks land beside (SWL-104). A hand that moves on leaves the pointer elsewhere, too, but never three times by the same. scaled: Windows gives the launcher other lines than the screen has, then one is enough
    auto apart = [](long a, long most) { return a > most || a < -most; }; if (!apart(dx, 8) && !apart(dy, 8)) { n = 0; return false; } n = n && !apart(dx - x, 4) && !apart(dy - y, 4) ? n + 1 : 1; x = dx; y = dy; return scaled || n >= 3; } };
class Click {
    bool mine = false, other = false, again = false; int on = 0, last = 0; float px = 0, py = 0; uint32_t at = 0; const char* no = 0;
public:
    struct End { int press = 0, lost = -1; const char* why = 0; }; // press: this one counts; lost: this one does not (0: beside all of them), and why
    bool ours() const { return mine; } bool theirs() const { return other; } // whose press is under way
    void down(bool in, int zone, float x, float y, bool second, uint32_t now, const char* closed) { // second: Windows calls it the second half of a double click; closed: why this one cannot be meant
        mine = in; other = !in; on = zone; px = x; py = y; no = closed; again = in && zone && zone == last && (now - at < SETTLE || (second && now - at < 2 * SETTLE)); if (again) at = now; }
    End up(int zone, float x, float y, uint32_t now) {
        End e; const bool was = mine; mine = other = false; if (!was) return e; const bool near_ = fabsf(x - px) <= 12 && fabsf(y - py) <= 12; // a hand moves a little, a touchpad more
        e.why = !on ? "beside the buttons" : no ? no : again ? "the second of a double click" : zone != on && !near_ ? "let go elsewhere" : 0; if (e.why) { e.lost = on; return e; } last = e.press = on; at = now; return e; }
    End gone() { End e; if (mine) { e.lost = on; e.why = "let go outside of the window"; } mine = other = false; return e; } // the pointer comes back without the button
};

// Shift, or L1 on the controller, held for two seconds: the game does not start by itself this time. Looked at from the start on by the controller's thread, also while the launcher stands still.
class Hold {
    bool was = false, done = false; uint32_t since = 0;
public:
    enum Is { NO, HELD, ENOUGH }; Is step(uint32_t now, bool down) { if (down && !was) since = now; was = down; if (down && now - since >= 2000) done = true; return done ? ENOUGH : down ? HELD : NO; } // once enough, it stays so
};
// "Start by itself" (AutoStart=1): Start is pressed once, after the panel has counted down for three seconds. Anything that is in the way, or anything the player does, begins the three seconds anew.
struct Ready { bool want = false, brief = false /* the last game ended within a minute */, seen = false /* the panel was in the last picture */, clear = false /* no update, no message box, not minimised, no game running */, touched = false /* the player presses something */; Hold::Is hold = Hold::NO; };
class Starter {
    Poke poke; bool counting = false, over = false, told = false; uint32_t since = 0, last = 0;
public:
    enum Is { OFF, WAITS, KEEP, COUNTS, STAYS, BRIEF }; Is is = OFF; int left = 0; // what the panel says. KEEP: it is being held, but not yet long enough; STAYS: held off; BRIEF: not again right after a game that ended at once
    bool step(const View& v, uint32_t now, const Ready& r, Out& o) { // true: this picture was used, the controller waits
        auto say = [&](const char* t) { snprintf(o.note, sizeof o.note, "start by itself: %s", t); }; const bool stood = due::since(now, last) > LOST; last = due::stamp(now);
        const bool may = r.want && !over && !r.brief && r.hold == Hold::NO && r.seen && r.clear && !r.touched && v.laid && v.pointer && v.screen == MAIN && v.on[C_START] && v.dx11;
        if (poke.down()) { const Poke::Is p = poke.step(v, C_START, may && !stood, o); if (p == Poke::DONE) say("Start is pressed"); if (p == Poke::DROPPED) say("the press was dropped"); if (p != Poke::GOING) over = true, is = OFF; return true; } // once in a run, whatever came of it
        if (!r.want || over) { counting = false; poke.stop(); is = OFF; return false; }
        if (r.hold == Hold::ENOUGH || r.brief) { counting = false; poke.stop(); is = r.hold == Hold::ENOUGH ? STAYS : BRIEF; if (!told) { told = true; say(is == STAYS ? "held off for this time" : "not now, the last game ended within a minute"); } return false; }
        if (!may || stood) { counting = false; poke.stop(); is = r.hold == Hold::HELD ? KEEP : WAITS; return false; }
        if (!counting) { counting = true; since = now; say("three seconds"); } const uint32_t t = now - since; is = COUNTS; left = t < 3000 ? 3 - (int)(t / 1000) : 0; if (t < 3000) return false;
        if (t > 13000) { over = true; poke.stop(); is = OFF; say("given up, the launcher does not follow"); return false; }
        poke.step(v, C_START, true, o); return true;
    }
};

class Brain {
    int choice = -1, saved = C_RES, mainChoice = C_START, phase = 0, target = -1, tries = 0, hover = 0, dir = 0, scrollTries = 0; bool armed = false, shown = true, moved = false, seen = false, scrolling = false;
    Screen was = NONE; uint32_t sig = 0, since = 0, last = 0, nextDir = 0, nextWheel = 0, goSig = 0, nextHover = 0; float gx = 0, gy = 0;
    Map map; bool known = false, sent = false, justSent = false; int spot = 0, pics = -1, failed = 0, missed = 0, strayed = 0; uint32_t again = 0; float got[3][2] = {}, sentX = 0, sentY = 0; // where things are in the window; the pointer's last place there that we gave
    static bool ourScreen(Screen s) { return s == MAIN || s == PANEL; }
    static bool reads(const View& v) { return (v.screen == MAIN && v.notes) || v.screen == TERMS; } // a page with a long text
    static bool rowSeen(const View& v, int i) { return i >= v.scroll && i < v.scroll + v.shownRows; }
    static bool can(const View& v, int c) { if (c == OURS || c == AUTO || c == OLDNEWS || c == STARTS || c == REPORT) return v.ours; if (c >= ASKYES && c <= ASKNEVER) return v.asks; if (c >= PAUSE && c <= DONT) return v.ours && v.more & (c <= PLAYNOW ? M_COVER : c == FETCH ? M_FETCH : M_DONT); if (c == NEWS || c == WHATS) return v.news && !(c == NEWS && v.only); if (c == YES) return v.screen == QUESTION; if (c == NO) return v.screen == QUESTION && !v.single; if (c >= ROW) return v.screen == LIST && c - ROW < v.rows; return c >= 0 && c < CTLS && v.on[c] && (v.screen == MAIN || v.screen == PANEL || v.screen == TERMS); }
    static Box box(const View& v, int c) {
        if (c == YES) { Box b = askYes; if (v.single) b.x1 = askNo.x1; return b; } if (c == NO) return askNo; if (c == OURS) return ourButton; if (c == NEWS) return newsButton; if (c == WHATS) return whatsButton; if (c == AUTO) return autoButton; if (c == OLDNEWS) return pageButton; if (c == STARTS) return startButton; if (c == REPORT) return reportButton; if (c >= ASKYES && c <= ASKNEVER) return askButtons[c - ASKYES]; if (c == PAUSE) return pauseButton; if (c == PLAYNOW) return playButton; if (c == FETCH) return newsButton; if (c == DONT) return whatsButton;
        if (c >= ROW) { float y = v.listY + (c - ROW - v.scroll) * v.pitch; return {v.listX - 101, y, v.listX + 101, y + v.pitch}; }
        return ctls[c].at;
    }
    int first(const View& v) const {
        switch (v.screen) {
        case QUESTION: return v.single ? YES : NO; // a question never begins on Yes
        case LIST: return ROW + (v.picked < 0 || v.picked >= v.rows ? 0 : v.picked);
        case TERMS: return -1; // the licence: nothing is chosen until the player chooses it
        case PANEL: return can(v, saved) ? saved : can(v, C_RES) ? C_RES : C_OPTIONS;
        case MAIN: return can(v, mainChoice) ? mainChoice : v.hold ? -1 /* so that a press of habit neither starts nor stops anything */ : can(v, C_START) ? C_START : can(v, C_OPTIONS) ? C_OPTIONS : can(v, C_QUIT) ? C_QUIT : -1;
        default: return -1; }
    }
public:
    static int line(int c) { return c == OURS || c == REPORT ? 0 : c == NEWS || c == WHATS || c == FETCH || c == DONT || (c >= ASKYES && c <= ASKNEVER) ? 1 : c == PAUSE || c == PLAYNOW ? 3 : 2; }
    static int next(const View& v, int from, int d) { // the nearest one that way; one straight ahead before one to the side
        Box a = box(v, from); float best = 1e9f; int found = -1; const bool side = d & (LEFT | RIGHT); const float sgn = d & (RIGHT | DOWN) ? 1.f : -1.f;
        for (int k = 0; k < CTLS + LASTOURS - OURS + 1; k++) { const int i = k < CTLS ? k : OURS + k - CTLS; if (i == from || !can(v, i)) continue; if (side && from >= OURS && i >= OURS && line(from) != line(i)) continue; /* ours are in four rows */ if (i == REPORT && from < OURS) continue; /* from the launcher's buttons down is always ours for the controls first */ Box b = box(v, i);
            float ahead = sgn * (side ? b.cx() - a.cx() : b.cy() - a.cy()); if (ahead < 5) continue;
            float gap = side ? fmaxf(0, fmaxf(b.y0 - a.y1, a.y0 - b.y1)) : fmaxf(0, fmaxf(b.x0 - a.x1, a.x0 - b.x1)), off = side ? fabsf(b.cy() - a.cy()) : fabsf(b.cx() - a.cx());
            if (side ? gap > 35 : ahead < 2 * gap) continue; // sideways means the same height, more or less
            float cost = ahead + gap * 4 + off * .15f; if (cost < best) { best = cost; found = i; } }
        return found;
    }
    int chosen() const { return choice; } bool placed() const { return known; }
    void did(uint32_t now) { since = now; armed = false; } // one of ours was pressed, also with the mouse: half a second before a button of the controller counts
    static const char* name(int hit) { static const int c[HITS] = {-1, OURS, NEWS, WHATS, AUTO, OLDNEWS, STARTS, REPORT, ASKYES, ASKNOT, ASKNEVER, PAUSE, PLAYNOW, FETCH, DONT}; return label(hit < 0 || hit >= HITS ? -1 : c[hit]); }
    static const char* label(int c) { return c == YES ? "yes" : c == NO ? "no" : c == OURS ? "our own button" : c == NEWS ? "the newer version" : c == WHATS ? "what is new" : c == AUTO ? "update automatically" : c == OLDNEWS ? "show news" : c == STARTS ? "start by itself" : c == REPORT ? "report a problem" : c == ASKYES ? "yes, a report" : c == ASKNOT ? "no report now" : c == ASKNEVER ? "never ask" : c == PAUSE ? "pause" : c == PLAYNOW ? "play now anyway" : c == FETCH ? "fetch now" : c == DONT ? "do not fetch" : c >= ROW ? "a line of a list" : c >= 0 && c < CTLS ? ctls[c].name : "nothing"; }
private:
    void go(const View& v, int c, float x, float y, Out& o) { phase = 1; tries = 0; target = c; goSig = v.sig; gx = x; gy = y; o.add(Act::MOVE, x, y); }
    void drop(Out& o, const char* why) { if (phase >= 3) { o.add(Act::MOVE, nowhereX, nowhereY); o.add(Act::RELEASE, nowhereX, nowhereY); } snprintf(o.note, sizeof o.note, "a press on %s was dropped: %s", label(target), why); phase = 0; armed = false; hover = 2; }
    bool there(const View& v) const { return fabsf(v.mx - gx) <= 2 && fabsf(v.my - gy) <= 2 && (v.screen != QUESTION || v.single || v.yes == (target == YES)); } // Flash decides between yes and no by where the pointer was one move ago, so it is asked, not assumed
    void apart(const View& v, char* w, size_t n) const { if (v.pointer) snprintf(w, n, "the launcher did not follow, the pointer was sent to %.1f, %.1f (in the window %.0f, %.0f) and is at %.1f, %.1f", map.backX(sentX), map.backY(sentY), sentX, sentY, v.mx, v.my); else snprintf(w, n, "the launcher does not say where the pointer is"); }
    // The pointer is moved to two places in the window, and what the launcher says about it gives the map; a third place has to fit. Nothing is pressed, chosen or drawn before.
    void learn(const View& v, const In& in, bool gap, Out& o) {
        armed = false; dir = 0; if (!in.front || !in.pad || !v.screen || in.mouse || gap) { spot = 0; pics = -1; return; }
        if (!shown) { if (!(in.pressed || in.held || fabsf(in.lx) > .6f || fabsf(in.ly) > .6f || fabsf(in.ry) > .6f)) return; shown = true; } // the mouse was used last: it is left alone until the controller is
        if (!due::at(in.now, again)) return;
        auto go = [&] { pics = 0; o.add(Act::MOVE, spots[spot][0], spots[spot][1]); }; if (pics < 0) { spot = 0; return go(); } if (++pics < 2) return; // the next picture may still be one of before
        got[spot][0] = v.pointer ? v.mx : NAN; got[spot][1] = v.pointer ? v.my : NAN; if (++spot < 3) return go();
        spot = 0; pics = -1; Map m; const float dx = got[1][0] - got[0][0], dy = got[1][1] - got[0][1]; bool ok = fabsf(dx) > 1 && fabsf(dy) > 1;
        if (ok) { m.sx = (spots[1][0] - spots[0][0]) / dx; m.sy = (spots[1][1] - spots[0][1]) / dy; m.tx = spots[0][0] - m.sx * got[0][0]; m.ty = spots[0][1] - m.sy * got[0][1]; ok = m.plausible() && fabsf(m.x(got[2][0]) - spots[2][0]) <= 1 && fabsf(m.y(got[2][1]) - spots[2][1]) <= 1; }
        if (ok) { map = m; known = true; sent = justSent = false; failed = missed = 0; hover = 2; snprintf(o.note, sizeof o.note, "where things are: window x = %.4f x %+.1f, y = %.4f y %+.1f", m.sx, m.tx, m.sy, m.ty); return; }
        again = in.now + 500; failed++; if (failed == 1 || failed == 20) snprintf(o.note, sizeof o.note, "where things are cannot be told: the pointer at %.0f, %.0f / %.0f, %.0f / %.0f, %.0f in the window is at %.1f, %.1f / %.1f, %.1f / %.1f, %.1f for the launcher; %s", spots[0][0], spots[0][1], spots[1][0], spots[1][1], spots[2][0], spots[2][1], got[0][0], got[0][1], got[1][0], got[1][1], got[2][0], got[2][1], failed == 1 ? "trying again" : "nothing is done here"); o.refused = failed >= 20;
    }
    void press(const View& v, Out& o) { // move, look, down, look, up: every step a picture of its own, and each looks again
        if (v.sig != goSig || !v.screen) return drop(o, "the screen changed");
        if (!there(v)) { if (++tries > 20) { char w[160]; if (fabsf(v.mx - gx) <= 2 && fabsf(v.my - gy) <= 2) snprintf(w, sizeof w, "the other answer stayed marked"); else apart(v, w, sizeof w); return drop(o, w); } o.add(Act::MOVE, gx, gy); return; }
        switch (phase) { case 1: phase = 2; break; case 2: o.add(Act::PRESS, gx, gy); phase = 3; break; case 3: phase = 4; break;
        default: o.add(Act::RELEASE, gx, gy); phase = 0; armed = target == C_SLIDER; snprintf(o.note, sizeof o.note, "pressed: %s", label(target)); }
    }
public:
    void step(View v, const In& in, Out& o) {
        // The mouse alone is enough to be sure of the launcher's own numbers: is its pointer where they say, at the place it was told last?
        const bool agrees = in.given && v.pointer && fabsf(v.mx - (known ? map : v.own).backX(in.gx)) <= 1.5f && fabsf(v.my - (known ? map : v.own).backY(in.gy)) <= 1.5f;
        if (!known && (!in.pad || !shown) && v.laid && agrees && in.gx > 150 && in.gy > 150) { /* near the corner every scale would do */ map = v.own; known = true; sent = justSent = false; failed = missed = strayed = 0; hover = 2; armed = false; snprintf(o.note, sizeof o.note, "where things are, by the mouse: window x = %.4f x %+.1f, y = %.4f y %+.1f", map.sx, map.tx, map.sy, map.ty); }
        else if (known && in.given && v.screen && !phase) { if (agrees) strayed = 0; else if (++strayed >= 30) { strayed = 0; known = false; spot = 0; pics = -1; } }
        v.ours = known && in.panel && ourScreen(v.screen); v.asks = v.ours && in.asks; v.news = v.ours && in.news && !in.asks; v.only = in.only; v.more = in.more; steps(v, in, o); o.able = in.panel; /* the mouse needs no more than what it sees: neither the launcher's page nor what its Flash says of the pointer */ o.asleep = !shown; if (known) o.map = map, o.laid = true; else if (v.laid) o.map = v.own, o.laid = true;
    }
private:
    void steps(const View& v, const In& in, Out& o) {
        const bool gap = seen && in.now - last > LOST; last = in.now; seen = true; if (in.mouse) sent = false;
        if (!known) { if (in.mouse) shown = false; return learn(v, in, gap, o); } // the one step that speaks of places in the window itself
        bool lost = false; if (sent && v.screen && in.front && in.pad && !gap) { // is the pointer where it was sent? If not five times running, the map is no longer right
            if (v.pointer && fabsf(map.x(v.mx) - sentX) <= 2 && fabsf(map.y(v.my) - sentY) <= 2) missed = 0; else if (justSent) lost = ++missed >= 5; }
        justSent = false; if (!lost) decide(v, in, gap, o); else { char w[200]; apart(v, w, sizeof w); if (phase) drop(o, w); else snprintf(o.note, sizeof o.note, "%s", w); known = false; spot = 0; pics = -1; }
        o.map = map; o.frame = map.box(o.frame); for (int i = 0; i < o.n; i++) { Act& a = o.acts[i]; a.x = roundf(map.x(a.x)); a.y = roundf(map.y(a.y)); if (a.t == Act::MOVE) { sent = justSent = true; sentX = a.x; sentY = a.y; } }
    }
private:
    void decide(const View& v, const In& in, bool gap, Out& o) {
        if (!in.front || !in.pad || in.mouse || gap) { if (phase) drop(o, !in.front ? "another window came in front" : !in.pad ? "the controller went away" : in.mouse ? "the mouse was used" : "the launcher stood still"); armed = false; dir = 0; }
        if (in.mouse) shown = false;
        if (v.sig != sig || v.screen != was) { // something came, went or changed: what is pressed now was meant for what was there before
            sig = v.sig; since = in.now; if (!phase) armed = false;
            if (v.screen != was || !can(v, choice)) { const Screen old = was; was = v.screen; if (old == MAIN) mainChoice = choice >= 0 ? choice : mainChoice; if (v.screen == LIST) saved = lists[v.list]; choice = first(v); if (old == NONE && v.screen == MAIN) moved = false; }
            hover = 2; scrollTries = 0; }
        if (v.ours && choice >= ASKYES && choice <= ASKNEVER && !can(v, choice)) { choice = OURS; hover = 2; } // answered, and gone
        if (v.screen == MAIN && !moved && choice != C_START && can(v, C_START)) { choice = C_START; hover = 2; } // it has come while the player has not chosen anything
        if (!in.front || !in.pad || !v.screen) return;
        if (phase) press(v, o); else control(v, in, o);
        if (!phase && v.screen == LIST && choice >= ROW && !rowSeen(v, choice - ROW)) { // a long list
            if (scrollTries > 60) { choice = ROW + v.scroll; scrollTries = 0; } else if (due::at(in.now, nextWheel)) { nextWheel = in.now + 60; scrollTries++; float y = v.listY + v.pitch * v.shownRows / 2; o.add(Act::MOVE, v.listX, y); o.add(Act::WHEEL, v.listX, y, choice - ROW < v.scroll ? 120 : -120); }
        } else if (!phase && shown && !scrolling && choice >= 0) { // the launcher's own look of a button under the mouse
            float x, y; aim(v, choice, &x, &y); const bool off = fabsf(v.mx - x) > 2 || fabsf(v.my - y) > 2 || (choice == YES && !v.yes) || (choice == NO && v.yes == 1);
            if (hover > 0) { hover--; o.add(Act::MOVE, x, y); } else if (off && due::at(in.now, nextHover)) { nextHover = in.now + 200; o.add(Act::MOVE, x, y); } }
        o.show = shown && can(v, choice) && (choice < ROW || rowSeen(v, choice - ROW)); if (o.show) o.frame = box(v, choice);
        const bool panel = v.screen == PANEL; if (!shown) return;
        o.hints = (o.show ? H_CHOOSE : 0) | (v.screen == LIST || (panel && v.on[C_OPTIONS]) ? H_BACK : 0) | (v.screen == QUESTION && !v.single ? H_NO : 0) | (v.screen == MAIN && v.on[C_OPTIONS] ? H_OPTIONS : 0) | (reads(v) ? H_SCROLL : 0) | (choice < 0 && (v.screen == TERMS || v.hold) ? H_PICK : 0) | ((v.screen == MAIN || v.screen == TERMS) && v.on[C_QUIT] ? H_QUIT : 0);
        if (choice == C_SLIDER) o.hints = (o.hints & ~H_CHOOSE) | H_ADJUST;
    }
    static void aim(const View& v, int c, float* x, float* y) { Box b = box(v, c); if (c >= OURS && c <= LASTOURS) { *x = nowhereX; *y = nowhereY; return; } /* nothing of the launcher's is under it */ *x = floorf(c == C_SLIDER && v.thumb > 0 ? v.thumb : b.cx()); *y = floorf(b.cy()); }
    void control(const View& v, const In& in, Out& o) {
        if (!(in.held & (PRESSES | UP | DOWN | LEFT | RIGHT)) && fabsf(in.lx) < .4f && fabsf(in.ly) < .4f) armed = true; // whatever was held when we came here has been let go
        // direction, with the repeat of a held key
        int d = in.held & UP ? UP : in.held & DOWN ? DOWN : in.held & LEFT ? LEFT : in.held & RIGHT ? RIGHT : 0; const float ax = fabsf(in.lx), ay = fabsf(in.ly), need = dir ? .4f : .6f;
        if (!d && (ax > need || ay > need)) d = ax > ay ? (in.lx > 0 ? RIGHT : LEFT) : in.ly > 0 ? UP : DOWN;
        if (!d) d = in.pressed & UP ? UP : in.pressed & DOWN ? DOWN : in.pressed & LEFT ? LEFT : in.pressed & RIGHT ? RIGHT : 0; // a tap between two pictures
        bool step = false; if (d != dir) { step = d; nextDir = in.now + 400; } else if (d && due::reached(in.now, nextDir)) { step = true; nextDir = in.now + 110; } dir = d;
        const bool settled = in.now - since >= SETTLE;
        if (step && armed) { hover = 2; scrollTries = 0;
            if (!shown) { shown = true; return; } // first show where it is
            moved = true;
            if (choice < 0) { if (v.screen == TERMS) choice = d == LEFT && can(v, C_ACCEPT) ? C_ACCEPT : can(v, C_DECLINE) ? C_DECLINE : -1; else choice = v.hold && can(v, PLAYNOW) ? PLAYNOW : first(v); }
            else if (v.screen == QUESTION) { if (!v.single && d & (LEFT | RIGHT)) choice = d == LEFT ? YES : NO; }
            else if (v.screen == LIST) { int i = choice - ROW + (d == DOWN ? 1 : d == UP ? -1 : 0); if (i >= 0 && i < v.rows) choice = ROW + i; }
            else if (choice == C_SLIDER && d & (LEFT | RIGHT)) { if (v.thumb > 0 && settled) { float x = v.thumb + (d == RIGHT ? 12 : -12); go(v, C_SLIDER, floorf(x < 526 ? 526 : x > 718 ? 718 : x), 341, o); } }
            else if (int n = next(v, choice, d); n >= 0) choice = n;
            if (v.screen == PANEL) saved = choice;
            return; }
        // the text of the news and of the licence
        const bool text = reads(v); if (text && armed && fabsf(in.ry) > .35f) { shown = true; if (due::at(in.now, nextWheel)) { nextWheel = in.now + (uint32_t)(150 - 100 * fabsf(in.ry)); o.add(Act::MOVE, notesText.cx(), 250); o.add(Act::WHEEL, notesText.cx(), 250, in.ry > 0 ? 120 : -120); } scrolling = true; } else if (scrolling) { scrolling = false; hover = 2; }
        const uint16_t p = in.pressed & PRESSES; if (!p || !armed) return;
        if (!shown) { shown = true; hover = 2; armed = false; return; } // after the mouse was used the first press only shows what is chosen
        if (!settled) { armed = false; return; }                        // meant for what was here before
        int c = -1;
        if (p & A) c = choice != C_SLIDER ? choice : -1; else if (p & B) c = v.screen == QUESTION ? (v.single ? -1 : NO) : v.screen == LIST ? lists[v.list] : v.screen == PANEL ? C_OPTIONS : v.screen == MAIN || v.screen == TERMS ? C_QUIT : -1; else c = v.screen == MAIN || v.screen == PANEL ? C_OPTIONS : -1;
        if (c < 0) return;
        if (c >= OURS && c <= LASTOURS) { if (!can(v, c)) return; if (c >= PAUSE) o.fetch = c - PAUSE + 1; else if (c >= ASKYES) o.answer = c - ASKYES + 1; else (c == OURS ? o.ours : c == NEWS ? o.news : c == WHATS ? o.whats : c == AUTO ? o.autos : c == OLDNEWS ? o.page : c == REPORT ? o.report : o.starts) = true; did(in.now); snprintf(o.note, sizeof o.note, "pressed: %s", label(c)); return; }
        if (c >= ROW && !rowSeen(v, c - ROW)) return;
        if (!(v.screen == LIST && c == lists[v.list]) && !can(v, c)) return; // the head of an open list closes it
        float x, y; aim(v, c, &x, &y); go(v, c, x, y, o);
    }
};
}
