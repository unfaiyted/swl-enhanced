#include "../src/mapper.h"
#include "../src/settings.h"
#include "../src/front.h"
#include "../src/dualsense.h"
#include "../src/steer.h"
#include <string>
#include <vector>
#include <stdarg.h>
using namespace pad;
static std::string ev; static int fails, checks, logs;
static void sink(int vk, bool d) { char b[16]; snprintf(b, sizeof b, "%c%X ", d ? '+' : '-', vk); ev += b; }
static void lg(const char*, ...) { logs++; }
static void eq(const char* what, const std::string& want) { checks++; if (ev != want) { fails++; printf("FAIL %s: got '%s' want '%s'\n", what, ev.c_str(), want.c_str()); } ev.clear(); }
static void ok(const char* what, bool v) { checks++; if (!v) { fails++; printf("FAIL %s\n", what); } }
static Config C; static void cfg(const char* t) { static char b[32768]; snprintf(b, sizeof b, "%s", t); logs = 0; parseConfig(b, &C, lg); }
#define B(n) (1u << button(n))
int main(int, char** a) {
    // every documented key name
    struct { const char* n; int v; } k[] = {{"GRAVE",0xC0},{"`",0xC0},{",",0xBC},{"COMMA",0xBC},{".",0xBE},{"PERIOD",0xBE},{"/",0xBF},{"NUM0",0x60},{"num9",0x69},
        {"NUMDIV",0x6F},{"F1",0x70},{"F24",0x87},{"F25",0},{"f",'F'},{"MOUSE4",5},{"WHEELUP",WHEELUP},{"0xC0",0xC0},{"!",0},{"7",'7'},{"-",0xBD},{"BOGUS",0}};
    for (auto& e : k) ok(e.n, vkFromName(e.n) == e.v);
    Bind b; ok("combo", parseBind("CTRL+SHIFT+TAB", &b) && b.ctrl && b.shift && !b.alt && b.vk == 9); ok("bad combo", !parseBind("FOO+A", &b));

    cfg("[Buttons]\nA=SPACE\nLB=Q\nX=F\nX.hold=K\nLT=MOUSE2\nR3=WHEELUP\nY=SHIFT+R\nB=SHIFT\n[HoldLB]\nA=I\nX=NONE\n[HoldLB+LT]\nA=M\n[HoldBack]\nA=J\nB.hold=L\n");
    ok("clean config", logs == 0 && C.layers == 5);
    Mapper m(sink); uint32_t t = 1000; auto at = [&](uint32_t d, int adv) { t += adv; m.update(C, d, t); };
    at(B("A"),4); eq("instant press", "+20 "); at(0,4); eq("release", "-20 ");
    at(B("Y"),4); eq("combo down", "+A0 +52 "); at(0,4); eq("combo up", "-52 -A0 ");
    at(B("X"),4); eq("tap/hold waits", ""); at(0,100); eq("tap on release", "+46 "); at(0,30); eq("pulse lasts", ""); at(0,40); eq("pulse ends", "-46 ");
    at(B("X"),4); at(B("X"),299); eq("not yet", ""); at(B("X"),1); eq("hold fires", "+4B "); at(B("X"),900); at(0,4); eq("hold ends", "-4B ");
    at(B("X"),4); at(0,50); at(B("X"),10); at(0,50); eq("double tap", "+46 -46 +46 "); at(0,70); eq("", "-46 ");
    at(B("LB"),4); at(0,80); eq("layer key alone taps", "+51 "); at(0,70); ev.clear();
    at(B("LB"),4); at(B("LB")|B("A"),50); eq("layer", "+49 "); ok("layer idx", m.layer() == 1); at(B("A"),50); eq("used layer key has no tap", ""); at(0,4); eq("releases layer's key", "-49 ");
    at(B("LB"),4); at(B("LB"),600); at(0,4); eq("long lone hold is not a tap", "");
    at(B("LB")|B("A"),4); eq("same-frame layer", "+49 "); at(0,4); ev.clear();
    at(B("LB"),4); at(B("LB")|B("LT"),4); at(B("LB")|B("LT")|B("A"),4); eq("two-button layer wins", "+4D "); at(0,4); eq("no taps after", "-4D ");
    at(B("LB"),4); at(B("LB")|B("X"),4); at(0,50); eq("NONE blocks", ""); at(0,70); ev.clear();
    at(B("LB"),4); at(B("LB")|B("Y"),4); eq("fallback to Buttons", "+A0 +52 "); at(0,4); ev.clear(); at(0,99); ev.clear();
    at(B("Back"),4); at(B("Back")|B("B"),4); at(B("Back")|B("B"),300); eq("hold inside layer", "+4C "); at(0,4); eq("", "-4C ");
    at(B("R3"),4); eq("wheel", "+100 "); at(B("R3"),120); eq("wheel repeats", "+100 "); at(0,4); eq("wheel no up", "");
    at(B("A"),4); m.reset(); eq("reset releases", "+20 -20 ");
    t = 0xFFFFFFF0u; m.update(C, B("X"), t); t += 320; m.update(C, B("X"), t); eq("tick wraparound", "+4B "); m.reset(); ev.clear();
    cfg("junk\n[Nope]\nA=Q\n[HoldFoo]\nA=Q\n[Buttons]\nQ=A\nA=WAT\nA.dbl=B\nB=N ; note\r\n[Settings]\nLookSpeedX=5\nWhat=1\n"); ok("bad lines logged", logs == 7); ok("good lines kept", C.layer[0].tap[13].vk == 'N' && C.lookX == 5);
    static char f[32768]; FILE* h = fopen(a[1], "rb"); f[fread(f, 1, sizeof f - 1, h)] = 0; cfg(f); ok("shipped ini is clean", logs == 0 && C.layers == 9 && C.cursorLayer && C.tabLayer && !C.tabTarget && C.holdMs == 300 && C.layerKeys == (B("Back")|B("Start")|B("Touch")|B("LT")|B("RT")|B("RB")));
    at(B("DpadLeft"),4); at(0,4); eq("d-pad without tab targeting", "+108 "); C.tabTarget = 1; at(B("DpadLeft"),4); at(0,4); at(B("DpadUp"),4); at(0,4); at(B("Y"),4); at(0,4); eq("tab targeting, others as before", "+10D +111 +20 -20 ");
    at(B("L3"),4); at(0,4); at(0,70); at(B("L3"),4); at(B("L3"),310); at(0,4); eq("tab targeting: tap and hold", "+58 -58 +4 -4 "); at(B("LT")|B("DpadDown"),4); at(0,4); eq("hotbar comes first", "+9 -9 "); m.cursor = true; at(B("X"),4); at(0,4); at(B("DpadRight"),4); at(0,4); eq("pointer comes first", "+2 -2 +10E "); m.cursor = false; C.tabTarget = 0; m.reset(); ev.clear();
    at(B("RT"),4); eq("R2 alone does nothing", ""); at(B("RT")|B("X"),9); eq("R2+Square", "+1 "); at(B("RT")|B("X")|B("RB"),9); eq("dodge while R2 held", "+A0 "); m.reset(); ev.clear();
    { at(B("LB"),4); eq("L1 waits", ""); ok("may zoom", m.canZoom(C, B("LB"), t)); at(0,80); eq("a tap is its key", "+A2 "); at(0,70); eq("", "-A2 ");
      at(B("LB"),4); m.zoomed(); at(B("LB"),400); at(0,50); eq("zoomed: no key", ""); at(B("LB"),4); at(B("LB"),600); at(0,4); at(0,70); eq("held without zooming: no key", "");
      at(B("RB"),4); eq("R1 waits, it may be a page", ""); at(0,40); eq("then it dodges", "+A0 "); at(0,70); eq("", "-A0 "); C.pageKey = false; ok("not with a trigger", !m.canZoom(C, B("LB") | B("RT"), t)); C.zoomStick = 0; at(B("LB"),4); eq("switched off: at once", "+A2 "); ok("no zoom", !m.canZoom(C, B("LB"), t + 900)); C.zoomStick = 1; m.reset(); ev.clear(); }
    { cfg("[Buttons]\nRB=SHIFT\nA=F\nY=SPACE\nL3=X\n[HoldBack]\nRB=B\n[HoldLT]\nA=Z\nY=2\nL3=V\n[HoldRT]\nA=Q\n[HoldLT2]\nA=ITEM77\n[HoldRT4]\nDpadUp=TAG9\nX=X\n[HoldLT3]\nL3=Q\n[HoldLT5]\nA=Q\n"); ok("pages: only two bad lines", logs == 2 && C.pageKey); Mapper p(sink); ev.clear();
      auto go = [&](uint32_t d, int adv) { t += adv; p.update(C, d, t); }; auto turn = [&](const char* b) { go(B("RB"),9); go(B("RB")|B(b),50); go(0,50); go(0,70); };
      go(B("LT"),9); go(B("LT")|B("A"),9); go(0,9); eq("page 1", "+5A -5A "); turn("X"); ok("page 2, Square", p.page == 1); eq("and nothing pressed, no dodge", "");
      go(B("LT"),9); go(B("LT")|B("A"),9); ok("still the left side", C.layer[p.layer()].mask == B("LT")); go(0,9); eq("the item of page 2", "+4000004D "); go(B("LT"),9); go(B("LT")|B("Y"),9); go(0,90); eq("an empty place does nothing", ""); go(B("LT"),9); go(B("LT")|B("L3"),9); go(0,9); eq("other buttons as on page 1", "+56 -56 ");
      go(B("RT"),9); go(B("RT")|B("A"),9); go(0,9); eq("empty side", ""); p.reset(); ok("reset keeps the page", p.page == 1); turn("A"); ok("page 4, Cross", p.page == 3); go(B("RT"),9); go(B("RT")|B("X"),9); go(0,9); go(B("RT"),9); go(B("RT")|B("DpadUp"),9); go(0,9); eq("page 4", "+58 -58 +20000009 "); turn("B"); ok("page 3, Circle", p.page == 2); turn("Y"); ok("page 1, Triangle", !p.page);
      go(B("RT"),9); go(B("RT")|B("RB"),9); eq("in a fight R1 dodges at once", "+A0 "); go(B("RT")|B("RB")|B("A"),9); eq("and the hotbar goes on", "+51 "); ok("no page change", !p.page && C.layer[p.layer()].mask == B("RT")); go(0,9); ev.clear(); go(B("RB"),9); go(B("RB")|B("LT"),9); go(B("RB")|B("LT")|B("A"),9); eq("R1 first, then the trigger: dodges when that comes", "+A0 +5A "); go(0,9); ev.clear();
      go(B("RB"),9); go(B("RB"),400); go(0,9); go(0,70); eq("held without a choice: nothing", ""); go(B("Back"),9); go(B("Back")|B("RB"),9); eq("Create + R1 as before", "+42 "); go(0,9); ev.clear(); go(B("RB"),9); go(B("RB")|B("L3"),9); go(0,9); eq("R1 + another button dodges first", "+A0 +58 -A0 -58 ");
      cfg("[Settings]\nBarPages=0\n[Buttons]\nRB=SHIFT\nY=SPACE\n"); go(B("RB"),9); eq("switched off: at once", "+A0 "); go(B("RB")|B("Y"),9); go(0,9); eq("", "+20 -A0 -20 "); cfg("[Buttons]\nRB=SHIFT\n[HoldRB]\nY=M\n"); go(B("RB"),9); go(B("RB")|B("Y"),9); go(0,9); eq("a key of the player's own comes first", "+4D -4D "); go(B("RB"),9); go(B("RB")|B("X"),9); go(0,9); ok("the others are pages", p.page == 1);
      ok("quit line", parseQuit("[2026-12-28 10:00:00Z #1] [ID:0] WARNING: Scaleform.SwlPad - quit 7 now\r") && !parseQuit("[2026-12-28 10:00:00Z #1] [ID:0] WARNING: Scaleform.SwlPad - quit 7 nowhere")); Change c; ok("a page may be changed", parseCommand("[2026-12-28 10:00:00Z #1] [ID:0] WARNING: Scaleform.SwlPad - set 7 HoldLT2.A=ITEM5", &c)); cfg(f); h = fopen(a[1], "rb"); f[fread(f, 1, sizeof f - 1, h)] = 0; fclose(h); cfg(f); }
    at(B("Back"),4); at(B("Back")|B("Start"),9); at(B("Back"),90); eq("Create+Options opens the menu", "+104 "); m.reset(); ev.clear();
    { static char x[24576], i[600], big[600]; h = fopen(a[1], "rb"); f[fread(f, 1, sizeof f - 1, h)] = 0; fclose(h); exportConfig(f, x, sizeof x); std::string s = x; if (a[2]) puts(x);
      ok("export", s.find("<V k=\"HoldRT.X\" v=\"MOUSE1\"/>") != s.npos && s.find("k=\"HUD.AbilityBar\" v=\"0\"") != s.npos && s.find("HoldBack") == s.npos && s.find("</Config>") != s.npos);
      ok("set in shipped ini", setIni(f, sizeof f, "HoldRT", "X", "SHIFT+3")); cfg(f); int rt = -1; for (int l = 1; l < C.layers; l++) if (C.layer[l].mask == B("RT")) rt = l;
      ok("only that binding changed", logs == 0 && C.layers == 9 && C.layer[rt].tap[14].vk == '3' && C.layer[rt].tap[14].shift && C.layer[rt].tap[15].vk == 2 && C.layer[0].tap[14].vk == 'X');
      auto set = [&](const char* t, const char* sec, const char* k, const char* v) { snprintf(i, sizeof i, "%s", t); ok("setIni", setIni(i, sizeof i, sec, k, v)); return std::string(i); };
      auto same = [&](const char* w, std::string g, const char* e) { checks++; if (g != e) { fails++; printf("FAIL %s: '%s'\n", w, g.c_str()); } };
      same("replace", set("; c\n[Bar]\nX=1 ; n\nY=2\n", "Bar", "X", "9"), "; c\n[Bar]\nX=9\nY=2\n"); same("insert", set("[Bar]\nX=1\n\n[HUD]\nA=1\n", "bar", "Z", "3"), "[Bar]\nX=1\nZ=3\n\n[HUD]\nA=1\n");
      same("other section untouched", set("[HUD]\nX=1\n[Bar]\nX=2", "Bar", "X", "5"), "[HUD]\nX=1\n[Bar]\nX=5\n"); same("new section", set("[HUD]\nX=1", "Bar", "X", "5"), "[HUD]\nX=1\n\n[Bar]\nX=5\n");
      same("no newline at end", set("[Bar]\nX=2", "Bar", "Y", "5"), "[Bar]\nX=2\nY=5\n"); same("crlf", set("[Bar]\r\nX=2\r\n", "Bar", "X", "5"), "[Bar]\r\nX=5\r\n"); same("empty section", set("[Bar]\n", "Bar", "X", "5"), "[Bar]\nX=5\n"); same("commented-out key", set("[Bar]\n;X=1\n", "Bar", "X", "5"), "[Bar]\nX=5\n;X=1\n");
      snprintf(big, sizeof big, "[Bar]\nX=1\n"); ok("too full is refused", !setIni(big, 12, "Bar", "Y", "5") && !strcmp(big, "[Bar]\nX=1\n")); }
    { Change c; auto P = [&](const char* s) { return parseCommand(s, &c); };
#define L "[2026-12-27 16:52:07Z #3978] [ID:0] "
      ok("command", P(L "WARNING: Scaleform.SwlPad - set 12 HoldLT.X=SHIFT+3\r") && !strcmp(c.sec, "HoldLT") && !strcmp(c.key, "X") && !strcmp(c.val, "SHIFT+3"));
      ok("negative number", P(L "WARNING: Scaleform.SwlPad - set 3 Bar.Y=-84") && !strcmp(c.val, "-84"));
      ok("quoted in chat", !P(L "Chat: hi WARNING: Scaleform.SwlPad - set 3 Bar.Y=-84") && !P("WARNING: Scaleform.SwlPad - set 3 Bar.Y=-84") && !P(L "Chat] [ID:0] WARNING: Scaleform.SwlPad - set 3 Bar.Y=-84"));
      ok("bad section/key/value", !P(L "WARNING: Scaleform.SwlPad - set 3 Foo.Y=1") && !P(L "WARNING: Scaleform.SwlPad - set 3 HoldLT.Nope=Q") && !P(L "WARNING: Scaleform.SwlPad - set 3 HoldLT.X=WAT") && !P(L "WARNING: Scaleform.SwlPad - set 3 Bar.X=1;2") && !P(L "WARNING: Scaleform.SwlPad - set 3 Bar.X=") && !P(L "WARNING: Scaleform.SwlPad - set 3 Bar.X=1 2") && !P("")); }
    ok("item names", vkFromName("ITEM7654321") == ITEM + 7654321 && !vkFromName("ITEM") && !vkFromName("ITEMx") && !vkFromName("ITEM9999999999"));
    ok("mount, pet and emote names", vkFromName("TAG7103") == TAG + 7103 && vkFromName("tab") == 9 && vkFromName("PETS") == PETS && !vkFromName("TAG") && !vkFromName("TAG0") && !vkFromName("TAG-5") && !vkFromName("TAGx") && !vkFromName("TAG999999999"));
    cfg("[HoldRT]\nX=TAG42\n"); m.reset(); ev.clear(); at(B("RT"),9); at(B("RT")|B("X"),9); eq("mount, pet or emote used once", "+2000002A "); at(B("RT")|B("X"),2000); at(0,9); eq("no repeat, no release either", "");
    cfg("[Buttons]\nDpadUp=WHEELUP\n[HoldRT]\nDpadUp=NONE\nX=ITEM42\n"); m.reset(); ev.clear(); at(B("RT"),9); at(B("RT")|B("DpadUp"),9); eq("empty slot does nothing", ""); at(B("RT"),9); at(B("RT")|B("X"),9); eq("item used once", "+4000002A "); at(B("RT")|B("X"),2000); at(0,9); eq("no repeat, no release", "");
    cfg("[Buttons]\nA=F\nY=SPACE\n[HoldRT]\nA=Q\n[Cursor]\nA=MOUSE1\n[Settings]\nInvertX=1\nInvertY=1\nPointerSpeed=500\n"); ok("both axes invert", logs == 0 && C.invertX == 1 && C.invertY == 1 && C.ptrSpeed == 500 && C.pointer == 1); m.reset(); ev.clear();
    at(B("A"),9); at(0,9); eq("no pointer: interact", "+46 -46 "); m.cursor = true; at(B("A"),9); at(0,9); eq("pointer: click", "+1 -1 "); at(B("Y"),9); at(0,9); eq("pointer: rest falls through", "+20 -20 ");
    at(B("RT"),9); at(B("RT")|B("A"),9); at(0,9); eq("hotbar still wins", "+51 -51 "); m.cursor = false; at(B("A"),9); m.cursor = true; at(0,9); eq("pointer appearing mid-press releases the same key", "+46 -46 "); m.cursor = false;
    { Bind p; const char* L0 = "[2026-12-27 16:52:07Z #3978] [ID:0] WARNING: Scaleform.SwlPad - press 7 "; auto P = [&](const char* k) { return parsePress((std::string(L0) + k).c_str(), &p); };
      { char k[24], v[128]; auto D = [&](const char* t) { return parseData((std::string("[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - data 12 ") + t).c_str(), k, sizeof k, v, sizeof v); };
        ok("data", D("zone=The Moon = far\r") && !strcmp(k, "zone") && !strcmp(v, "The Moon = far") && D("quest=") && !*v); ok("data: bad keys refused", !D("a b=1") && !D("=1") && !D("zone") && !D("abcdefghijklmnopqrstuvwxyz=1"));
        ok("data: long text is cut", D(("zone=" + std::string(300, 'x')).c_str()) && strlen(v) == 127);
        char o[600]; exportConfig("[Addons]\nold=1\n[Bar]\nX=1\n", o, sizeof o, "<V k=\"Addons.new\" v=\"0\" t=\"N\"/>\n"); ok("addons: only those found are listed", strstr(o, "Addons.new") && !strstr(o, "Addons.old") && strstr(o, "Bar.X")); }
      { char w[40]; auto K = [&](const char* v) { return parseChat((std::string("[2026-12-27 16:52:07Z #3978] [ID:0] WARNING: Scaleform.SwlPad - command 7 ") + v).c_str(), w, sizeof w); }; ok("chat command", K("104 do it now\r") == 104 && !strcmp(w, "do it now") && K("3") == 3 && !*w && !K("x") && !K("12x") && !parseChat("command 7 104 do", w, sizeof w)); Change c; std::string pre = "[2026-12-27 16:52:07Z #3978] [ID:0] WARNING: Scaleform.SwlPad - set 7 "; ok("addon option", parseCommand((pre + "Addon.status.X=20").c_str(), &c) && !strcmp(c.key, "status.X") && !parseCommand((pre + "Bar.a.X=20").c_str(), &c) && parseCommand((pre + "TabTarget.X=TARGETMENU").c_str(), &c)); }
      ok("press", P("SHIFT+P\r") && p.shift && p.vk == 'P' && P("NONE") && P("ESC")); ok("enter", parseEnter("[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - enter 7 now\r") && !parseEnter("[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - enter 7 nowhere") && !parseEnter("enter 7 now")); ok("press: write", P("WRITE") && !P("CHAT")); ok("press: report", P("CTRL+R") && p.ctrl && !P("CTRL+SHIFT+R") && P("CTRL+SHIFT+F1") && !P("CTRL+F1") && !P("ALT+R") && !P("QUESTS")); { auto S = [&](const char* v) { return parseScreen((std::string("[2026-12-27 16:52:07Z #3978] [ID:0] WARNING: Scaleform.SwlPad - screen 7 ") + v).c_str()); }; ok("screen", S("9\r") == 9 && S("10") == 10 && S("1") == 1 && S("18") == 18 && S("24") == 24 && S("30") == 30 && S("21+\r") == 21 + LIGHT && !S("21+x") && !S("+") && !S("0") && !S("31") && !S("9x") && !S("") && !parseScreen("screen 7 9")); }
      ok("hotbar place", barSlot(B("DpadRight"), 1) == 1 && barSlot(B("Y"), 1) == 4 && barSlot(B("X"), 2) == 15 && barSlot(B("DpadUp"), 2) == 8 && barSlot(B("X"), 0) == -1 && barSlot(0, 1) == -1 && barSlot(B("LB"), 2) == -1);
      { char o[64]; ok("type", parseType("[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - type 3 /tell Ann \r", o, sizeof o) && !strcmp(o, "/tell Ann ") && !parseType("[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - type 3 hello", o, sizeof o)); }
      { auto F = [&](const char* v) { return parseChatFocus((std::string("[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - chatfocus 3 ") + v).c_str()); }; ok("chat focus", F("0\r") == 0 && F("3") == 3 && F("4") == -1 && F("open\r") == 4 && F("leave") == 5 && F("opened") == -1 && F("") == -1 && parseChatFocus("chatfocus 3 1") == -1);
        int a[4]; auto A = [&](const char* v) { return parseChatArea((std::string("[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - chatarea 3 ") + v).c_str(), a); }; ok("chat area", A("10 20 3000 4000\r") && a[3] == 4000 && A("0 0 0 0") && !A("1 2 3") && !A("5 2 3 4") && !A("0 0 1 10001") && !A("1 2 3 4 5")); }
      { auto H = [&](const char* v) { return parseHidden((std::string("[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - hidden 3 ") + v).c_str()); }; ok("chat window hidden", H("1\r") == 1 && H("0") == 0 && H("2") == 2 && H("3") == 3 && H("4") == -1 && H("") == -1 && H("11") == -1);
        int x = 0, y = 0; auto K = [&](const char* v) { return parseLook((std::string("[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - look 3 ") + v).c_str(), &x, &y); }; ok("look", K("-12 40\r") == 1 && x == -12 && y == 40 && K("use") == 2 && !K("251 0") && !K("1") && !K("1 2 3") && !K("users") && !K("")); }
      ok("press refuses", !P("ALT+F4") && !P("CTRL+B") && !P("ITEM123") && !P("MENU") && !P("WAT") && !P("") && !parsePress("press 7 P", &p)); }
    { // before the world
      auto F = [&](const char* v) { return parseFront((std::string("[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - ") + v).c_str()); };
      ok("front lines", F("front 81234 1\r") == 1 && F("front 5 0") == 0 && F("front 5 3") == 3 && F("front 5 4") == 4 && F("front 5 5") == -1 && F("front 5 11") == -1 && F("controller link is up\r") == 0 && F("controller link is up or so") == -1 && parseFront("Chat: ] WARNING: Scaleform.SwlPad - front 1 0") == -1);
      Front f; ok("unknown counts as before the world", f.on() && f.link() == 1); f.look(true, 100); f.look(true, 900); ok("a moment of aiming proves nothing", f.on()); f.look(true, 1200); ok("aiming is the world", !f.on() && f.link() == 0);
      f.line(3); f.look(false, 2000); f.look(false, 4000); f.line(0); f.look(false, 9000); ok("UI only reloaded", !f.on()); f.line(3); f.look(false, 10000); f.look(false, 13500); ok("UI gone for good", f.on() && f.link() == 1);
      f.line(1); ok("login screen speaks", f.link() == 2); f.line(3); f.look(false, 14000); f.look(false, 20000); ok("the world's goodbye may come late", f.told == 1); f.line(-1); ok("other lines", f.told == 1);
      Menu m; auto R = [&](uint32_t d, float lx = 0, float rx = 0, uint32_t t = 0) { return f.route(d, lx, 0, rx, 0, t, m); };
      R(B("A"), 0, 0, 100); ok("held button means nothing on a new screen", m.count == 0); R(0, 0, 0, 110); ok("Cross goes to the UI", R(B("A"), 0, 0, 120) == 0 && m.count == 1 && m.last[7] == 12); R(0, 0, 0, 130);
      R(B("DpadDown"), 0, 0, 200); R(B("DpadDown"), 0, 0, 560); ok("d-pad repeats", m.count == 3 && m.last[7] == 1); R(0, 0, 0, 570); R(0, 1, 0, 600); ok("so does the stick", m.count == 4 && m.last[7] == 3); R(0, 0, 0, 610);
      R(0, 0, 1, 700); ok("right stick takes the pointer", f.link() == 1); ok("then Cross clicks", R(B("A"), 0, 0, 720) == B("A") && m.count == 4); R(0, 0, 0, 730); ok("Circle still goes to the UI", R(B("B"), 0, 0, 740) == 0 && m.count == 5); R(0, 0, 0, 750);
      R(B("DpadUp"), 0, 0, 760); ok("d-pad brings the mark back", f.link() == 2 && m.count == 5); R(0, 0, 0, 770); f.line(2); ok("pointer screens get everything", R(B("DpadUp"), 0, 0, 780) == 0 && R(0, 0, 0, 785) == 0 && R(B("DpadUp") | B("B"), 0, 0, 790) == (B("DpadUp") | B("B")) && m.count == 5);
      f.line(1); ok("a button carried over is ignored", R(B("B"), 0, 0, 800) == 0 && m.count == 5); f.line(0); ok("off", !f.on() && f.link() == 0);
      static char t[] = "[FrontEnd]\nA=ENTER\nB=0x0D\nY=MAINMENU\nX=NONE\nLB=PGUP\n[Buttons]\nA=I\nL3=G\nLB=CTRL\n[HoldLT]\nA=1\n[HoldStart]\nA=2\n"; static Config c; parseConfig(t, &c, lg); Mapper w(sink); w.front = true; w.cursor = true;
      auto K = [&](uint32_t d, uint32_t at) { ev.clear(); w.update(c, d, at); return ev; };
      ok("Enter cannot be bound there", c.front.tap[button("A")].vk == 1 && c.front.tap[button("B")].vk == 0x1B); ok("Cross clicks", K(B("A"), 10) == "+1 "); ok("lets go", K(0, 20) == "-1 "); ok("no keys of the world", K(B("L3"), 30) == ""); K(0, 40); ok("no layers, no waiting", K(B("Start"), 50) == "+1B "); ok("still none", K(B("Start") | B("A"), 60) == "+1 ");
      K(0, 70); ok("own binding", K(B("LB"), 80) == "+21 "); K(0, 90); w.reset(); w.cursor = false; ok("no pointer: Cross is Esc", K(B("A"), 100) == "+1B "); w.reset(); w.front = false; ok("the world's keys are back", K(B("A"), 200) == "+49 "); }
    { // way 2 on the login screens: from button to button
      Hops h; uint32_t t = 1000; int X = 5, Y = 5; bool steam = true; int st = 1, W = 1920, H = 1080; uint32_t left = 0; const uint32_t kA = B("A"), kU = B("DpadUp"), kD = B("DpadDown"), kL = B("DpadLeft"), kR = B("DpadRight");
      auto go = [&](uint32_t d, bool stick = false, uint32_t ms = 40) { t += ms; int to = h.step(d, stick, st, steam, W, H, X, Y, t); left = d; if (to >= 0) { X = h.at[to].x; Y = h.at[to].y; } return to; }; auto tap = [&](uint32_t d) { int to = go(d); go(0); return to; }; auto at = [&](int x, int y) { return abs(X - x) < 3 && abs(Y - y) < 3; };
      go(0); go(0, false, 2000); ok("jumps: not before the controller is used", at(5, 5)); ok("jumps: the first press brings the pointer to Play and does not click", go(kA) == 3 && !left && at(960, 1048)); go(kA); ok("jumps: nor while it is held", !left); go(0); go(kA); ok("jumps: the next one clicks", left == kA); go(0);
      tap(kL); ok("jumps: credits", at(470, 1054)); tap(kL); ok("jumps: settings", at(284, 1054)); tap(kL); tap(kL); ok("jumps: quit is the last", at(98, 1054)); ok("jumps: nothing above", tap(kU) == -1 && !(left & 15)); for (int i = 0; i < 4; i++) tap(kR); ok("jumps: link account", at(1822, 1054));
      X = 700; Y = 300; ok("jumps: from elsewhere back to the last one", tap(kL) == 4 && at(1822, 1054)); go(kL); go(kL, false, 200); ok("jumps: not too fast", at(960, 1048)); go(kL, false, 200); ok("jumps: holding goes on", at(470, 1054)); go(0);
      st = 3; ok("jumps: connecting moves nothing by itself", go(0, false, 900) == -1); go(kA); ok("jumps: and Cross stays a click", left == kA && at(470, 1054)); go(0); tap(kD); ok("jumps: to Cancel if asked", at(960, 580)); st = 6; go(0); go(0, false, 800); ok("jumps: characters: Next by itself", at(1832, 1054));
      tap(kU); ok("jumps: the last row", at(647, 640)); for (int i = 0; i < 5; i++) tap(kU); ok("jumps: the first row", at(647, 341)); for (int i = 0; i < 4; i++) tap(kD); ok("jumps: down to Next", at(1832, 1054)); tap(kL); ok("jumps: account, not further", at(343, 1054));
      { bool safe = true; for (auto [w, hh] : {std::pair<int, int>{1024, 768}, {1280, 720}, {1920, 1080}, {2560, 1440}, {3440, 1440}, {3840, 2160}}) for (int s : {1, 6, 7}) { Hops q; q.lay(s, true, w, hh); for (int i = 0; i < q.n; i++) { int dx = q.at[i].x - w / 2, dy = q.at[i].y - hh / 2; if (q.at[i].x < 0 || q.at[i].x >= w || q.at[i].y < 0 || q.at[i].y >= hh) safe = false; if (s == 6 && ((dx > -170 && dx < 170 && dy > -225 && dy < 225) || (dx > -462 && dx < -160 && dy > 170 && dy < 270))) safe = false; } } ok("jumps: never on the delete and rename dialogs, nor on delete, rename and buy", safe); }
      st = 1; go(0); go(kR, true); ok("jumps: a stick keeps the pointer", h.pending == false); go(0); go(kA); ok("jumps: and Cross clicks there", left == kA); go(0); st = 8; go(kD); ok("jumps: over once the world loads", left == 0 && h.kind == 0); go(0); go(kD); ok("jumps: the d-pad is free again", left == kD); go(0); st = -1; go(kD); ok("jumps: unknown state", left == kD); go(0);
      steam = false; st = 1; W = 1024; H = 768; go(0); tap(kD); ok("jumps: without Steam: Login", at(936, 742)); H = 400; go(kD); ok("jumps: not in a tiny window", h.kind == 0); }
    { Menu u; auto Z = [&](const char* w) { return !strcmp(u.z, w); }; uint32_t t = 1000; auto go = [&](uint32_t b, float lx, float ly, float rx, float ry) { t += 40; u.sticks(lx, ly, rx, ry, b >> LB & 1, t); u.update(b, lx, ly, t); };
      go(0, 1, 0, 0, 1); ok("map: sticks are quiet elsewhere", Z("101010100")); u.hide(); go(0, 0, 0, 0, 0); u.show(0, Menu::MAP); go(0, 1, -1, 0, .5f); ok("map: sticks", Z("200010150") && u.count == 0); go(0, .1f, .1f, 0, 0); ok("map: resting stick", Z("101010100"));
      go(B("LB"), 0, 0, 0, 0); ok("map: L1 waits", u.count == 0 && Z("101010101")); go(0, 0, 0, 0, 0); ok("map: L1 on its own", u.count == 1 && u.last[7] == LB); go(B("LB"), 0, 0, 0, 0); go(B("LB"), 0, 0, 0, 1); ok("map: zoom", Z("101010201")); go(0, 0, 0, 0, 0); ok("map: L1 after a zoom is no press", u.count == 1);
      go(B("DpadUp"), 0, 0, 0, 0); ok("map: d-pad", u.count == 2 && u.last[7] == 0); go(B("RB"), 0, 0, 0, 0); ok("map: R1", u.count == 3 && u.last[7] == 9); for (int i = 0; i < 7; i++) go(0, 0, 0, 0, 0); go(B("B"), 0, 0, 1, 1); ok("map: circle closes and lets the sticks go", !u.open && Z("101010100"));
      u = Menu(); go(0, 0, 0, 0, 0); u.show(0, Menu::MAP); go(0, 0, 1, 0, 0); ok("map: open for a moment even while running", u.open == Menu::MAP); for (int i = 0; i < 5; i++) go(B("LB"), 0, 0, 0, 0); go(B("LB"), 0, 1, 0, 0);
      ok("map: walking off lets go of the pad, not of the map", !u.open && !u.waitRelease && Z("101010102")); ok("map: a held button stays quiet", !u.share(B("LB"), t) && !u.share(0, t) && u.share(B("LB"), t) == B("LB")); go(0, 0, 1, 0, 0); ok("map: still walked off", Z("101010102")); u.show(0, Menu::MAP); ok("map: taken again", Z("101010100"));
      u = Menu(); go(0, 0, 0, 0, 0); u.show(B("LB"), 5); go(B("LB"), 0, 0, 0, 0); u.takeMap(); go(0, 0, 0, 0, 0); ok("map: L1 held before it opened is no press", u.count == 0); ok("map key", vkFromName("MAPWINDOW") == MAPWINDOW); }
    { Menu u; auto b = [](std::initializer_list<const char*> l) { uint32_t m = 0; for (auto n : l) m |= 1u << button(n); return m; }; u.show(b({"A"}), 21 + LIGHT);
      ok("light: the button that opened it stays the game's", u.open == 21 && u.light && u.share(b({"A"}), 0) == b({"A"}) && u.count == 0 && u.share(0, 10) == 0);
      ok("light: D-pad and Cross are the screen's, dodge and sprint the game's", u.share(b({"DpadUp", "RB", "X"}), 20) == b({"RB", "X"}) && u.count == 1 && u.last[7] == 0 && !u.share(0, 30) && !u.share(b({"A"}), 40) && u.last[7] == 12 && !u.share(0, 50));
      ok("light: abilities on L2 and R2 work", u.share(b({"RT", "A"}), 60) == b({"RT", "A"}) && u.share(b({"A"}), 70) == b({"A"}) && u.count == 2 && !u.share(0, 80));
      ok("light: Circle closes and does not reach the game", !u.share(b({"B"}), 90) && !u.open && !u.light && !u.share(b({"B"}), 100) && u.share(b({"B", "Y"}), 110) == b({"Y"}) && !u.update(0, 0, 0, 115) && !u.share(0, 120) && u.share(b({"B"}), 130) == b({"B"})); }
    { Menu u; char s1[300], s2[300]; int n1 = writeState(s1, 300, 0, u, 1); ok("closed: game gets input", !u.update(B("A"), 0, 0, 100));
      u.show(B("Back")|B("Start")); ok("opening buttons ignored", u.update(B("Back")|B("Start"), 0, 0, 110) && u.count == 0); u.update(0, 0, 0, 120);
      u.update(B("DpadDown"), 0, 0, 130); ok("press", u.count == 1 && u.last[7] == 1); u.update(B("DpadDown"), 0, 0, 470); ok("no repeat yet", u.count == 1); u.update(B("DpadDown"), 0, 0, 480); u.update(B("DpadDown"), 0, 0, 550); ok("repeats", u.count == 3); u.update(0, 0, 0, 560);
      u.update(0, 1, 0, 570); ok("stick right", u.count == 4 && u.last[7] == 3); u.update(0, 0, 0, 580); int n2 = writeState(s2, 300, 2, u, 4000000000u); ok("state length is fixed", n1 == n2 && strstr(s2, "k=\"0000000001010103\""));
      ok("circle closes, press swallowed", u.update(B("B"), 0, 0, 590) && !u.open && u.update(B("B"), 0, 0, 600)); ok("then game input resumes", !u.update(0, 0, 0, 610)); }
    { // the UI went to another screen by itself
      Menu u; uint32_t t = 1000; auto go = [&](uint32_t b, float lx = 0) { t += 40; u.sticks(lx, 0, 0, 0, 0, t); return u.update(b, lx, 0, t); };
      u.show(0, Menu::MAP); go(0); go(0); go(0); go(0); go(0); unsigned id = u.id; u.moved(id, 10); go(0, .5f); ok("moved: over the map, a nudge of the stick does not walk off", u.open == 10 && u.id == id && !u.walked);
      go(0, 1); ok("moved: a stick already held chooses nothing", u.count == 0); go(0, .1f); go(0, 1); ok("moved: after it was let go it does", u.count == 1 && u.last[7] == 3); go(0);
      u.moved(id + 1, 4); u.moved(id, 0); u.moved(id, 31); u.moved(id, 600); ok("moved: another opening, or no such screen", u.open == 10); u.moved(id, Menu::MAP); ok("moved: the map takes over as ever", u.open == Menu::MAP && u.id != id);
      u.moved(u.id, 14); u.setDeep(u.id, 1); u.moved(u.id, 21 + LIGHT); ok("moved: back beside the game", u.light && u.open == 21 && !u.opening() && !u.deep && u.share(B("RB"), t) == B("RB")); u.hide(); u.moved(u.id, 4); ok("moved: not while closed", !u.open);
      u = Menu(); u.show(0, 3); go(0, 1); go(0, 1); for (int i = 0; i < 30; i++) go(0, 1); ok("held stick: no choice when a screen opens", u.count == 0); go(0); go(0, 1); ok("held stick: then as always", u.count == 1); go(0);
      go(B("A")); go(0); go(B("B")); ok("circle: right after a press the UI decides", u.open == 3 && u.last[7] == 13 && u.asked); u.moved(u.id, 4); u.answer(u.id, u.count); go(0); for (int i = 0; i < 9; i++) go(0); go(B("B")); ok("circle: later it closes at once", !u.open); }
    { std::vector<int> k; Config c; char ini[] = "[Buttons]\nA=F\n"; parseConfig(ini, &c, lg); static std::vector<int>* o; o = &k; Mapper m([](int vk, bool d) { o->push_back(d ? vk : -vk); }); m.update(c, B("A"), 100); m.reset(); m.holding(B("A")); m.update(c, B("A"), 200);
      ok("new bindings: a held button is let go and not pressed again", k == std::vector<int>({'F', -'F'})); m.update(c, 0, 300); m.update(c, B("A"), 400); ok("new bindings: then it works", k.size() == 3 && k[2] == 'F'); }
    { // Circle goes back one step, and never traps anybody
      Menu u; uint32_t t = 0xFFFFFF00u; const uint32_t O = B("B"); auto go = [&](uint32_t b, int ms = 10) { bool q = true; for (; ms > 0; ms -= 10) { t += 10; q = u.update(b, 0, 0, t); } return q; }; char s[300]; // the clock runs over on the way
      auto open = [&](int n) { u.show(0, n); go(0); u.setDeep(u.opening(), 1); };
      open(2); unsigned id = u.id; ok("circle: the UI gets the opening's number", writeState(s, 300, 0, u, 1) < 300 && strstr(s, ("g=\"" + std::string(5 - std::to_string(id).size(), '0') + std::to_string(id) + "\"").c_str()));
      ok("circle: goes to the UI, once", go(O) && go(O, 200) && u.open == 2 && u.count == 1 && u.last[7] == 13); u.answer(id, 1); ok("circle: answered, stays open", go(0, 2000) && u.open == 2);
      u.setDeep(id, 0); ok("circle: nothing to go back from closes", go(O) && !u.open && u.count == 1); ok("circle: its release stays ours", go(O, 1500) && !go(0) && !go(O)); go(0);
      open(2); ok("circle: a new opening has a new number", u.id != id && u.deep); u.setDeep(id, 0); ok("circle: late lines about the last screen do nothing", u.deep); go(O); u.answer(id, 99); ok("circle: nor count as an answer", u.asked == u.count);
      ok("circle: no answer closes", go(O, 480) && u.open && go(0, 20) && !u.open && strstr(u.why, "answer")); ok("circle: and lets go", !go(0));
      open(2); go(O); u.answer(u.id, u.count); ok("circle: held", go(O, 680) && u.open && go(O, 30) && !u.open && strstr(u.why, "held")); ok("circle: held, nothing leaks", go(O, 900) && !go(0));
      open(2); go(O); u.answer(u.id, u.count); go(0); go(O); u.answer(u.id, u.count - 1); ok("circle: an answer to the first is none to the second", go(0, 480) && u.open && u.asked && (go(0, 40), !u.open)); go(0);
      open(2); go(O); u.answer(u.id, u.count); go(0, 600); go(O); u.answer(u.id, u.count); ok("circle: two steps, two presses", go(O, 600) && u.open && go(0, 600) && u.open); ok("circle: Options closes all of it", go(B("Start")) && !u.open && go(B("Start")) && !go(0));
      open(2); u.setDeep(u.id, 1); u.hide(); ok("circle: forgotten when closed", !u.deep && !u.opening()); u.setDeep(u.id, 1); ok("circle: not while closed", !u.deep); u.show(0, 3); go(0); ok("circle: nor on the next screen", !u.deep && go(O) && !u.open); go(0);
      open(2); u.takeMap(); ok("circle: nor when the map takes over", !u.deep && u.opening()); go(0); go(O); ok("circle: the map closes as ever", !u.open); go(0);
      u.show(0, 21 + LIGHT); u.setDeep(u.id, 1); ok("circle: beside the game it only closes", !u.opening() && !u.deep && !u.share(O, t) && !u.open && !u.share(0, t));
      u.show(O, 2); go(O); u.setDeep(u.id, 1); ok("circle: held since before it opened is no press", go(O, 2000) && u.open && !u.asked); go(0); go(O, 10); t += 5000; u.answer(u.id, u.count); ok("circle: time away does not count", go(O, 10) && u.open && go(O, 700) && !u.open); go(0);
      open(2); unsigned was = u.count; go(O | B("A")); ok("circle: with another button", u.count == was + 2 && u.asked == u.count);
      unsigned a, v; auto P = [&](const char* verb, const char* w) { return parseSteps((std::string("[2026-12-27 16:52:07Z #1] [ID:0] WARNING: Scaleform.SwlPad - ") + w).c_str(), verb, &a, &v); };
      ok("circle: lines", P("deep", "deep 7 00012 1\r") && a == 12 && v == 1 && P("back", "back 8 99999 4000000000") && a == 99999 && v == 4000000000u && !P("deep", "back 8 1 1") && !P("deep", "deep 7 0 1") && !P("deep", "deep 7 1") && !P("deep", "deep 7 1 1 1") && !P("deep", "deep 7 x 1") && !P("deep", "deep 7") && !parseSteps("deep 7 1 1", "deep", &a, &v)); }
    { uint8_t u[64] = {1, 128,0,255,128, 10,200, 0, 0x28, 0x10, 0x02}; ds::State s; // USB: stick up, right stick right, cross, create, touch
      ok("usb", ds::parse(u, 64, false, &s) && s.ly == 32767 && s.lx == 0 && s.rx > 32000 && s.ry == 0 && s.lt == 10 && s.rt == 200 && s.buttons == (0x1000|0x20|ds::TOUCH));
      u[8] = 3; u[9] = 0; u[10] = 0; ok("hat SE", ds::parse(u, 64, false, &s) && s.buttons == (2|8));
      uint8_t b[78] = {0x31, 0, 128,128,128,128, 0,0, 0, 0x88, 0x21, 0}; ok("bt full", ds::parse(b, 78, true, &s) && s.buttons == (0x8000|0x100|0x10) && !s.lx && !s.ly);
      uint8_t c[10] = {1, 0,128,128,128, 0x48, 0x02, 0, 5, 6}; ok("bt basic", ds::parse(c, 10, true, &s) && s.lx == -32768 && s.buttons == (0x2000|0x200) && s.lt == 5 && s.rt == 6);
      ok("short/unknown rejected", !ds::parse(u, 5, false, &s)); }
    { using namespace steer; auto is = [](float a, float b) { return fabsf(wrap(a - b)) < 1e-3f; }; auto K = [](bool* k) { std::string s; for (int i = 0; i < 4; i++) if (k[i]) s += "WSAD"[i]; return s; }; bool k[4]; float q[4];
      bool good = true; for (float a = -3; a < 3; a += .25f) { quatOf(a, q); good &= is(yawOf(q), a); float p[4] = {q[3] * .2f, q[1] * .98f, -q[1] * .2f, q[3] * .98f}; good &= is(yawOf(p), a); } ok("heading of a rotation, also looking down", good); ok("wrap", is(wrap(7), 7 - 2 * PI) && wrap(-PI) > 0);
      ok("turns the short way", is(towards(3, -3, .1f), 3.1f) && is(towards(3.1f, -3.1f, 1), -3.1f) && is(towards(0, 1, 5), 1) && is(towards(0, -1, .25f), -.25f));
      keys(0, k); ok("keys ahead", K(k) == "W"); keys(PI, k); ok("keys back", K(k) == "S"); keys(PI / 2, k); ok("keys right", K(k) == "D"); keys(-PI * .75f, k); ok("keys back left", K(k) == "SA");
      walk(PI, 1, 2, false, k); ok("free: always ahead", K(k) == "W"); walk(PI, 1, 1, true, k); ok("facing the camera's way: as the game", K(k) == "S"); walk(PI / 2, 0, PI / 2, true, k); ok("facing right, stick right", K(k) == "W"); walk(0, 0, PI / 2, true, k); ok("facing right, stick ahead: sideways", K(k) == "A"); ok("ability keys", attack('Q') && attack(1) && !attack('F') && !attack('W') && !attack(9));
      cfg("[Settings]\nFreeCamera=1\nKeepTarget=1\n"); ok("free camera settings", !logs && C.freeCam == 1 && C.keepTarget == 1); cfg(""); ok("the camera is the game's by default, a chosen enemy stays", !C.freeCam && C.keepTarget); }
    printf("%d checks, %d failed\n", checks, fails); return fails != 0;
}
