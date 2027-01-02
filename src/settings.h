// Settings shared with the Flash UI. No Windows calls, so it can be unit-tested natively.
//   DLL -> UI : bar.xml (every setting the menu knows) and state.xml (held trigger, menu open, recent presses)
//   UI -> DLL : numbered "set" lines in the game's own ClientLog.txt, checked here before they touch swlpad.ini
#pragma once
#include <initializer_list>
#include <stdio.h>
#include <stdlib.h>
#include "mapper.h"
#include "due.h"

namespace pad {
inline int uiSection(const char* s) { // 0 = not editable from the menu, 1 = plain settings, 2 = button bindings
    for (auto n : {"Bar", "HUD", "Quests", "Chat", "Cast", "CastTarget", "Map", "Party", "Health", "Target", "Xp", "Dodge", "Loot", "Moved", "Settings", "Style1", "Style2", "Addons", "Addon"}) if (ieq(s, n)) return 1;
    for (auto n : {"Buttons", "HoldLT", "HoldRT", "TabTarget", "HoldLT2", "HoldRT2", "HoldLT3", "HoldRT3", "HoldLT4", "HoldRT4"}) if (ieq(s, n)) return 2;
    return 0;
}
inline bool uiLayer(const char* s) { for (auto n : {"HoldBack", "HoldStart", "HoldTouch", "Cursor"}) if (ieq(s, n)) return true; return false; } // told to the UI, which names these buttons in the game's hints and in the picture of the controller, but not to be changed there
// Splits a copy of one ini line. Returns 1 for "[section]", 2 for "key=value", 0 for anything else.
inline int iniLine(const char* p, const char* end, char* a, char* b, int cap) {
    char l[256]; int n = (int)(end - p); if (n >= (int)sizeof l) return 0; memcpy(l, p, n); l[n] = 0; char* s = trim(l);
    if (*s == '[') { char* e = strchr(s, ']'); if (!e) return 0; *e = 0; snprintf(a, cap, "%s", trim(s + 1)); return 1; }
    if (!*s || *s == ';' || *s == '#') return 0;
    char* v = strchr(s, '='); if (!v) return 0; *v++ = 0; if (char* c = strstr(v, " ;")) *c = 0;
    snprintf(a, cap, "%s", trim(s)); snprintf(b, cap, "%s", trim(v)); return 2;
}
inline int exportConfig(const char* ini, char* out, int cap, const char* extra = "") { // extra: the addons found, which replace that section
    int n = 0; char sec[48] = "", a[48], b[48];
    auto raw = [&](const char* s) { while (*s && n < cap - 1) out[n++] = *s++; };
    auto esc = [&](const char* s) { for (; *s; s++) { char c[2] = {*s, 0}; raw(*s == '&' ? "&amp;" : *s == '<' ? "&lt;" : *s == '"' ? "&quot;" : c); } };
    if (!strncmp(ini, "\xEF\xBB\xBF", 3)) ini += 3;
    raw("<Config>\n");
    for (const char* p = ini; *p;) {
        const char* e = strchr(p, '\n'); if (!e) e = p + strlen(p);
        int k = iniLine(p, e, a, b, sizeof a);
        if (k == 1) snprintf(sec, sizeof sec, "%s", a);
        else if (k == 2 && (uiSection(sec) || uiLayer(sec)) && !ieq(sec, "Addons") && !ieq(sec, "Addon")) { raw("<V k=\""); esc(sec); raw("."); esc(a); raw("\" v=\""); esc(b); raw("\"/>\n"); }
        p = *e ? e + 1 : e;
    }
    raw(extra); raw("</Config>\n"); out[n] = 0; return n;
}
// Changes one value, leaving comments and everything else alone. False (text untouched) if refused or it does not fit.
inline bool setIni(char* text, int cap, const char* sec, const char* key, const char* val) {
    char cur[48] = "", a[48], b[48], line[128]; const char *at = 0, *atEnd = 0, *ins = 0; bool found = false;
    const char* nl = strstr(text, "\r\n") ? "\r\n" : "\n";
    for (const char* p = text; *p;) {
        const char* e = strchr(p, '\n'); const char* next = e ? e + 1 : p + strlen(p); if (!e) e = next;
        int k = iniLine(p, e, a, b, sizeof a);
        if (k == 1) { snprintf(cur, sizeof cur, "%s", a); if (!found && ieq(cur, sec)) { found = true; ins = next; } }
        else if (k == 2 && ieq(cur, sec)) { ins = next; if (ieq(a, key)) at = p, atEnd = next; } // last one wins, as in parseConfig
        p = next;
    }
    bool openEnd = (at ? atEnd : ins ? ins : text + strlen(text)) == text + strlen(text) && *text && text[strlen(text) - 1] != '\n';
    if (at) snprintf(line, sizeof line, "%s=%s%s", key, val, nl);
    else if (found) snprintf(line, sizeof line, "%s%s=%s%s", openEnd ? nl : "", key, val, nl);
    else { snprintf(line, sizeof line, "%s%s[%s]%s%s=%s%s", openEnd ? nl : "", nl, sec, nl, key, val, nl); ins = text + strlen(text); }
    char* from = text + ((at ? at : ins) - text); const char* rest = at ? atEnd : ins;
    int L = (int)strlen(line), R = (int)strlen(rest); if ((from - text) + L + R + 1 > cap) return false;
    memmove(from + L, rest, R + 1); memcpy(from, line, L); return true;
}
inline const char* uiLine(const char* s) { // what the UI's own logger wrote, or null. Chat text cannot match the fixed prefix
    if (*s != '[' || !(s = strchr(s, ']')) || strncmp(s, "] [ID:", 6)) return 0;
    for (s += 6; *s >= '0' && *s <= '9'; s++) {}
    static const char pre[] = "] WARNING: Scaleform.SwlPad - "; return strncmp(s, pre, sizeof pre - 1) ? 0 : s + sizeof pre - 1;
}
// Returns what follows "<verb> <number> " in a line the UI's own logger produced, else null.
inline const char* uiCommand(const char* s, const char* verb) {
    if (!(s = uiLine(s))) return 0; size_t n = strlen(verb); if (strncmp(s, verb, n) || s[n] != ' ') return 0;
    for (s += n + 1; *s >= '0' && *s <= '9'; s++) {} // sequence number: the game merges identical lines
    return *s == ' ' ? s + 1 : 0;
}
// "wells <n> <place>": the UI wants wells.xml, with that n in it. "travel <n> <well>": the player chose that anima well on our map. See wells.h. "marks <n> <place>": it wants the other markers of that place while its map is open, place 0: no more, see marks.h.
inline bool parseWell(const char* s, const char* verb, unsigned* n, unsigned* v) {
    const char* r = uiCommand(s, verb); if (!r || *r < '0' || *r > '9') return false; const char* p = r - 1; while (p > s && p[-1] >= '0' && p[-1] <= '9') p--; char e; int k = sscanf(r, "%10u%c", v, &e); *n = (unsigned)strtoul(p, 0, 10); return *v > 0 && (k == 1 || (k == 2 && e == '\r'));
}
inline int parseMarks(const char* s) { unsigned n, v; if (parseWell(s, "marks", &n, &v)) return (int)v; s = uiCommand(s, "marks"); return s && *s == '0' && (!s[1] || s[1] == '\r') ? 0 : -1; } // the place, 0: the map is closed, -1: something else
// "addon <n> <name>": the UI wants addon.xml about that addon, with that n in it. See page() in addons.h.
inline bool parseAddon(const char* s, unsigned* n, char* name, int cap) {
    const char* r = uiCommand(s, "addon"); if (!r) return false; const char* p = r - 1; while (p > s && p[-1] >= '0' && p[-1] <= '9') p--; *n = (unsigned)strtoul(p, 0, 10); int l = 0; for (; (*r >= 'a' && *r <= 'z') || (*r >= '0' && *r <= '9'); r++) { if (l >= cap - 1) return false; name[l++] = *r; } name[l] = 0; return l > 0 && (!*r || *r == '\r');
}
// "press <n> <key>": close the menu, then tap that key once (NONE just closes). Only plain keys and Shift, so nothing like Alt+F4; Ctrl+R is the game's "send mission report", Ctrl+Shift+F1 reloads the UI.
inline bool parsePress(const char* s, Bind* b) {
    char v[24]; if (!(s = uiCommand(s, "press"))) return false;
    snprintf(v, sizeof v, "%s", s); return parseBind(trim(v), b) && !b->alt && (!b->ctrl || (b->vk == 'R' && !b->shift) || (b->vk == 0x70 && b->shift)) && (b->vk < 0x100 || b->vk == NONE || b->vk == WRITE);
}
// "act <n> <key>": a click on the hotbar or its pages: once what a button with that key would do. The same keys as in swlpad.ini.
inline bool parseAct(const char* s, Bind* b) { char v[40]; if (!(s = uiCommand(s, "act"))) return false; snprintf(v, sizeof v, "%s", s); return parseBind(trim(v), b) && b->vk && b->vk != NONE && !b->alt; }
// "screen <n> <number>": the game opened something we have a screen for, so the UI asks for the pad. "<number>+": only for a few buttons, see Menu.light; LIGHT is added to the result. "<number>++": L1 and R1 too, to turn pages; PAGES is added as well.
enum { LIGHT = 0x100, PAGES = 0x200, SCREENS = 38, SMALL = 33 }; // SCREENS: the highest number there is. SMALL, among them: the windows of the small UI, only with the game's own controls
inline int parseScreen(const char* s) {
    if (!(s = uiCommand(s, "screen"))) return 0; int n = 0; for (; *s >= '0' && *s <= '9' && n < 100; s++) n = n * 10 + *s - '0';
    int light = *s == '+' ? s++, LIGHT : 0; if (light && *s == '+') s++, light |= PAGES; return (*s == 0 || *s == '\r') && n >= 1 && n <= SCREENS && !(n == SMALL && light) ? n + light : 0;
}
// "follow <n> now": the small UI has put the game's /follow into its chat input, after the player chose "Follow" or typed /padfollow; one tap of Enter sends it. The only key pressed with the game's own controls, and only while the addon follow runs.
inline bool parseFollow(const char* s) { s = uiCommand(s, "follow"); return s && !strncmp(s, "now", 3) && (!s[3] || s[3] == '\r'); }
// With the game's own controls only these lines count: settings, chat commands, what addons want to know or say of themselves, where the game is, that somebody is to be followed, and that a window of the small UI wants the buttons of a controller or lets go of them. All others press keys, move the mouse or open screens of ours.
inline bool nativeLine(const char* s) {
    for (auto v : {"set", "command", "data", "front", "addon", "deep", "back", "stage"}) if (uiCommand(s, v)) return true; Bind b; return parseFollow(s) || parseScreen(s) == SMALL || (parsePress(s, &b) && b.vk == NONE);
}
// "asking <n> 0|1": the window of the hotbars waits for a key, so the next button of the mouse is the answer, except the left one. -1 if it is another line.
inline int parseAsking(const char* s) { s = uiCommand(s, "asking"); return s && (*s == '0' || *s == '1') && (!s[1] || s[1] == '\r') ? *s - '0' : -1; }
// With our hotbars for mouse and keyboard: the keys of the game, that the UI waits for a key, a click on a slot, and whether a text field of the game has the keyboard.
inline bool deskLine(const char* s) { if (nativeLine(s) || uiCommand(s, "act") || uiCommand(s, "gamekeys") || parseAsking(s) >= 0) return true; const char* f = uiCommand(s, "chatfocus"); return f && (*f == '0' || *f == '1') && (!f[1] || f[1] == '\r'); }
// "data <n> key=text": something about the game for the addons. The text is free, but one short line of it.
inline bool parseData(const char* s, char* key, int kcap, char* val, int vcap) {
    if (!(s = uiCommand(s, "data"))) return false; int n = 0;
    for (; *s && *s != '='; s++) { int l = lower(*s); if (!((l >= 'a' && l <= 'z') || (l >= '0' && l <= '9')) || n >= kcap - 1) return false; key[n++] = *s; }
    key[n] = 0; if (!n || *s++ != '=') return false; n = 0; for (; *s && *s != '\r' && n < vcap - 1; s++) if ((unsigned char)*s >= 32) val[n++] = *s;
    val[n] = 0; return true;
}
// "hidden <n> 0|1|2|3": whether the UI has hidden the game's chat window; 2 if it also draws our typing bar, 3 if the window is open just now to send a line, which nobody should see. -1 if it is another line.
inline int parseHidden(const char* s) { s = uiCommand(s, "hidden"); return s && *s >= '0' && *s <= '3' && (!s[1] || s[1] == '\r') ? *s - '0' : -1; }
// "enter <n> now": the UI has put a finished line into the game's chat input; one tap of Enter sends it.
inline unsigned entered(const char* s, bool pressed) { s = strstr(s, "SwlPad - "); unsigned n = 0; if (s) sscanf(s + 9, "%*s %10u", &n); return n % 100000 * 10 + (pressed ? 1 : 2); } // en in state.xml: the number of the UI's "enter" line, and whether the key was pressed for it
inline bool parseProbe(const char* s) { s = uiCommand(s, "probe"); return s && !strncmp(s, "now", 3) && (!s[3] || s[3] == '\r'); } // the next Enter is only to find out the way
inline bool parseEnter(const char* s) { s = uiCommand(s, "enter"); return s && !strncmp(s, "now", 3) && (!s[3] || s[3] == '\r'); }
// "quit <n> now": the player has chosen "Exit game" and confirmed it. The window is asked to close, for which the client does what its own menu entry does: it counts down and can still be stopped.
inline bool parseQuit(const char* s) { s = uiCommand(s, "quit"); return s && !strncmp(s, "now", 3) && (!s[3] || s[3] == '\r'); }
// "type <n> /tell Somebody ": open the typing bar with this in it. Only the start of a command, and nothing is sent.
inline bool parseType(const char* s, char* o, int cap) { if (!(s = uiCommand(s, "type")) || *s != '/') return false; int n = 0; for (; *s && *s != '\r' && n < cap - 1; s++) if ((unsigned char)*s >= 32) o[n++] = *s; o[n] = 0; return true; }
// "insert <n> [Name of an item]": puts that into the typing bar. Always in brackets, so it is never a command, and nothing is sent.
inline bool parseInsert(const char* s, char* o, int cap) { if (!(s = uiCommand(s, "insert")) || *s != '[') return false; int n = 0; for (; *s && *s != '\r' && n < cap - 1; s++) if ((unsigned char)*s >= 32) o[n++] = *s; o[n] = 0; return n > 2 && o[n - 1] == ']'; }
// "chatfocus <n> <bits>": 1 a text field of the game has the keyboard, 2 the keys for answering and whispering are ours. "chatfocus <n> open" / "leave": the mouse is on our typing bar, or away from it.
inline int parseChatFocus(const char* s) { if (!(s = uiCommand(s, "chatfocus"))) return -1; auto is = [&](const char* w) { size_t n = strlen(w); return !strncmp(s, w, n) && (!s[n] || s[n] == '\r'); }; return is("open") ? 4 : is("leave") ? 5 : *s >= '0' && *s <= '3' && (!s[1] || s[1] == '\r') ? *s - '0' : -1; }
// "chatline <n> <id> done|again": what became of a line the player wrote in the typing bar. 1 done, 2 it was not sent, 0 something else
inline int parseChatLine(const char* s, unsigned* id) { if (!(s = uiCommand(s, "chatline"))) return 0; char w[8] = "", e = 0; const int n = sscanf(s, "%10u %5[a-z]%c", id, w, &e); if (*s < '0' || *s > '9' || !(n == 2 || (n == 3 && e == '\r'))) return 0; return !strcmp(w, "done") ? 1 : !strcmp(w, "again") ? 2 : 0; }
// "beside <n> 0|1": our map window is open beside the game, so that Escape has something to close. -1 if it is another line.
inline int parseBeside(const char* s) { s = uiCommand(s, "beside"); return s && (*s == '0' || *s == '1') && (!s[1] || s[1] == '\r') ? *s - '0' : -1; }
// "chatarea <n> <left> <top> <right> <bottom>": our chat window on the screen in 1/10000, all 0 while it is not shown.
inline bool parseChatArea(const char* s, int* a) { char e; int n = (s = uiCommand(s, "chatarea")) ? sscanf(s, "%d %d %d %d%c", a, a + 1, a + 2, a + 3, &e) : 0; if (n != 4 && !(n == 5 && e == '\r')) return false; for (int i = 0; i < 4; i++) if (a[i] < 0 || a[i] > 10000) return false; return a[0] <= a[2] && a[1] <= a[3]; }
// "deep <n> <opening> 0..3": 1 the open screen has a step to go back from, so that Circle goes to the UI; plus 2 it wants the sticks themselves, see Menu.want. "back <n> <opening> <press>": the UI has dealt with Circle, which was that press.
// The opening is the number the UI read in state.xml, so a late line about an earlier screen changes nothing.
inline bool parseSteps(const char* s, const char* verb, unsigned* opening, unsigned* v) {
    if (!(s = uiCommand(s, verb))) return false; char e; int n = sscanf(s, "%5u %10u%c", opening, v, &e); return *s >= '0' && *s <= '9' && (n == 2 || (n == 3 && e == '\r')) && *opening > 0;
}
// "look <n> <dx> <dy>" turns the view a little towards a person the player chose, "look <n> use" then presses the use key. 0 no, 1 turn, 2 use.
inline int parseLook(const char* s, int* dx, int* dy) {
    if (!(s = uiCommand(s, "look"))) return 0; if (!strncmp(s, "use", 3) && (!s[3] || s[3] == '\r')) return 2;
    char e; int n = sscanf(s, "%d %d%c", dx, dy, &e); return (n == 2 || (n == 3 && e == '\r')) && abs(*dx) <= 250 && abs(*dy) <= 250 ? 1 : 0;
}
// "command <n> <number> words": a chat command of ours was typed. The words are free text.
inline int parseChat(const char* s, char* args, int cap) {
    if (!(s = uiCommand(s, "command"))) return 0; int id = 0, n = 0; for (; *s >= '0' && *s <= '9' && id < 100000; s++) id = id * 10 + *s - '0';
    if (*s == ' ') s++; else if (*s && *s != '\r') return 0;
    for (; *s && *s != '\r' && n < cap - 1; s++) if ((unsigned char)*s >= 32) args[n++] = *s; args[n] = 0; return id;
}
struct Change { char sec[24], key[56], val[24]; };
inline bool parseCommand(const char* s, Change* c) { // "set <n> Section.Key=Value", for a known section with a sane value
    if (!(s = uiCommand(s, "set"))) return false;
    auto word = [&](char* o, int cap, const char* extra, char stop) {
        int n = 0; for (; *s && *s != stop && *s != '\r' && *s != '\n'; s++) {
            int l = lower(*s); if (!((l >= 'a' && l <= 'z') || (l >= '0' && l <= '9') || strchr(extra, *s)) || n >= cap - 1) return false; o[n++] = *s; }
        o[n] = 0; return n > 0; };
    if (!word(c->sec, sizeof c->sec, "", '.') || *s++ != '.' || !word(c->key, sizeof c->key, ieq(c->sec, "Addon") ? "." : ieq(c->sec, "Style1") || ieq(c->sec, "Style2") ? "_" : "", '=') || *s++ != '=' || !word(c->val, sizeof c->val, "+-.", 0)) return false;
    int kind = uiSection(c->sec); Bind b; if (bool k; kind == 1 && (ieq(c->sec, "Style1") || ieq(c->sec, "Style2"))) {
        if (int id = strncmp(c->key, "Move", 4) ? -1 : gameKey(c->key + 4); id >= 0) return parseBind(c->val, &b) && (b.vk == NONE || (b.vk > 3 && b.vk < 0x100)); // another key for something of the game: not the left or the right button
        if (deskSlot(c->key, &k) >= 0) return (k && ieq(c->val, "USUAL")) || (parseBind(c->val, &b) && !(k && b.vk != NONE && (b.vk >= 0x100 || b.vk == 3 || b.as))); } // a key must be one that a keyboard or a mouse has; the wheel is none
    return kind == 1 || (kind == 2 && button(c->key) >= 0 && parseBind(c->val, &b));
}

// Menu mode: the pad drives the settings menu instead of the game.
struct Menu {
    // open: 1 settings, 2 bags, 3 main menu, 4 quests, 5 quest list on the HUD, 6 teleport, 7 gear, 8 abilities, 9 shop, 10 dialogue, 11 minimap, 12 target menu, 13 HUD layout, 14 writing, 15 chat, 16 bank, 17 the game's menu for a player, 18 map window, 21 windows that open by themselves, 22 mounts, pets and emotes, 23 daily, 34 the hotbar, 35 the controller, 36 currencies, 37 the picture of the controller, 38 the question about rumble (same order as SwlPadBar.screens)
    int open = 0; bool waitRelease = false; uint32_t prev = 0, at = 0, rep = 0; unsigned count = 0; unsigned char last[8] = {};
    enum { MAP = 18 }; char z[10] = "101010100"; uint32_t zAt = 0; bool l1Used = false; uint32_t l1At = 0; bool walked = false, fresh = false; uint32_t openedAt = 0; // the sticks, for the map and for a screen that asks for them (want), for others only the right one: left x and y, right x and y from 00 to 20 (10 is the middle), then 1 while L1 is held, 2 after the player has walked off: the map stays, without the pad
    void rest() { strcpy(z, walked ? "101010102" : "101010100"); }
    // Circle goes back one step while the UI says that there is one, and closes otherwise. Nobody is trapped: Options closes always, so does holding Circle, and so does a Circle the UI does not answer.
    enum { ANSWER = 500, HOLD = 700 }; unsigned id = 0; bool deep = false, held = false, want = false; unsigned asked = 0; uint32_t askedAt = 0, heldAt = 0, seen = 0; const char* why = ""; // asked: the number of the press the UI has not answered yet. want: the screen moves something with the left stick, which then is no d-pad there
    void forget() { deep = held = want = picked = false; asked = 0; why = ""; }
    void opens() { forget(); lone = false; id = id % 99999 + 1; turning = true; }
    bool turning = false; // the right stick was held when the screen came: it was turning the view, and scrolls nothing until it is let go
    unsigned opening() const { return open && !light ? id : 0; } // 0: the screen has not the whole pad, or there is none
    // Beside the game the menu for a person has steps too, and ends by itself when the player goes on with something else. For the other screens there Circle only closes.
    enum { PERSON = 12 }; unsigned nearby() const { return light && open == PERSON ? id : 0; } // the number of its opening
    unsigned steps() const { return opening() | nearby(); }
    void setDeep(unsigned which, unsigned v) { if (which != steps() || !which || v > 3) return; deep = v & 1; want = v & 2 && !light; }
    void answer(unsigned which, unsigned press) { if (which != steps() || !which || !asked) return; if ((int)(press - asked) >= 0) asked = 0; else askedAt = seen; } // an earlier one of several: it is alive
    // "now <n> <opening> <screen>": the UI went to another screen by itself, from the menu to one of its windows or because the game asked something. LIGHT is added for one beside the game.
    void moved(unsigned which, unsigned v) {
        int to = v & 0xFF; if (!which || which != opening() || v >= 2 * LIGHT || to < 1 || to > SCREENS) return; if (to == MAP) { if (open != MAP) takeMap(); return; }
        open = to; rep = 0; still = true; newsAt = seen; pages = false; if (v & LIGHT) { forget(); light = true; owned = prev; }
    }
    bool still = false; uint32_t newsAt = 0; // still: the left stick was held when the screen came and chooses nothing until it is let go. newsAt: the last press that may have opened a step
    // The picture of the controller shows what the buttons do while another one is held: 1 L2, 2 R2, 3 Create, 4 the touchpad, as t in state.xml, which otherwise says which half of the hotbar is held in play.
    enum { PICTURE = 37, RUMBLES = 38 }; int layer() const { if (open != PICTURE || light) return 0; int n = 0; for (int b : {LT, RT, BACK, TOUCH}) if (n++, prev >> b & 1) return n; return 0; }
    static bool asks(int n) { return n == 10 || n == 21 || n == 24 || n == 28; } // screens over a window of the game that Enter could answer: chat lines wait for those, see waits() in SwlPadLog.as
    void takeMap() { opens(); open = MAP; light = false; l1Used = fresh = true; walked = false; rest(); } // from another screen
    void sticks(float lx, float ly, float rx, float ry, bool l1, uint32_t now) { // call before update; about 30 times a second is enough for the UI
        if (lx * lx + ly * ly < .16f) stoodAt = now;
        if (!open || (light && open != MAP)) { rest(); return; } bool all = open == MAP || want; if (rx * rx + ry * ry < .04f || open == MAP) turning = false; if (turning) rx = ry = 0; if (fresh) { fresh = false; openedAt = now; }
        if (open == MAP && lx * lx + ly * ly > .16f && now - openedAt >= 150) { open = 0; waitRelease = false; owned = prev; walked = true; rest(); return; } // walks at once; held buttons stay ours until they are let go. The short wait lets the UI see that it was open
        if (l1 && rx * rx + ry * ry > .16f) l1Used = true; if (now - zAt < 30) return; zAt = now;
        auto q = [](float a, float b) { float l = a * a + b * b; int v = l < .04f ? 10 : (int)(a * 10 + 10.5f); return v < 0 ? 0 : v > 20 ? 20 : v; };
        snprintf(z, sizeof z, "%02d%02d%02d%02d%d", all ? q(lx, ly) : 10, all ? q(ly, lx) : 10, q(rx, ry), q(ry, rx), all && l1 ? 1 : 0); // every other full window: the right stick alone, for long texts (SwlPadScroll)
    }
    // Create (View) alone, let go within holdMs and with no other button meanwhile, is the touchpad here too, see Mapper::touch. also: buttons that something else has used, holdMs: HoldTime; both from outside
    uint32_t also = 0, loneAt = 0; int holdMs = 300; bool lone = false;
    bool tapped(uint32_t down, uint32_t hit, uint32_t let, uint32_t now) { // hit and let: only real buttons
        const uint32_t me = 1u << BACK; if ((down | also) & ~me) lone = false; else if (hit & me) { lone = true; loneAt = now; } if (!(let & me)) return false; bool yes = lone && due::age(now, loneAt) < holdMs; lone = false; return yes;
    }
    int felt = 0; // what the player should feel of this round's buttons, one of FEEL_... in addon.h, the strongest; click.h takes it away
    void feel(int what) { if (what > felt) felt = what; }
    static int kind(int b) { return b < 4 || b == LB || b == RB || b == LT || b == RT ? 2 : b == 13 ? 4 : 3; } // FEEL_MOVE, FEEL_BACK, FEEL_PRESS
    void push(int b) { for (int i = 0; i < 7; i++) last[i] = last[i + 1]; last[7] = (unsigned char)b; count++; }
    void show(uint32_t down, int which = 1) { opens(); light = which & LIGHT; pages = light && which & PAGES; open = which & 0xFF; prev = down; rep = 0; waitRelease = false; l1Used = fresh = still = true; newsAt = 0; walked = false; rest(); }
    void hide(const char* reason = "") { forget(); why = reason; open = 0; walked = false; waitRelease = !light; light = false; rest(); } // closing buttons must not leak into the game
    // The Escape key of the keyboard closes all of ours at once, however deep, as Circle does it from the first page. The UI hears of it as a press, for what lies under a question. The on-screen keyboard is typing: only that is left, and the UI goes back to where it came from.
    enum { CLOSED = 98, ESCAPE = 99, WRITING = 14 }; /* CLOSED: with Options or a held Circle, which close all of ours, too, but not the map beside the game. Under a question the UI has a window that waits, and must hear of it */ bool beside = false; // beside: the map is open without the pad
    bool closes() const { return open || beside; }
    void escape() { if (!closes()) return; if (open != WRITING) push(ESCAPE); beside = false; if (open) hide(", Escape"); else { walked = false; rest(); } }
    // Light: the player goes on moving, looking and fighting; only the D-pad, Cross, Circle and Triangle, pressed without a trigger or another layer button, belong to the screen.
    // Returns the buttons left for the game. One that began here stays here until it is let go, so nothing leaks when the screen closes.
    // The menu for a person takes less: Triangle still jumps, and Cross is the menu's only after the D-pad has chosen something in it. So a Cross meant for a door or for loot never answers it.
    // Whoever walks on for a while after choosing does not mean the menu any more, and whoever uses the hotbar has something else to do: both close it, here, so that no Cross in between can count.
    // With pages L1 and R1 belong to the screen as well. The UI asks for them only outside a fight, and gives them back when one begins: R1 is the dodge.
    enum { WALKED = 4000, STRIDE = 1000 }; bool light = false, pages = false, picked = false; uint32_t owned = 0, pickedAt = 0, stoodAt = 0; // picked: the D-pad was used in this opening, pickedAt: when last. stoodAt: when the left stick was at rest last
    uint32_t share(uint32_t down, uint32_t now) {
        const uint32_t turn = pages ? 1u << LB | 1u << RB : 0, OWN = 0xF | 1u << 12 | 1u << 13 | 1u << 15 | turn, OTHER = (1u << 4 | 1u << 5 | 1u << LB | 1u << 11 | 1u << LT | 1u << RT) & ~turn, SLOTS = 0xF | 0xFu << 12;
        owned &= down; if (!light) return down & ~owned; const bool person = open == PERSON; const uint32_t news = down & ~prev & ~owned; prev = down;
        if (person) {
            const char* end = asked && now - askedAt >= ANSWER ? ", the UI did not answer Circle" : down & (1u << LT | 1u << RT) && news & SLOTS ? ", the hotbar was used" : picked && now - pickedAt >= WALKED && now - stoodAt >= STRIDE ? ", walked on" : 0; if (end) { hide(end); return down & ~owned; }
        }
        uint32_t hit = news & (down & OTHER ? 0 : person ? OWN & ~(1u << 15) & ~(picked ? 0 : 1u << 12) : OWN); owned |= hit;
        if (hit >> 13 & 1) { feel(4); if (!person || (!deep && !(newsAt && now - newsAt < 250))) { hide(); return down & ~owned; } push(13); if (!asked) askedAt = now; asked = count; hit &= ~(1u << 13); } // as in update(): the UI goes back one step, or decides when it may have just made one
        for (int i = 0; i < NBTN; i++) if (hit >> i & 1) { push(i); feel(kind(i)); if (i < 4) { rep = 1u << i; at = now + 350; picked = true; pickedAt = now; } else newsAt = now; }
        if (!(owned & rep) || down & OTHER) rep = 0; else if (due::reached(now, at)) { for (int i = 0; i < 4; i++) if (rep >> i & 1) push(i); feel(1); at = now + 90; }
        return down & ~owned;
    }
    // Returns true while the game should see nothing.
    bool update(uint32_t down, float lx, float ly, uint32_t now) {
        if (!open) { if (waitRelease && !down) waitRelease = false; return waitRelease; }
        const bool pad = tapped(down, down & ~prev, prev & ~down, now); float tilt = lx * lx + ly * ly; if (tilt < .09f) still = false; else if (want) still = true; // when it is a d-pad again, it has to be let go first
       
        if (open != MAP && !want && tilt > .36f && !still) { bool h = lx * lx > ly * ly; down |= 1u << (h ? (lx > 0 ? 3 : 2) : (ly > 0 ? 0 : 1)); }
        uint32_t hit = down & ~prev, let = prev & ~down; prev = down;
        if (open == MAP) { if (hit >> LB & 1) { l1Used = false; l1At = now; } else if (down >> LB & 1 && hit) l1Used = true; hit &= ~(1u << LB); if (let >> LB & 1 && !l1Used && due::age(now, l1At) < holdMs) { push(LB); feel(2); } } // there L1 is also half of the zoom, and shows what the other buttons do, so on its own it counts when it is let go within holdMs and nothing else was pressed meanwhile
        hit &= ~(1u << BACK); if (pad) { push(TOUCH); feel(kind(TOUCH)); newsAt = now; }
        if (hit & 1u << 4 || (hit >> 13 & 1 && !deep && !(newsAt && now - newsAt < 250))) { if (hit & 1u << 4 && open != WRITING) push(CLOSED); hide(); feel(4); return true; } // Options or Circle; right after a press the UI may not have told us of a step yet, so it decides. handled here so the pad can never get stuck in the menu
        if (now - seen > 250) askedAt = heldAt = now; seen = now; // we were not looking, so that time does not count
        if (hit >> 13 & 1) { if (!asked) askedAt = now; held = true; heldAt = now; } else if (!(down >> 13 & 1)) held = false;
        if (asked && now - askedAt >= ANSWER) { hide(", the UI did not answer Circle"); return true; } if (held && now - heldAt >= HOLD) { if (open != WRITING) push(CLOSED); hide(", Circle was held"); return true; }
        for (int i = 0; i < NBTN; i++) if (hit >> i & 1) { push(i); feel(kind(i)); if (i == 13) asked = count; else if (i > 3) newsAt = now; if (i < 4) { rep = 1u << i; at = now + 350; } }
        if (!(down & rep)) rep = 0;
        else if (due::reached(now, at)) { for (int i = 0; i < 4; i++) if (rep >> i & 1) push(i); feel(1); at = now + 70; }
        return true;
    }
};
// Place on the cross hotbar of a button pressed while a trigger is held, in the UI's order (SwlPadCfg.SLOTS), or -1. side: 1 left, 2 right.
inline int barSlot(uint32_t hit, int side) { static const int order[8] = {0, 3, 1, 2, 15, 13, 12, 14}; if (side) for (int i = 0; i < 8; i++) if (hit >> order[i] & 1) return i + (side - 1) * 8; return -1; }
// Fixed length, so it can be overwritten in place and a reader never sees a half-truncated file.
inline int writeState(char* o, int cap, int side, const Menu& m, unsigned cfg, unsigned uses = 0, unsigned useId = 0, unsigned line = 0, unsigned chat = 0, int typing = 0, unsigned typed = 0, unsigned hit = 0, int front = 0, unsigned direct = 0, int page = 0, bool placing = false, const char* mouse = "", int stage = 0, const char* shaders = "", int pictures = SHAPES, int there = 0, unsigned marks = 0, unsigned enter = 0) { // marks: the number of marks.xml. enter: see entered(); there: the controller, see PickUp::told. pictures: the buttons to draw, SHAPES or LETTERS; shaders: only on the character list, "done all seconds", see src/early.h
    int n = snprintf(o, cap, "<S t=\"%d\" m=\"%02d\" c=\"%010u\" n=\"%010u\" u=\"%010u\" i=\"%010u\" o=\"%010u\" h=\"%010u\" w=\"%d\" y=\"%010u\" p=\"%010u\" g=\"%05u\" z=\"%s\" q=\"%06u\" l=\"%d\" j=\"%d\" d=\"%05u\" a=\"%d\" f=\"%s\" e=\"%d\" b=\"%d\" r=\"%02d\" mk=\"%05u\" en=\"%06u\"%s%s%s k=\"", side ? side : m.layer(), m.open, cfg, m.count, uses, useId, line, chat, typing, typed, hit, m.opening(), m.z, direct, front, page, m.nearby(), placing, mouse, stage, pictures, there, marks, enter, *shaders ? " x=\"" : "", shaders, *shaders ? "\"" : "");
    for (int i = 0; i < 8; i++) n += snprintf(o + n, cap - n, "%02d", m.last[i]);
    return n + snprintf(o + n, cap - n, "\"/>\n");
}
// The number of the writing in front, so that the UI, which reads in every step, sees without looking further that nothing is new.
inline int numbered(char* o, int cap, const char* state, unsigned serial, const char* before = "") { return snprintf(o, cap, "<S s=\"%010u\"%s%s", serial, before, state + 2); }
// What the UI is asked to do (u and i in state.xml) is a count and the latest number, and the UI looks only every other frame: two within that time would be one. So the three before it stand there as well, oldest first: v="a b c", 0 for none. Nothing is kept for longer than a second, as nobody wants a press of long ago.
struct Uses {
    enum { KEPT = 4, FOR = 1000 }; unsigned id[KEPT] = {}; uint32_t at[KEPT] = {}; unsigned count = 0;
    void add(unsigned i, uint32_t now) { for (int k = 0; k < KEPT - 1; k++) { id[k] = id[k + 1]; at[k] = at[k + 1]; if (now - at[k] > FOR) id[k] = 0; } id[KEPT - 1] = i; at[KEPT - 1] = now; count++; }
    unsigned last() const { return id[KEPT - 1]; }
    void before(char* o, int cap) const { snprintf(o, cap, " v=\"%010u %010u %010u\"", id[0], id[1], id[2]); } // always as long
};
}
