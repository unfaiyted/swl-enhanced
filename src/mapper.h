// Button mapping: config parsing, layers, tap/hold. No Windows calls, so it can be unit-tested natively.
#pragma once
#include "gamekeys.h"
#include "due.h"
#include <initializer_list>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>

namespace pad {
enum { BACK = 5, L3 = 6, R3 = 7, TOUCH = 11, LB = 8, RB = 9, LT = 16, RT = 17, NBTN = 18, MAXLAYER = 16 };
enum { WHEELUP = 0x100, WHEELDOWN, OVERLAY, NONE, MENU, BAGS, MAINMENU, QUESTS, TRACKER, TELEPORT, GEAR, SKILLS, RECALL, TARGETPREV, TARGETNEXT, TARGETBACK, TARGETMENU, PARTYPREV, PARTYNEXT, FOCUS, CHAT, WRITE, MAPWINDOW, PETS, FOLLOW, PLAYERPREV, PLAYERNEXT, PAGE1, PAGE2, PAGE3, PAGE4, CMDMARK, CMDPERF, CMDCOST, CMDSPRINT, CMDFOLLOW, DODGE, ABILITY1, ABILITY2, ABILITY3, ABILITY4, ABILITY5, ABILITY6, NOKEY, COMMANDS = 0x10000, TAG = 0x20000000, ITEM = 0x40000000 }; // ITEM + id: use that bag item, TAG + id: that mount, pet or emote // pseudo keys, above the real virtual-key range. DODGE: whatever the game's key for it is. ABILITY1 to ABILITY6 and NOKEY are never in the file: something the game has no key for, see GameKeys::real. COMMANDS + Bind::as: a command of the game, whatever its key is, see names.h
static const char* const kBtn[NBTN] = {"DpadUp","DpadDown","DpadLeft","DpadRight","Start","Back","L3","R3",
                                       "LB","RB","PS","Touch","A","B","X","Y","LT","RT"};
struct Bind { int vk; bool shift, ctrl, alt; unsigned char as; }; // as: 0, or this key stands for a command of the game, see names.h
struct Pause { // a command of ours on a slot: a press that comes too soon after the last one that counted does nothing. The same times are in SwlPadAction.PAUSE, which draws them
    enum { SPRINT = 3, FOLLOWS, MANY }; // FOLLOWS: both slots that begin to follow
    uint32_t at[MANY] = {}; bool was[MANY] = {}; bool may(int which, uint32_t now, bool off = false) { static const uint32_t ms[MANY] = {3000, 10000, 5000, 2000, 2000}; if (!off && was[which] && now - at[which] < ms[which]) return false; /* off: what switches something off never waits */ was[which] = true; at[which] = now; return true; }
};
struct Asleep { // buttons that were held when the controller, or the game, came back: each does nothing until it has been let go of. One that hangs, a worn trigger for instance, holds up none of the others
    uint32_t held = 0; void all() { held = ~0u; } uint32_t pass(uint32_t down, bool knows = true) { if (!knows) all(); else held &= down; return down & ~held; } // knows: false while the controller has not said anything yet, or has fallen silent. What it says first is not new
};
struct Layer { uint32_t mask; Bind tap[NBTN], hold[NBTN]; char name[40]; };
// A thumb never pushes exactly sideways, and without this the little that goes up or down with it tilts the view slowly. What the smaller direction has must be more than this share of the larger one; from there on it grows from 0, so nothing jumps.
inline void straighten(float& x, float& y, float share) {
    float a = x < 0 ? -x : x, b = y < 0 ? -y : y; if (share <= 0 || a == b) return; float& small = a < b ? x : y; float most = a < b ? b : a, least = a < b ? a : b;
    float rest = (least - share * most) / (1 - share); small = rest <= 0 ? 0 : small < 0 ? -rest : rest;
}
enum { SHAPES = 1, LETTERS = 2, DECK = 3 }; // which buttons the UI draws: PlayStation or Xbox. DECK, only as a setting: the letters, and a Steam Deck in the picture of the controller
inline int pictures(int wanted, int pad) { return wanted == SHAPES || wanted == LETTERS ? wanted : wanted == DECK ? LETTERS : pad == LETTERS ? LETTERS : SHAPES; } // wanted: the setting; pad: what is connected, or was the last time, 0 if there was none yet
enum { CONTROLLER = 0, DESK = 1, NATIVE = 2 }; // Mode in [Settings]: who the mod is for, see docs/native.md. DESK: mouse and keyboard with our hotbars (docs/styles.md), only while HotbarTrial=1; without that it is NATIVE. NATIVE with HotbarTrial=1 and [Style1] Extra=1: extra hotbars of ours beside the game's own bar, see Config::hotbars
inline int lower(int c) { return c >= 'A' && c <= 'Z' ? c + 32 : c; }
struct Desk { // [Style1], and [Style2] for the extra hotbars, which so have their own things in them: A1 to E12 what is in the slots of the five hotbars, OnA to OnE which are there, KeysA to KeysE the keys of a whole one, CountA to CountE how many slots it has, KeyA1 to KeyE12 another key for one slot. The rest of the section is the UI's
    enum { BARS = 5, WIDE = 12, SLOTS = BARS * WIDE, NOKEYS = 0, PLAIN, SHIFTED, CTRLED, ALTED }; Bind key[SLOTS], act[SLOTS]; int on[BARS], keys[BARS], count[BARS], freeClicks, clickWay, tabKey, clickTarget, keepTarget, noAttack, viewButton, classic, classicTurn, classicDrop, classicTap, classicCast, classicClick, extra, button[2]; bool instead; Bind move[GAMEKEYS]; // instead: these stand in for the game's bar, whose keys then rest. button: LeftClick and RightClick, 1: a click attacks nobody, -1: nothing in the file. move: another key for something of the game whose own key a slot has. extra: only of [Style1]; count: how many slots of a hotbar are there, 1 to 12. keepTarget to viewButton: -1 while nothing is in the file. freeClicks and clickWay are the names of the first trial for the last two
    bool turns() const { return classic ? false : viewButton < 0 ? freeClicks && clickWay != 2 : viewButton != 0; } // ViewButton: the pointer is always there, the right button turns the view, and the game hears no click
    bool quiet(int b) const { return !classic && !turns() && (button[b] >= 0 ? button[b] != 0 : noAttack < 0 ? freeClicks && clickWay == 2 : noAttack != 0); } // a click with that button only talks and opens. NoAttack is the older name, for both
    // classic: ClassicMouse, as in The Secret World (classic.h), which then has the mouse to itself; Turn: A and D turn, Drop: a click on nothing lets the target go, Tap: a right click talks and opens, Cast: abilities without the reticle
    int keeps() const { return keepTarget < 0 ? tabKey || clickTarget ? 1 : 0 : keepTarget > 2 ? 0 : keepTarget; } // KeepTarget: without it the reticle takes away within half a second whom Tab or a click has chosen
    Bind keyOf(int i) const { // 1 to 0, - and = in a row on the keyboard
        static const int row[WIDE] = {'1','2','3','4','5','6','7','8','9','0',0xBD,0xBB}; if (key[i].vk) return key[i]; int k = keys[i / WIDE]; Bind b = {}; if (k <= NOKEYS || k > ALTED) return b; b.vk = row[i % WIDE]; b.shift = k == SHIFTED; b.ctrl = k == CTRLED; b.alt = k == ALTED; return b; }
};
inline int deskBar(const char* s, const char* word) { size_t n = strlen(word); for (size_t i = 0; i < n; i++) if (lower(s[i]) != lower(word[i])) return -1; int r = lower(s[n]) - 'a'; return r >= 0 && r < Desk::BARS && !s[n + 1] ? r : -1; } // "OnC" with "On" is 2
inline int deskSlot(const char* s, bool* key) { // "B3" is 14, "KeyB3" too, with key set; -1: neither
    *key = lower(s[0]) == 'k' && lower(s[1]) == 'e' && lower(s[2]) == 'y'; if (*key) s += 3; int r = lower(s[0]) - 'a', n = 0; if (r < 0 || r >= Desk::BARS || s[1] < '1' || s[1] > '9') return -1;
    n = s[1] - '0'; if (s[2]) { if (s[2] < '0' || s[2] > '9' || s[3]) return -1; n = n * 10 + s[2] - '0'; } return n <= Desk::WIDE ? r * Desk::WIDE + n - 1 : -1; }
struct Config {
    int commands; /* DirectCommands: actions are given to the game without a key, order.h */ int mode, trial, pickUp; Desk desk, beside; // desk: the hotbars in use; beside: what [Style2] says, until parseConfig has put it into desk
    bool hotbars() const { return mode == DESK || (mode == NATIVE && desk.extra); } // are there any of ours for mouse and keyboard?
    Layer layer[MAXLAYER]; int layers; uint32_t layerKeys; // layer[0] is [Buttons]
    int cursorLayer;                                  // [Cursor], looked at before [Buttons] while the game shows a pointer
    bool fetchInGame; /* ahead.h */ Layer front; int frontEnd, loginClip;                        // [FrontEnd], the only one in use before the world, see front.h. loginClip: see early.h
    Bind page[3][2][NBTN]; int barPages, dodgeTwice; bool pageKey;   // dodgeTwice: R1's own key needs two taps, so one that was meant for a page never dodges.
   // [HoldLT2] to [HoldRT4]: the hotbar's pages 2 to 4. barPages: R1 + Triangle, Circle, Cross, Square (clockwise) changes the page; pageKey: R1 is a layer for that reason alone
    int tabLayer, tabTarget;                          // [TabTarget], looked at before [Buttons] (after [Cursor]) while that way of targeting is on
    float moveDz, lookDz, lookX, lookY, curve, straight; float ptrSpeed; int source, trig, invertX, invertY, pointer, overlay, holdMs, tapMs, wheelMs, zoomStick, autoRun, autoReload, notices, sweep, zoomOut, freeCam, keepTarget, ourLoot, directChat, freeMouse, ignoreMouse, showMouse, evenCam, keepTilt, camFollow, pictures; // pictures: 0 by the controller, SHAPES, LETTERS, DECK; keepTilt: nothing but the player tilts the camera; evenCam: the right stick turns the camera once a frame, for just the time that has gone by; freeMouse: the real mouse does not turn the camera while a controller plays; ignoreMouse: nor do its buttons and wheel do anything; showMouse: an arrow while it moves; zoomStick: L1 + right stick; zoomOut: the furthest the camera goes, in percent of the game's limit
};
typedef void (*LogFn)(const char*, ...);

inline bool ieq(const char* a, const char* b) { while (*a && lower(*a) == lower(*b)) a++, b++; return lower(*a) == lower(*b); }
inline int button(const char* s) { for (int i = 0; i < NBTN; i++) if (kBtn[i] && ieq(s, kBtn[i])) return i; return -1; }

inline bool slot(int b) { return b < 4 || (b >= 12 && b < 16); } // has a place on the hotbar: D-pad and the four shapes

inline int vkFromName(const char* s) {
    static const struct { const char* n; int v; } t[] = {
        {"SPACE",0x20},{"SHIFT",0xA0},{"CTRL",0xA2},{"ALT",0xA4},{"TAB",0x09},{"ESC",0x1B},{"ENTER",0x0D},{"BACKSPACE",0x08},
        {"UP",0x26},{"DOWN",0x28},{"LEFT",0x25},{"RIGHT",0x27},{"PGUP",0x21},{"PGDN",0x22},{"END",0x23},{"HOME",0x24},
        {"INSERT",0x2D},{"DELETE",0x2E},{"CAPSLOCK",0x14},{"SCROLLLOCK",0x91},{"PAUSE",0x13},
        {"MOUSE1",1},{"MOUSE2",2},{"MOUSE3",4},{"MOUSE4",5},{"MOUSE5",6},{"WHEELUP",WHEELUP},{"WHEELDOWN",WHEELDOWN},
        {"SEMICOLON",0xBA},{"EQUALS",0xBB},{"COMMA",0xBC},{"MINUS",0xBD},{"PERIOD",0xBE},{"SLASH",0xBF},{"GRAVE",0xC0},
        {"LBRACKET",0xDB},{"BACKSLASH",0xDC},{"RBRACKET",0xDD},{"QUOTE",0xDE},{"OEM102",0xE2}, // the key beside the left Shift on many European keyboards
        {"=",0xBB},{",",0xBC},{"-",0xBD},{".",0xBE},{"/",0xBF},{"`",0xC0},{"[",0xDB},{"\\",0xDC},{"]",0xDD},{"'",0xDE},
        {"NUMADD",0x6B},{"NUMSUB",0x6D},{"NUMMUL",0x6A},{"NUMDIV",0x6F},{"NUMDOT",0x6E},{"NUMLOCK",0x90},
        {"OVERLAY",OVERLAY},{"NONE",NONE},{"MENU",MENU},{"BAGS",BAGS},{"MAINMENU",MAINMENU},{"QUESTS",QUESTS},{"TRACKER",TRACKER},{"TELEPORT",TELEPORT},{"GEAR",GEAR},{"SKILLS",SKILLS},{"RECALL",RECALL},{"CHAT",CHAT},{"WRITE",WRITE},{"MAPWINDOW",MAPWINDOW},{"PETS",PETS},{"FOLLOW",FOLLOW},{"PLAYERPREV",PLAYERPREV},{"PLAYERNEXT",PLAYERNEXT},{"PAGE1",PAGE1},{"PAGE2",PAGE2},{"PAGE3",PAGE3},{"PAGE4",PAGE4},{"CMDMARK",CMDMARK},{"CMDPERF",CMDPERF},{"CMDCOST",CMDCOST}, /* our own chat commands on a slot */ {"CMDSPRINT",CMDSPRINT},{"CMDFOLLOW",CMDFOLLOW}, /* sprint by itself, follow: on and off */ {"DODGE",DODGE},{"TARGETPREV",TARGETPREV},{"TARGETNEXT",TARGETNEXT},{"TARGETBACK",TARGETBACK},{"TARGETMENU",TARGETMENU},{"PARTYPREV",PARTYPREV},{"PARTYNEXT",PARTYNEXT},{"FOCUS",FOCUS}};
    for (auto& e : t) if (ieq(s, e.n)) return e.v;
    char* end; long n;
    if (lower(s[0]) == 'f' && s[1]) { n = strtol(s + 1, &end, 10); if (!*end && n >= 1 && n <= 24) return 0x70 + (int)n - 1; }
    if (strlen(s) == 4 && lower(s[0]) == 'n' && lower(s[1]) == 'u' && lower(s[2]) == 'm' && s[3] >= '0' && s[3] <= '9') return 0x60 + s[3] - '0';
    if (strlen(s) > 4 && strlen(s) < 14 && lower(s[0]) == 'i' && lower(s[1]) == 't' && lower(s[2]) == 'e' && lower(s[3]) == 'm') { n = strtol(s + 4, &end, 10); return !*end && n > 0 && n < ITEM ? ITEM + (int)n : 0; }
    if (strlen(s) > 3 && strlen(s) < 12 && lower(s[0]) == 't' && lower(s[1]) == 'a' && lower(s[2]) == 'g') { n = strtol(s + 3, &end, 10); return !*end && n > 0 && n < 0x10000000 ? TAG + (int)n : 0; }
    if (s[0] == '0' && lower(s[1]) == 'x') { n = strtol(s + 2, &end, 16); if (!*end && n > 0 && n < 255) return (int)n; }
    if (s[0] && !s[1]) { int c = lower(s[0]); if (c >= 'a' && c <= 'z') return c - 32; if (c >= '0' && c <= '9') return c; }
    return 0;
}
inline bool parseBind(const char* in, Bind* out) {
    for (auto& w : kWords) if (ieq(in, w.word)) { const int i = gameKey(w.id); parseBind(kGame[i].key, out); out->as = (unsigned char)(NAMED | (i + 1)); return true; }
    Bind b = {}; char s[64]; snprintf(s, sizeof s, "%s", in); char* key = s;
    for (char* p; (p = strchr(key, '+')) && p[1]; key = p + 1) {
        *p = 0;
        if (ieq(key, "SHIFT")) b.shift = true; else if (ieq(key, "CTRL")) b.ctrl = true; else if (ieq(key, "ALT")) b.alt = true;
        else return false;
    }
    b.vk = vkFromName(key); *out = b; return b.vk != 0;
}
inline const char* vkName(int vk) { // the name in swlpad.ini of a key of the keyboard or a button of the mouse, "" if it has none
    static const char* const N[] = {"SPACE","SHIFT","CTRL","ALT","TAB","ESC","ENTER","BACKSPACE","UP","DOWN","LEFT","RIGHT","PGUP","PGDN","END","HOME","INSERT","DELETE","CAPSLOCK","SCROLLLOCK","PAUSE","MOUSE1","MOUSE2","MOUSE3","MOUSE4","MOUSE5","SEMICOLON","EQUALS","COMMA","MINUS","PERIOD","SLASH","GRAVE","LBRACKET","BACKSLASH","RBRACKET","QUOTE","OEM102","NUMADD","NUMSUB","NUMMUL","NUMDIV","NUMDOT","NUMLOCK",
        "F1","F2","F3","F4","F5","F6","F7","F8","F9","F10","F11","F12","F13","F14","F15","F16","F17","F18","F19","F20","F21","F22","F23","F24","NUM0","NUM1","NUM2","NUM3","NUM4","NUM5","NUM6","NUM7","NUM8","NUM9","A","B","C","D","E","F","G","H","I","J","K","L","M","N","O","P","Q","R","S","T","U","V","W","X","Y","Z","0","1","2","3","4","5","6","7","8","9"};
    if (vk > 0 && vk < 256) for (auto n : N) if (vkFromName(n) == vk) return n; return ""; }
inline void bindName(const Bind& b, char* o, size_t cap) { const char* n = vkName(b.vk); snprintf(o, cap, "%s%s%s%s", *n && b.ctrl ? "CTRL+" : "", *n && b.shift ? "SHIFT+" : "", *n && b.alt ? "ALT+" : "", n); }
inline char* trim(char* s) {
    while (*s == ' ' || *s == '\t') s++;
    char* e = s + strlen(s); while (e > s && strchr(" \t\r\n", e[-1])) *--e = 0; return s;
}
// Mode=2, and Mode=1 as well: whatever of ours changes the game's controls is off, whatever else the file says. Notices, the clean-up of the UI's memory (sweep) and the addons stay.
inline void onlyNative(Config* c) {
    c->frontEnd = c->loginClip = c->pointer = c->freeCam = c->keepTarget = c->tabTarget = c->ourLoot = c->directChat = c->freeMouse = c->ignoreMouse = c->showMouse = c->evenCam = c->keepTilt = c->overlay = c->zoomStick = c->autoRun = c->autoReload = 0; c->zoomOut = 100;
}
// Parses ini text (modified in place). Bad lines are logged and skipped, never fatal.
inline void parseConfig(char* text, Config* c, LogFn log) {
    memset(c, 0, sizeof *c); c->layers = 1; snprintf(c->layer[0].name, sizeof c->layer[0].name, "Buttons");
    c->moveDz = .30f; c->lookDz = .15f; c->lookX = 1100; c->lookY = 750; c->curve = 1.8f; c->straight = .15f; c->trig = 60; c->overlay = 0;
    c->frontEnd = 1; c->loginClip = 2; c->fetchInGame = false; for (auto& d : {"A=MOUSE1", "X=MOUSE2", "B=ESC", "Start=ESC", "DpadUp=UP", "DpadDown=DOWN", "DpadLeft=LEFT", "DpadRight=RIGHT", "RB=TAB", "LT=WHEELDOWN", "RT=WHEELUP"}) { // never ENTER: it would confirm the deletion of a character
        char k[16]; snprintf(k, sizeof k, "%s", d); char* v = strchr(k, '='); *v++ = 0; parseBind(v, &c->front.tap[button(k)]); }
    c->pointer = c->freeMouse = c->ignoreMouse = c->showMouse = c->evenCam = c->keepTilt = 1; c->ptrSpeed = 900; c->holdMs = 300; c->barPages = c->dodgeTwice = 1; c->tapMs = 60; c->wheelMs = 120; c->ourLoot = c->keepTarget = c->tabTarget = 1; c->zoomStick = c->autoRun = c->autoReload = c->notices = c->sweep = 1; c->zoomOut = 200; c->pickUp = c->commands = 1;
    { static const char* A[] = {"Q","MOUSE1","1","MOUSE2","2","E","Z","C","TAB","SHIFT+1","SHIFT+2","SHIFT+3"}; for (int i = 0; i < Desk::WIDE; i++) parseBind(A[i], &c->desk.act[i]); c->desk.classicTurn = c->desk.classicDrop = c->desk.classicTap = c->desk.classicCast = c->desk.classicClick = c->desk.on[0] = c->desk.on[1] = c->desk.clickWay = c->desk.tabKey = c->desk.clickTarget = 1; c->desk.keepTarget = c->desk.noAttack = c->desk.viewButton = c->desk.button[0] = c->desk.button[1] = -1; c->desk.keys[0] = Desk::PLAIN; c->desk.keys[1] = Desk::ALTED;
      for (Bind& b : c->beside.act) b.vk = NONE; c->beside.on[0] = c->beside.clickWay = 1; for (int i = 0; i < Desk::BARS; i++) c->desk.count[i] = c->beside.count[i] = Desk::WIDE; } // the extra ones: one, empty, and no key
    enum { FRONT = 100, PAGES = 200, STYLE = 300, STYLE2 = 301 }; int sec = -1; bool settings = false; // sec: layer index, -1 = none
    if (!strncmp(text, "\xEF\xBB\xBF", 3)) text += 3;
    for (char *line = text, *next; line; line = next) {
        next = strchr(line, '\n'); if (next) *next++ = 0;
        char* s = trim(line); if (!*s || *s == ';' || *s == '#') continue;
        if (*s == '[') {
            sec = -1; settings = false; char* e = strchr(s, ']'); if (e) *e = 0; s = trim(s + 1);
            if (ieq(s, "Settings")) { settings = true; continue; }
            if (ieq(s, "Buttons")) { sec = 0; continue; }
            if (ieq(s, "Bar") || ieq(s, "HUD") || ieq(s, "Quests") || ieq(s, "Chat") || ieq(s, "Cast") || ieq(s, "CastTarget") || ieq(s, "Map") || ieq(s, "Party") || ieq(s, "Health") || ieq(s, "Target") || ieq(s, "Xp") || ieq(s, "Dodge") || ieq(s, "Loot") || ieq(s, "Moved") || ieq(s, "Addons")) continue; // for the on-screen UI, see settings.h
            if (ieq(s, "FrontEnd")) { sec = FRONT; continue; } if (ieq(s, "Style1")) { sec = STYLE; continue; } if (ieq(s, "Style2")) { sec = STYLE2; continue; }
            if (ieq(s, "TabTarget")) {
                if (!c->tabLayer && c->layers < MAXLAYER) { c->tabLayer = c->layers++; Layer& L = c->layer[c->tabLayer]; L.mask = 1u << 31; snprintf(L.name, sizeof L.name, "TabTarget"); }
                sec = c->tabLayer ? c->tabLayer : -1; continue;
            }
            if (ieq(s, "Cursor")) {
                if (!c->cursorLayer && c->layers < MAXLAYER) { c->cursorLayer = c->layers++; Layer& L = c->layer[c->cursorLayer]; L.mask = 1u << 31; snprintf(L.name, sizeof L.name, "Cursor"); } // bit 31 is no button, so it never matches by itself
                sec = c->cursorLayer ? c->cursorLayer : -1; continue;
            }
            if (strlen(s) == 7 && s[6] >= '2' && s[6] <= '4') { char k = s[6]; s[6] = 0; int side = ieq(s, "HoldLT") ? 0 : ieq(s, "HoldRT") ? 1 : -1; s[6] = k; if (side >= 0) { sec = PAGES + (k - '2') * 2 + side; continue; } }
            char nm[40]; snprintf(nm, sizeof nm, "%s", s); uint32_t mask = 0; bool ok = strlen(s) > 4; char* p = s + 4;
            if (ok) { char k = s[4]; s[4] = 0; ok = ieq(s, "Hold"); s[4] = k; }
            while (ok && p) { char* q = strchr(p, '+'); if (q) *q++ = 0; int b = button(trim(p)); if (b < 0) ok = false; else mask |= 1u << b; p = q; }
            if (!ok) { log("config: unknown section [%s]", nm); continue; }
            for (int i = 1; i < c->layers; i++) if (c->layer[i].mask == mask) sec = i;
            if (sec < 0) {
                if (c->layers == MAXLAYER) { log("config: too many layers, skipping [%s]", nm); continue; }
                sec = c->layers++; c->layer[sec].mask = mask; c->layerKeys |= mask; snprintf(c->layer[sec].name, sizeof nm, "%s", nm);
            }
            continue;
        }
        char* v = strchr(s, '='); if (!v) { log("config: ignoring '%s'", s); continue; }
        *v++ = 0; s = trim(s); v = trim(v); if (char* cm = strstr(v, " ;")) { *cm = 0; v = trim(v); }
        if (settings) {
            if (ieq(s,"OurShop") || ieq(s,"OurBank") || ieq(s,"OurTalk") || ieq(s,"OurPrompts") || ieq(s,"OurDaily") || ieq(s,"TargetNpcs") || ieq(s,"TargetPlayers") || ieq(s,"OurPerson")) continue; // only the on-screen UI uses these
            if (ieq(s,"OurTrade")) continue; // and this
            if (ieq(s,"OurCraft")) continue; // the same
            if (ieq(s,"OurGroups")) continue;
            if (ieq(s,"OurPopups") || ieq(s,"AutoLoot")) continue; // the same
            if (ieq(s,"OurCabal")) continue; // and this
            if (ieq(s,"OurLore") || ieq(s,"OurWardrobe") || ieq(s,"OurInspect") || ieq(s,"OurClaims")) continue; // the UI's too
            if (ieq(s,"OurAgents")) continue;
            if (ieq(s,"ButtonHints") || ieq(s,"OurWorld")) continue; // the same
            if (ieq(s,"Source")) { c->source = ieq(v,"dualsense") ? 1 : ieq(v,"xinput") ? 2 : 0; if (!c->source && !ieq(v,"auto")) log("config: unknown source '%s'", v); continue; }
            if (ieq(s,"Sounds") || ieq(s,"Tips")) continue; // of the menus, only the on-screen UI uses it
            float f = (float)atof(v);
            if (ieq(s,"MoveDeadzone")) c->moveDz = f; else if (ieq(s,"LookDeadzone")) c->lookDz = f < .9f ? f : .9f;
            else if (ieq(s,"LookSpeedX")) c->lookX = f; else if (ieq(s,"LookSpeedY")) c->lookY = f;
            else if (ieq(s,"LookCurve")) c->curve = f; else if (ieq(s,"LookStraight")) c->straight = f < 0 ? 0 : f > 50 ? .5f : f / 100; else if (ieq(s,"TriggerThreshold")) c->trig = (int)f;
            else if (ieq(s,"InvertY")) c->invertY = (int)f; else if (ieq(s,"InvertX")) c->invertX = (int)f;
            else if (ieq(s,"PointerMode")) c->pointer = (int)f; else if (ieq(s,"PointerSpeed")) c->ptrSpeed = f; else if (ieq(s,"Overlay")) c->overlay = (int)f; else if (ieq(s,"FrontEnd")) c->frontEnd = (int)f; else if (ieq(s,"LoginClip")) c->loginClip = (int)f;
            else if (ieq(s,"HoldTime")) c->holdMs = (int)f; else if (ieq(s,"TabTarget")) c->tabTarget = (int)f; else if (ieq(s,"BarPages")) c->barPages = (int)f; else if (ieq(s,"DodgeTwice")) c->dodgeTwice = (int)f; else if (ieq(s,"TapLength")) c->tapMs = (int)f;
            else if (ieq(s,"ZoomStick")) c->zoomStick = (int)f; else if (ieq(s,"AutoRun")) c->autoRun = (int)f; else if (ieq(s,"AutoReload")) c->autoReload = (int)f; else if (ieq(s,"Notices")) c->notices = (int)f; else if (ieq(s,"SmoothUI")) c->sweep = (int)f; else if (ieq(s,"ZoomOut")) c->zoomOut = (int)f;
            else if (ieq(s,"FreeCamera")) c->freeCam = (int)f; else if (ieq(s,"CameraFollow")) c->camFollow = (int)f; else if (ieq(s,"KeepTarget")) c->keepTarget = (int)f; else if (ieq(s,"OurLoot")) c->ourLoot = (int)f; else if (ieq(s,"DirectChat")) c->directChat = (int)f; else if (ieq(s,"FreeMouse")) c->freeMouse = (int)f; else if (ieq(s,"IgnoreMouseButtons")) c->ignoreMouse = (int)f; else if (ieq(s,"ShowMouse")) c->showMouse = (int)f; else if (ieq(s,"EvenCamera")) c->evenCam = (int)f; else if (ieq(s,"KeepTilt")) c->keepTilt = (int)f; else if (ieq(s,"DirectCommands")) c->commands = (int)f; else if (ieq(s,"ButtonPictures")) c->pictures = f == SHAPES ? SHAPES : f == LETTERS ? LETTERS : f == DECK ? DECK : 0;
            else if (ieq(s,"WheelRepeat")) c->wheelMs = (int)f; else if (ieq(s,"Mode")) { int m = (int)f; c->mode = m == NATIVE || m == DESK ? m : (int)CONTROLLER; } else if (ieq(s,"HotbarTrial")) c->trial = (int)f; else if (ieq(s,"PickUp")) { int p = (int)f; c->pickUp = p < 0 || p > 2 ? 1 : p; } else if (ieq(s,"FetchInGame")) c->fetchInGame = f != 0; else if (ieq(s,"Setup") || ieq(s,"Before") || ieq(s,"SmallScreen") || ieq(s,"SmallOwn") || ieq(s,"PadWelcome") || ieq(s,"DeckGraphics") || ieq(s,"DeckGraphicsWas")) {} /* for the UI: the window of the first start */ else if (ieq(s,"Launcher") || ieq(s,"SkipDriverQuestion") || ieq(s,"LauncherNews") || ieq(s,"AutoStart") || ieq(s,"FetchExtras") || ieq(s,"AskReport") || ieq(s,"Updates") || ieq(s,"AutoUpdate") || ieq(s,"TestVersions")) {} /* for the loader and our part in Funcom's launcher; the last also for the installers */ else log("config: unknown setting '%s'", s);
        } else if (sec == STYLE || sec == STYLE2) { Desk& D = sec == STYLE ? c->desk : c->beside;
            bool isKey; int i = deskSlot(s, &isKey), n; if (i >= 0) { Bind k; if (!*v) continue; if (isKey && ieq(v, "USUAL")) D.key[i] = Bind(); /* as the whole hotbar has it */ else if (!parseBind(v, &k)) log("config: unknown key '%s' for %s", v, s); else (isKey ? D.key : D.act)[i] = k; }
            else if ((n = deskBar(s, "On")) >= 0) D.on[n] = atoi(v) != 0; else if ((n = deskBar(s, "Keys")) >= 0) D.keys[n] = atoi(v); else if ((n = deskBar(s, "Count")) >= 0) { int many = atoi(v); D.count[n] = many < 1 ? 1 : many > Desk::WIDE ? (int)Desk::WIDE : many; }
            else if (!strncmp(s, "Move", 4) && (n = gameKey(s + 4)) >= 0) { Bind k; if (ieq(v, "NONE") || !*v) D.move[n] = Bind(); else if (!parseBind(v, &k) || k.vk < 3 || k.vk >= 0x100) log("config: unknown key '%s' for %s", v, s); else D.move[n] = k; }
            else if (sec == STYLE2) {} else if (ieq(s,"LeftClick")) D.button[0] = atoi(v) != 0; else if (ieq(s,"RightClick")) D.button[1] = atoi(v) != 0; else if (ieq(s,"Extra")) D.extra = atoi(v) == 1; else if (ieq(s,"FreeClicks")) c->desk.freeClicks = atoi(v); else if (ieq(s,"ClickWay")) c->desk.clickWay = atoi(v) == 2 ? 2 : 1; else if (ieq(s,"TabKey")) c->desk.tabKey = atoi(v) != 0; else if (ieq(s,"ClickTarget")) c->desk.clickTarget = atoi(v) != 0; else if (ieq(s,"NoAttack")) c->desk.noAttack = atoi(v) != 0; else if (ieq(s,"ViewButton")) c->desk.viewButton = atoi(v) != 0; else if (ieq(s,"KeepTarget")) c->desk.keepTarget = atoi(v); else if (ieq(s,"ClassicMouse")) c->desk.classic = atoi(v) != 0; else if (ieq(s,"ClassicTurn")) c->desk.classicTurn = atoi(v) != 0; else if (ieq(s,"ClassicDrop")) c->desk.classicDrop = atoi(v) != 0; else if (ieq(s,"ClassicTap")) c->desk.classicTap = atoi(v) != 0; else if (ieq(s,"ClassicCast")) c->desk.classicCast = atoi(v) != 0; else if (ieq(s,"ClassicClick")) c->desk.classicClick = atoi(v) != 0; // the rest is for the UI
        } else if (sec >= 0) {
            bool hold = false; if (char* d = strchr(s, '.')) { *d = 0; hold = ieq(d + 1, "hold"); if (!hold) { log("config: unknown '%s.%s'", s, d + 1); continue; } }
            int b = button(s); if (b < 0) { log("config: unknown button '%s'", s); continue; }
            if (!*v) continue;
            Bind k; if (!parseBind(v, &k)) { log("config: unknown key '%s' for %s", v, s); continue; }
            if (sec == FRONT && (k.vk == 0x0D || k.vk > NONE || k.as)) { log("config: %s is not allowed in [FrontEnd]", v); continue; } // Enter can confirm the deletion of a character, and our screens belong to the world
            if (sec >= PAGES) { if (hold || !slot(b)) log("config: %s does not belong on a page of the hotbar", s); else c->page[(sec - PAGES) / 2][(sec - PAGES) % 2][b] = k; continue; }
            Layer& L = sec == FRONT ? c->front : c->layer[sec]; (hold ? L.hold : L.tap)[b] = k;
        }
    }
    if (c->barPages) { // a [HoldRB] of the player's own comes first, button by button
        int l = 0; for (int i = 1; i < c->layers; i++) if (c->layer[i].mask == 1u << RB) l = i;
        if (!l && c->layers < MAXLAYER) { c->pageKey = !(c->layerKeys >> RB & 1); l = c->layers++; c->layer[l].mask = 1u << RB; c->layerKeys |= 1u << RB; snprintf(c->layer[l].name, sizeof c->layer[l].name, "HoldRB"); }
        static const int at[4] = {15, 13, 12, 14}; if (l) for (int i = 0; i < 4; i++) if (Bind& t = c->layer[l].tap[at[i]]; !t.vk && !c->layer[l].hold[at[i]].vk) t.vk = PAGE1 + i;
    }
    if (c->mode == DESK && !c->trial) c->mode = NATIVE; // not by accident
    if (!c->trial) c->desk.extra = 0; if (c->mode == NATIVE && c->desk.extra) { c->desk = c->beside; c->desk.extra = 1; } c->desk.instead = c->mode == DESK;
    if (c->mode != CONTROLLER) onlyNative(c);
}

// Turns button state into key events. sink(vk, down); wheel/overlay pseudo keys only get down events.
class Mapper {
public:
    typedef void (*Sink)(int vk, bool down);
    explicit Mapper(Sink s) : sink(s) {}
    int layer() const { return cur; }
    bool cursor = false; // the game is showing a pointer
    uint32_t also = 0;   // buttons that are down but were kept from update(), as something else has used them: Create together with one of them is no press of Create alone
    int page = 0;        // of the hotbar, 0 to 3. Stays as it is over reset()
    bool front = false;  // before the world: [FrontEnd] and nothing else. Reset when this changes
    // L1 is both a key of its own (dodge) and, with the right stick, the zoom. True once it may be the zoom: at once if its key is waiting, a moment later if it went out already.
    bool canZoom(const Config& c, uint32_t down, uint32_t now) const { return c.zoomStick && alone(down, now); }
    bool canRun(const Config& c, uint32_t down, uint32_t now) const { return c.autoRun && alone(down, now); } // the same with the left stick
    bool alone(uint32_t down, uint32_t now) const { // L1 is held, and nothing else has used it
        const Btn& b = st[LB]; if (front || cursor || !(down >> LB & 1) || down & (1u << LT | 1u << RT)) return false;
        return b.used || b.phase == PENDING || due::age(now, b.at) >= 250;
    }
    uint32_t gap = 0; int dodges = 0, late = 0; // for the log: ms between the two presses, dodges, pairs that came too slowly
    void zoomed() { Btn& b = st[LB]; if (b.phase == HELD) key(b.active, false); b.phase = PENDING; b.used = true; } // so letting go does not dodge
    void reset() { // forget everything; keys still down are released
        for (auto& b : st) { if (b.phase == HELD || b.phase == PULSE) key(b.active, false); b = Btn(); }
        prev = 0; cur = 0; tapped = false;
    }
    void holding(uint32_t down) { prev = down; } // after reset: buttons that are down already mean nothing until they are pressed again
    void update(const Config& c, uint32_t down, uint32_t now) {
        cur = front ? 0 : pick(c, down); if (st[BACK].lent && (down | also) & ~(1u << BACK)) st[BACK].used = true;
        // layer buttons first, so pressing a layer button and another together works
        for (int pass = 0; pass < 2; pass++) for (int i = 0; i < NBTN; i++) {
            uint32_t bit = 1u << i; if (((c.layerKeys & bit) != 0) != (pass == 0)) continue;
            Btn& b = st[i]; bool d = down & bit, was = prev & bit;
            if (b.phase == PULSE && due::age(now, b.at) >= c.tapMs) { key(b.active, false); b.phase = IDLE; }
            if (d && !was) press(c, i, down, now);
            else if (d && b.phase == PENDING) { if (b.hold.vk && !b.used && due::age(now, b.at) >= c.holdMs) start(b, b.hold, HELD, now); }
            else if (!d && was) release(c, b, now);
            if (b.phase == HELD && isWheel(b.active) && due::age(now, b.at) >= c.wheelMs) { key(b.active, true); b.at = now; }
        }
        prev = down;
    }
    static int pick(const Config& c, uint32_t down) { // most specific layer whose buttons are all held
        int best = 0; for (int i = 1; i < c.layers; i++) if ((down & c.layer[i].mask) == c.layer[i].mask && weight(c.layer[i].mask) > weight(c.layer[best].mask)) best = i;
        return best;
    }
private:
    enum Phase { IDLE, PENDING, HELD, PULSE };
    struct Btn { Phase phase = IDLE; Bind active = {}, tap = {}, hold = {}; uint32_t at = 0; bool used = false, waits = false, first = false, lent = false; }; // lent: Create, pressed alone, with what the touchpad does, see touch(); first: the first of two taps, which does nothing by itself
    Btn st[NBTN]; uint32_t prev = 0; int cur = 0; Sink sink; bool tapped = false; uint32_t tapAt = 0; enum { TWICE = 500 }; // R1 was tapped, and when it went down; ms from there to the second press
    static bool isWheel(const Bind& b) { return b.vk == WHEELUP || b.vk == WHEELDOWN; }
    static int bits(uint32_t v) { int n = 0; for (; v; v &= v - 1) n++; return n; }
    static int weight(uint32_t m) { return bits(m) * 2 + (m & (1u << LT | 1u << RT) ? 1 : 0); } // of two single buttons the trigger counts: with R1 held too, the hotbar goes on working
    void key(const Bind& b, bool d) {
        if (!b.vk || b.vk == NONE) return; if (b.vk >= PAGE1 && b.vk <= PAGE4) { if (d) page = b.vk - PAGE1; return; }
        if (b.as) { sink(COMMANDS + b.as, d); return; }
        if (d) { if (b.shift) sink(0xA0, 1); if (b.ctrl) sink(0xA2, 1); if (b.alt) sink(0xA4, 1); }
        if (d || b.vk < 0x100) sink(b.vk, d);
        if (!d) { if (b.alt) sink(0xA4, 0); if (b.ctrl) sink(0xA2, 0); if (b.shift) sink(0xA0, 0); }
    }
    void start(Btn& b, const Bind& k, Phase p, uint32_t now) { b.active = k; b.phase = p; b.at = now; key(k, true); }
    // Xbox pads have no touchpad, so a short press of View (Create) alone does what a press of the touchpad does. Only on letting go, and only if nothing else was pressed meanwhile: held it is a layer, as ever.
    Bind touch(const Config& c) const {
        auto of = [&](int l) { const Layer& L = c.layer[l]; return L.tap[TOUCH].vk ? L.tap[TOUCH] : Bind(); };
        if (cursor && c.cursorLayer) if (Bind b = of(c.cursorLayer); b.vk) return b; if (c.tabTarget && c.tabLayer) if (Bind b = of(c.tabLayer); b.vk) return b; return of(0);
    }
    void press(const Config& c, int i, uint32_t down, uint32_t now) {
        Btn& b = st[i]; if (b.phase == PULSE) key(b.active, false); if (Btn& r = st[RB]; i != RB && r.phase == PULSE) { key(r.active, false); r.phase = IDLE; } // Shift must be up again before the next key: with it 1, 2 and 3 are items
        uint32_t others = down & ~(1u << i); b = Btn(); b.at = now;
        // look through every matching layer, most specific first, ending at [Buttons]
        if (front) { b.tap = c.front.tap[i]; b.hold = c.front.hold[i]; if (!cursor && b.tap.vk == 1) b.tap.vk = 0x1B; // without a pointer there is nothing to click, but Esc may skip a film
            if (b.hold.vk) b.phase = PENDING; else if (b.tap.vk) start(b, b.tap, HELD, now); return; }
        bool plain = false, own = false; // own: from [Buttons] itself; plain: from [Buttons], [TabTarget] or [Cursor]
        for (uint32_t seen = 0;;) {
            int best = -1; for (int l = 0; l < c.layers; l++)
                if (!(seen >> l & 1) && (others & c.layer[l].mask) == c.layer[l].mask && (best < 0 || weight(c.layer[l].mask) > weight(c.layer[best].mask))) best = l;
            if (best < 0) break;
            seen |= 1u << best; plain = !best;
            if (uint32_t m = c.layer[best].mask; page && slot(i) && (m == 1u << LT || m == 1u << RT)) { b.tap = c.page[page - 1][m >> RT & 1][i]; st[m >> RT & 1 ? RT : LT].used = true; break; } // an empty place does nothing, it is no jump and no "use"
            if (!best && cursor && c.cursorLayer && (c.layer[c.cursorLayer].tap[i].vk || c.layer[c.cursorLayer].hold[i].vk)) best = c.cursorLayer;
            else if (!best && c.tabTarget && c.tabLayer && (c.layer[c.tabLayer].tap[i].vk || c.layer[c.tabLayer].hold[i].vk)) best = c.tabLayer;
            own = !best; const Layer& L = c.layer[best]; if (!L.tap[i].vk && !L.hold[i].vk) continue;
            b.tap = L.tap[i]; b.hold = L.hold[i];
            for (int j = 0; j < NBTN; j++) if (j < NBTN && L.mask >> j & 1) st[j].used = true;
            break;
        }
        if (i == BACK && !b.tap.vk && !b.hold.vk && !((down | also) & ~(1u << BACK))) if (b.tap = touch(c); b.tap.vk) { b.lent = true; b.phase = PENDING; return; } // a button of its own for Create, or NONE, comes first
        b.waits = i == LB && (c.zoomStick || c.autoRun) && !cursor && !others && b.tap.vk && !b.hold.vk && !(c.layerKeys >> i & 1);
        if (Btn& r = st[RB]; c.pageKey && i != RB && r.phase == PENDING && !r.first && !r.used && !r.hold.vk && r.tap.vk && !(b.tap.vk >= PAGE1 && b.tap.vk <= PAGE4) && due::age(now, r.at) < c.holdMs) start(r, r.tap, HELD, now); // R1 and then something else: that was the dodge
        if (i == RB) {
            bool second = tapped && now - tapAt < TWICE; uint32_t apart = now - tapAt; if (tapped && !second && apart < 1000) { gap = apart; late++; } tapped = false;
            if (c.dodgeTwice && c.pageKey && own && b.tap.vk && !b.hold.vk) { if (second) { gap = apart; dodges++; start(b, b.tap, PULSE, now); } else { b.first = true; b.phase = PENDING; } return; } // also with a trigger held: one rule
        }
        bool now_ = i == RB && c.pageKey && (!plain || down & (1u << LT | 1u << RT)); // while a trigger is held R1 changes no page, so it dodges at once
        if (b.waits || b.hold.vk || (c.layerKeys >> i & 1 && !now_)) b.phase = PENDING; // decide on release or after HoldTime
        else if (b.tap.vk) start(b, b.tap, HELD, now);
    }
    void release(const Config& c, Btn& b, uint32_t now) {
        if (b.phase == HELD) { key(b.active, false); b.phase = IDLE; }
        else if (b.phase == PENDING) {
            if (b.first) { tapped = !b.used && due::age(now, b.at) < c.holdMs; tapAt = b.at; b.phase = IDLE; }
            else if (!b.used && b.tap.vk && due::age(now, b.at) < c.holdMs) start(b, b.tap, PULSE, now); else b.phase = IDLE;
        }
    }
};
}
