// swlpad core: controller, mapping and overlay. Loaded, and re-loaded live, by loader.cpp.
#define WIN32_LEAN_AND_MEAN
#define COBJMACROS
#include <windows.h>
#include <mmsystem.h>
#include <xinput.h>
#include <d3d11_1.h>
#include <dxgi.h>
#include <math.h>
#include <stdio.h>
#include <stdarg.h>
#include <string.h>
#include "mapper.h"
#include "settings.h"
#include "click.h"
#include "front.h"
#include "hidpad.h"
#include "xpad.h"
#include "host.h"
#include "pointer.h"
#include "chat.h"
#include "typing.h"
#include "direct.h"
#include "veil.h"
#include "share.h"
#include "zoom.h"
#include "loot.h"
#include "keep.h"
#include "gone.h"
#include "parked.h"
#include "parting.h"
#include "legacy.h"
#include "level.h"
#include "dress.h"
#include "autorun.h"
#include "fresh.h"
#include "place.h"
#include "classic.h"
#include "desk.h"
#include "pickup.h"
#include "wells.h"
#include "marks.h"
#include "names.h"
#include "roll.h"
#include "order.h"
#include "sweep.h"
#include "early.h"
#include "ahead.h"
#include "addons.h"
#include "firstminute.h"
#include "tell.h"
#include "outside.h"
#include "dxfiles.h"
#include "selfcheck.h"
#include "devhand.h"
#include "due.h"
#include "store.h"


static char g_ini[MAX_PATH + 16];
static const Host* g_host; static void (*logf_)(const char*, ...);
static HANDLE g_thread; static volatile LONG g_quit; static DWORD g_started;

// ---------- config ----------
static pad::Config g_cfg; static volatile LONG g_overlay = 1;
static unsigned g_cfgId; // tells the UI to re-read bar.xml, so it goes up only once that is there
static LONG g_barAsked; static void barThere() { static LONG told; if (told == g_barAsked || !store::landed(store::BAR, g_barAsked)) return; told = g_barAsked; const unsigned id = GetTickCount(); g_cfgId = id == g_cfgId ? id + 1 : id; }
static void uiFile(char* out, const char* name) { snprintf(out, MAX_PATH + 64, "%sData\\Gui\\Custom\\Flash\\SwlPad\\%s", g_host->dir, name); }
static bool onDeck() { // the Steam Deck itself: Steam says so, and the kernel. One small file, once
    static const bool is = [] { char v[32] = ""; if (GetEnvironmentVariableA("SteamDeck", v, sizeof v) == 1 && *v == '1') return true; if (addons::onWindows()) return false; const HANDLE h = CreateFileA("\\\\?\\unix\\sys\\devices\\virtual\\dmi\\id\\product_name", GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) return false; DWORD n = 0; *v = 0; ReadFile(h, v, sizeof v - 1, &n, 0); CloseHandle(h); v[n] = 0; return !strncmp(v, "Jupiter", 7) || !strncmp(v, "Galileo", 7); }(); return is; }
static char g_text[32768]; // swlpad.ini as it was read last, see store.h
static void loadConfig(bool all = true) { // all = false: only tell the UI again, the buttons stay as they are
    static char xml[65536], more[40960]; *more = 0; 
#ifdef SWLPAD_VERSION
    strcpy(more, "<V k=\"About.version\" v=\"" SWLPAD_VERSION "\"/>\n");
#endif
    { static const char full = [] { char p[MAX_PATH + 32], c = 0; snprintf(p, sizeof p, "%sswlpad\\fullclient.txt", g_host->dir); if (FILE* f = fopen(p, "rb")) { c = (char)fgetc(f); fclose(f); } return c; }(); if (full == '0') strcat(more, "<V k=\"About.fullClient\" v=\"0\"/>\n"); } // our part of the launcher writes it down (launcherextras.h): the row about fetching then says what it needs
    if (onDeck()) strcat(more, "<V k=\"System.deck\" v=\"1\"/>\n"); int own = (int)strlen(more); if (bars::g_heard) own += snprintf(more + own, sizeof more - own, "<V k=\"Keys.told\" v=\"1\"/>\n"); own += pad::gameKeysXml(bars::g_theirs, more + own, 8192); addons::describe(more + own, sizeof more - own); int len = pad::exportConfig(g_text, xml, sizeof xml, more); // for the Flash UI
    char path[MAX_PATH + 64]; uiFile(path, "bar.xml"); g_barAsked = store::file(store::BAR, path, xml, len); if (!all) return;
    static char parts[sizeof g_text]; memcpy(parts, g_text, sizeof parts); pad::parseConfig(parts, &g_cfg, logf_); /* it cuts its text into pieces, and ours is needed whole when an addon changes: without that bar.xml lost every setting then */ if (g_cfg.mode == pad::CONTROLLER) pad::nameKeys(&g_cfg); bars::set(g_cfg.desk); g_overlay = g_cfg.overlay;
    logf_("config loaded: %d layers", g_cfg.layers - 1);
}
static void addonPage(unsigned n, const char* name) { // the UI asks for what an addon says about its settings
    std::string t = addons::page(name, n); if (t.empty()) return; char path[MAX_PATH + 64]; uiFile(path, "addon.xml"); store::file(store::ADDON, path, t.data(), t.size()); // the UI looks for its number in it
}

// ---------- shared state for the overlay ----------
static XINPUT_GAMEPAD g_pad; static volatile LONG g_connected, g_focused, g_layer; static int g_kind; // g_kind: SHAPES or LETTERS, by what was connected last

// ---------- output ----------
static const ULONG_PTR TAG = 0x53574C50; // marks our own events
static void inject(INPUT* i) {
    static int fails; SetLastError(0);
    if (i->type == INPUT_KEYBOARD) i->ki.dwExtraInfo = TAG; else i->mi.dwExtraInfo = TAG;
    const bool counts = i->type == INPUT_KEYBOARD || !(i->mi.dwFlags & (MOUSEEVENTF_MOVE | MOUSEEVENTF_WHEEL)); if (counts) InterlockedIncrement(&typing::g_mine); /* before it goes out, see between() in typing.h */
    if (SendInput(1, i, sizeof *i) != 1) { const DWORD e = GetLastError(); if (counts) InterlockedDecrement(&typing::g_mine); if (fails++ < 5) logf_("SendInput failed, error %lu", e); }
}
static void sendKey(int vk, bool down, int with = 0) { // with: for a key of a hotbar WORN and Shift 1, Ctrl 2, Alt 4, those that belong to it, see g_worn in typing.h. The place on the keyboard carries it, which nobody asks for
    INPUT i = {}; i.type = INPUT_MOUSE; typing::sent(vk);
    switch (vk) {
    case VK_LBUTTON: i.mi.dwFlags = down ? MOUSEEVENTF_LEFTDOWN : MOUSEEVENTF_LEFTUP; break;
    case VK_RBUTTON: i.mi.dwFlags = down ? MOUSEEVENTF_RIGHTDOWN : MOUSEEVENTF_RIGHTUP; break;
    case VK_MBUTTON: i.mi.dwFlags = down ? MOUSEEVENTF_MIDDLEDOWN : MOUSEEVENTF_MIDDLEUP; break;
    case VK_XBUTTON1: case VK_XBUTTON2:
        i.mi.dwFlags = down ? MOUSEEVENTF_XDOWN : MOUSEEVENTF_XUP; i.mi.mouseData = vk == VK_XBUTTON1 ? XBUTTON1 : XBUTTON2; break;
    default:
        i.type = INPUT_KEYBOARD; i.ki.wVk = (WORD)vk; i.ki.wScan = (WORD)(with ? with : MapVirtualKeyW(vk, MAPVK_VK_TO_VSC));
        i.ki.dwFlags = down ? 0 : KEYEVENTF_KEYUP;
        if ((vk >= VK_PRIOR && vk <= VK_DOWN) || vk == VK_INSERT || vk == VK_DELETE || vk == VK_DIVIDE || vk == VK_NUMLOCK)
            i.ki.dwFlags |= KEYEVENTF_EXTENDEDKEY;
    }
    inject(&i);
}
static void wheel(int delta) { INPUT i = {}; i.type = INPUT_MOUSE; i.mi.dwFlags = MOUSEEVENTF_WHEEL; i.mi.mouseData = (DWORD)delta; inject(&i); }
static volatile unsigned char g_held[256]; static unsigned char g_with[256]; // reference counted, so two buttons can share a key
static void hold(int vk, bool down, int slot = -1) { // slot: a key of our hotbars for mouse and keyboard, with the modifiers that belong to it. Each press of those is a press, also while another slot holds the same key
    if (!vk) return; if (down) realpress::g_sprint.down(vk, GetTickCount());
    if (down) { if (g_held[vk]++ == 0 || slot >= 0) { if (g_held[vk] > 1) sendKey(vk, false, g_with[vk]); g_with[vk] = slot >= 0 ? typing::WORN | slot : 0; sendKey(vk, true, g_with[vk]); } }
    else if (g_held[vk] && --g_held[vk] == 0) sendKey(vk, false, g_with[vk]);
}
static bool letter(int vk) { return (vk == VK_SPACE || (vk >= '0' && vk <= 'Z') || (vk >= VK_NUMPAD0 && vk <= VK_DIVIDE) || (vk >= VK_OEM_1 && vk <= VK_OEM_102)) && typing::writes(); } // a key for the game that would be a letter in what somebody writes just now
static bool coreHolds(int vk); static int g_slot = -1; // while a slot of the hotbars presses its key: the modifiers of it
enum { PTR_GAME, PTR_OURS, PTR_NONE }; static volatile LONG g_ptr; // whose pointer is on the screen, see below
static void tapKey(int vk) { hold(vk, true); Sleep(60); hold(vk, false); }
static HWND volatile g_wnd; static int g_wantMenu; static pad::Bind g_press; static bool g_pressing; static pad::Bind g_act; static DWORD g_actAt; static pad::Uses g_used; static bool g_sendNow; static void use(unsigned id) { g_used.add(id, GetTickCount()); g_sendNow = true; } // what the UI carries out for us, items and much else, one per press
static pad::Front g_front; static int g_link; // before the world, and what the UI is told about it
static bool inWorld() { return !g_front.on() && !g_front.gone; } // not while the client loads a zone: it may be rebuilding the tables we look into
static int g_wasd[4] = {'W','S','A','D'}; // the keys we walk with
static int freeShift() { // the client tries every other key that is down together with Shift, and only if none of them means anything, Shift alone: the dodge. So let go of all but walking and the mouse. Returns the last one
    int last = 0; for (int i = 8; i < 256; i++) if (g_held[i] && i != g_wasd[0] && i != g_wasd[1] && i != g_wasd[2] && i != g_wasd[3] && !(i >= VK_SHIFT && i <= VK_MENU) && !(i >= VK_LSHIFT && i <= VK_RMENU)) { g_held[i] = 0; sendKey(i, false, g_with[i]); last = i; } return last;
}
static int g_freed;
static bool g_move[4]; static void go(const bool* want) { for (int i = 0; i < 4; i++) if (want[i] != g_move[i]) { const int vk = !want[i] ? 0 : g_cfg.mode == pad::CONTROLLER ? pad::walkKey(bars::g_theirs, i) : pad::usualOf(pad::gameKey("Movement_Forward") + 1 + i).vk; if (letter(vk)) continue; /* asked again the next time round, so a stick that is still held walks as soon as the line is closed */ g_move[i] = want[i]; if (want[i]) g_wasd[i] = vk; hold(g_wasd[i], want[i]); } } // the walking keys, on the controller thread
static void press(const pad::Bind& b, bool down) { if (down) { if (!b.ctrl && !b.alt && letter(b.vk)) return; if (b.ctrl) hold(VK_LCONTROL, true); if (b.shift) hold(VK_LSHIFT, true); if (b.alt) hold(VK_LMENU, true); hold(b.vk, true); } else { hold(b.vk, false); if (b.alt) hold(VK_LMENU, false); if (b.shift) hold(VK_LSHIFT, false); if (b.ctrl) hold(VK_LCONTROL, false); } }
static void noKey(int i) { // said once for each: a button that does nothing without a word looks broken
    static bool told[pad::GAMEMANY]; if (i < 0 || i >= pad::GAMEMANY || told[i]) return; told[i] = true; addons::notice("No key is set in the game for %s, so this button cannot do it. You can set one in the game's options", pad::kGame[i].what); }
static autorun::Run g_run;
static void ran(int what, const char* why) { static int lines; if (what && lines++ < 100) logf_("autorun: %s, %s", what == autorun::Run::STARTED ? "on" : "off", why); }
static void mapped(int vk, bool down);
static bool inLine(void (*f)(), HWND w) { return typing::comes(w) && order::put(0, true, f, typing::g_mine); } // on the client's thread, behind whatever we have pressed so far
static void dodge(bool down) { // R1, with a controller. Directly if we know how, otherwise with the key that the game has for it
    static pad::Bind held; if (!down) { if (held.vk) press(held, false); held = {}; return; } if (typing::writes()) return; /* somebody writes in a text field of the game, which would get the key */ g_freed = 0; if (inWorld() && roll::press(legacy::g_out, legacy::g_stick, g_wnd, inLine)) return;
    pad::Bind b; int way = pad::rollWay(bars::g_theirs, false, &b); if (way == pad::NOROLL) { noKey(pad::gameKey("Movement_Dodge")); return; } if (held.vk) press(held, false);
    g_freed = freeShift(); bool to[4]; if (!typing::g_pointer && legacy::dodge(to)) go(to); held = b; press(b, true);
}
static bool give(int i, bool down) { // a command of the game without a key. false: a key has to do, also when the player wants it so (DirectCommands=0)
    if (!down) return order::send(i, false, typing::g_mine); if (!order::can(i) || !typing::comes(g_wnd) || !inWorld() || !(pad::straight(i) || (g_cfg.hotbars() && i == pad::gameKey("Movement_Dodge")))) return false; /* with a controller the dodge has its own way, see dodge() */ if (typing::writes()) return true; /* somebody writes in a text field of the game: a key would only be a letter there */ if (!order::send(i, true, typing::g_mine)) return false; if (static const int sprint = pad::gameKey("Movement_SprintToggle"); i == sprint) realpress::g_sprint.at = due::stamp(GetTickCount()); return true; }
static bool tap(int i) { if (!give(i, true)) return false; give(i, false); if (i == pad::gameKey("ActionModeTargeting_Use")) loot::g_usedAt = GetTickCount(); return true; }
static struct { pad::Bind b; int n, way; } g_asked[128]; // what went out for each command of the game, which is what has to be let go of
static void command(int as, bool down) { // a button that stands for a command of the game, see names.h
    const int i = (as & ~pad::SURE) - 1; if (i == pad::gameKey("Movement_Dodge") && as & pad::SURE) { dodge(down); return; } auto& a = g_asked[i & 127]; const pad::Bind own = pad::usualOf(as);
    if (down) {
        const bool first = !a.n; if (first) { a.way = pad::realKey(bars::g_theirs, as, &a.b); if ((as & pad::SURE || a.way != pad::OWN) && pad::straight(i) && order::can(i)) { if (steer::attack(own.vk) && !own.shift && !own.ctrl && !own.alt && !typing::g_pointer) legacy::attack(); /* before it goes out */ if (give(i, true)) a.way = pad::STRAIGHT; } } a.n++; /* a key of the player's own in the file stays a key */ if (a.way == pad::STRAIGHT && !first) return;
        if (a.way == pad::NOTHING) { if (i < 6) mapped(pad::ABILITY1 + i, true); else noKey(i); return; }
        if (a.way == pad::REAL || a.way == pad::STRAIGHT) { if (a.way == pad::REAL && steer::attack(own.vk) && !own.shift && !own.ctrl && !own.alt && !typing::g_pointer) legacy::attack(); if (own.vk == 'F' && !own.ctrl) { loot::g_usedAt = GetTickCount(); if (g_cfg.tabTarget) { use(8); } } if (a.way == pad::STRAIGHT) return; if (a.b.shift || a.b.vk == VK_LSHIFT) g_freed = freeShift(); press(a.b, true); return; } // as mapped() does it for the usual keys
    } else { if (!a.n) return; a.n--; if (a.way == pad::NOTHING) return; if (a.way == pad::STRAIGHT) { if (!a.n) give(i, false); return; } if (a.way == pad::REAL) { press(a.b, false); return; } }
    if (down) { if (a.b.shift) mapped(VK_LSHIFT, true); if (a.b.ctrl) mapped(VK_LCONTROL, true); if (a.b.alt) mapped(VK_LMENU, true); mapped(a.b.vk, true); } else { mapped(a.b.vk, false); if (a.b.alt) mapped(VK_LMENU, false); if (a.b.ctrl) mapped(VK_LCONTROL, false); if (a.b.shift) mapped(VK_LSHIFT, false); }
}
static bool attacks() { for (int i = 0; i < 8; i++) if (g_asked[i].n && (g_asked[i].way == pad::REAL || g_asked[i].way == pad::STRAIGHT)) return true; return false; } // an ability is held by another key than the usual one
static bool tapCommand(const pad::Bind& b) { // one tap of the game's key for what usually has this one. false: that is no command of the game
    int as = pad::nameOf(b); if (!as) return false; if (tap(as - 1)) return true; if (g_cfg.mode != pad::CONTROLLER) return false; pad::Bind k; if (pad::realKey(bars::g_theirs, as | pad::SURE, &k) == pad::NOTHING) { noKey(as - 1); return true; } press(k, true); Sleep(60); press(k, false); return true; }
static pad::Pause g_pause; // of our commands on slots
static void sprintSlot() { // on and off in turn. 43: on now, 44: off now; SwlPadOwn and SwlPadDesk do the rest. Off works at once, on waits for the pause
    const bool on = store::number("Addons", "sprint", 0) != 0; if (!g_pause.may(pad::Pause::SPRINT, GetTickCount(), on)) return;
    if (!on) addons::again("sprint"); const pad::Change c = {"Addons", "sprint", {(char)(on ? '0' : '1')}}; store::want(&c, 1); use(on ? 44 : 43);
}
static void followSlot(int begins) { // 9: after your target, 45: after them or somebody near of your group; 46: it has ended. While it goes on any press ends it, so this one must not begin it anew
    const bool on = addons::g_following || (addons::g_followEnd && GetTickCount() - addons::g_followEnd <= 700); if (!g_pause.may(pad::Pause::FOLLOWS, GetTickCount(), on)) return;
    if (addons::g_following) addons::typed("padfollow", "stop"); use(on ? 46 : begins);
}
static void mapped(int vk, bool down) { // Mapper output
    if (vk > pad::COMMANDS && vk < pad::COMMANDS + 256) { command(vk - pad::COMMANDS, down); return; }
    if (vk == VK_MBUTTON && g_cfg.autoRun && !typing::g_pointer) { if (down) ran(g_run.toggle(), "its button"); return; } // the game's key for it, which nobody can look at
    if (vk == VK_LSHIFT && down) { g_freed = freeShift(); bool way[4]; if (!typing::g_pointer && legacy::dodge(way)) go(way); }
    if (down && vk < 0x100 && steer::attack(vk) && !typing::g_pointer) legacy::attack();
    if (vk == 'F' && down) loot::g_usedAt = GetTickCount();
    if (vk == VK_RETURN && typing::g_ours && typing::g_ready && !typing::g_pointer && typing::g_field != 1) { if (down && !typing::g_on) typing::open(L"", 0, "controller"); return; } // Enter would open the game's own line, which is hidden
    if (vk == pad::DODGE) { mapped(VK_LSHIFT, down); return; } if (vk >= pad::ABILITY1 && vk < pad::NOKEY && inWorld() && !typing::writes() && typing::comes(g_wnd) && order::send(vk - pad::ABILITY1, true, typing::g_mine)) { order::send(vk - pad::ABILITY1, false, typing::g_mine); return; } if (vk >= pad::ABILITY1 && vk <= pad::NOKEY) { use(13 + vk - pad::ABILITY1); return; } // 13 to 18: the game has no key for this ability, so the UI uses it as a click on the game's bar does. 19: nor for this, and there is no other way
    if (vk < 0x100) { if (down && g_slot < 0 && letter(vk)) return; hold(vk, down, g_slot); if (vk == 'F' && down && g_cfg.tabTarget) { use(8); } } // the game's key needs the reticle on somebody; the UI does it for the chosen target
    else if (vk == pad::WHEELUP || vk == pad::WHEELDOWN) { bool in = vk == pad::WHEELUP; if (typing::g_pointer || !(inWorld() && zoom::nudge(in ? -1.f : 1.f))) wheel(in ? WHEEL_DELTA : -WHEEL_DELTA); } // with a pointer it scrolls windows
    else if (vk == pad::OVERLAY) g_overlay = !g_overlay; else if (vk == pad::MENU) g_wantMenu = 1; else if (vk == pad::BAGS) g_wantMenu = 2; else if (vk == pad::MAINMENU) g_wantMenu = 3;
    else if (vk == pad::QUESTS) g_wantMenu = 4; else if (vk == pad::TRACKER) g_wantMenu = 5; else if (vk == pad::TELEPORT) g_wantMenu = 6; else if (vk == pad::GEAR) g_wantMenu = 7; else if (vk == pad::SKILLS) g_wantMenu = 8;
    else if (vk == pad::RECALL) { use(1); } // id 1: the UI casts the teleport to Agartha
    else if (vk >= pad::TARGETPREV && vk <= pad::PARTYNEXT) { use(2 + vk - pad::TARGETPREV); } // 2 to 7, see SwlPadTarget.use
    else if (vk == pad::CHAT) g_wantMenu = 15; else if (vk == pad::MAPWINDOW) g_wantMenu = pad::Menu::MAP; else if (vk == pad::WRITE) { if (typing::g_ours && typing::g_ready) typing::open(L"", 0, "controller"); else tapKey(VK_RETURN); }
    else if (vk == pad::FOCUS) g_wantMenu = 5; // the touchpad then goes on through the parts of the HUD, see SwlPadBar.RING
    else if (vk == pad::PETS) g_wantMenu = 22;
    else if (vk == pad::PLAYERPREV || vk == pad::PLAYERNEXT) { use(10 + vk - pad::PLAYERPREV); } // SwlPadTarget.step, players only
    else if (vk == pad::FOLLOW || vk == pad::CMDFOLLOW) followSlot(vk == pad::FOLLOW ? 9 : 45); else if (vk == pad::CMDSPRINT) sprintSlot();
    else if (vk >= pad::CMDMARK && vk <= pad::CMDCOST) { // 40 to 42 (12 and on are clicks, SwlPadDeskTarget): SwlPadAction.command shows the pause, SwlPadBar begins to measure at 42
        if (!g_pause.may(vk - pad::CMDMARK, GetTickCount())) return; if (vk != pad::CMDCOST && !addons::typed("perf", vk == pad::CMDMARK ? "mark" : "")) { if (vk == pad::CMDMARK) addons::marked("perf", "mark"); addons::addLine(vk == pad::CMDMARK ? "Perf is off, so nothing is kept of this moment. Main menu > Addons switches it on." : "Perf is off, so this does nothing. Main menu > Addons switches it on.", 0); return; } use(40 + vk - pad::CMDMARK); }
    else if (vk >= pad::TAG && vk < pad::ITEM) { use((unsigned)(vk - pad::TAG) + 0x40000000u); } // above every bag item, see SwlPadPets.TAGS
    else if (vk >= pad::ITEM) { use((unsigned)(vk - pad::ITEM)); }
}
static void releaseAll() {
    for (int i = 0; i < 256; i++) if (g_held[i]) { g_held[i] = 0; sendKey(i, false, g_with[i]); }
}

// ---------- talking to the Flash UI ----------
static volatile LONG g_picW, g_picH; static HWND volatile g_picWnd; // the picture and its window
static void jumps(uint32_t& btn, bool stick, uint32_t tick) { // way 2 on the login screens, only while our clip has not spoken
    static pad::Hops hop; static int was = -2, lines, way; if (g_front.asks() || g_front.told == 2) { if (way != 1) { way = 1; logf_("login way 1, our own clip: has the controller, way 2 rests"); } hop.off(); return; }
    int st = early::state(); if (st != was) { was = st; if (lines++ < 60) logf_("login: the client's state is %d", st); }
    static const int arrow[4] = {VK_UP, VK_DOWN, VK_LEFT, VK_RIGHT}; for (int i = 0; i < 4; i++) { const pad::Bind& b = g_cfg.front.tap[i]; if (b.vk != arrow[i] || b.shift || b.ctrl || b.alt || g_cfg.front.hold[i].vk) st = -1; } // the player's own keys on the d-pad go first
    POINT p, o = {}; RECT c; int w = g_picW, h = g_picH; HWND wnd = g_picWnd; if (!wnd || w <= 0 || h <= 0 || !GetCursorPos(&p) || !ClientToScreen(wnd, &o) || !GetClientRect(wnd, &c) || c.right <= 0 || c.bottom <= 0) { hop.off(); return; }
    int to = hop.step(btn, stick, st, early::steam(), w, h, MulDiv(p.x - o.x, w, c.right), MulDiv(p.y - o.y, h, c.bottom), tick); if (to < 0) return;
    if (way != 2) { way = 2; logf_("login way 2, d-pad to the game's buttons: in use, state %d, picture %dx%d, Steam %d", st, w, h, early::steam()); }
    int vw = GetSystemMetrics(SM_CXVIRTUALSCREEN), vh = GetSystemMetrics(SM_CYVIRTUALSCREEN); if (vw <= 0 || vh <= 0) return; int x = o.x + MulDiv(hop.at[to].x, c.right, w) - GetSystemMetrics(SM_XVIRTUALSCREEN), y = o.y + MulDiv(hop.at[to].y, c.bottom, h) - GetSystemMetrics(SM_YVIRTUALSCREEN);
    INPUT i = {}; i.type = INPUT_MOUSE; i.mi.dwFlags = MOUSEEVENTF_MOVE | MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK; i.mi.dx = (LONG)(((long long)x * 65536 + 32768) / vw); i.mi.dy = (LONG)(((long long)y * 65536 + 32768) / vh); inject(&i);
}
static int g_stick; // how far our stick has pushed the pointer, for the lines below
static void watchPointer(uint32_t tick) { // character creation: what happens to the pointer, as somebody seems to hold it in the middle (docs/login.md). Once a second if there was anything, 40 lines at most
    static DWORD next, re; static POINT was; static int moved, puts, down, ours, lines; static bool open; bool in = g_front.told == 5 || (g_front.told == 2 && early::state() == 12); POINT p; if (lines >= 40 || !GetCursorPos(&p)) return;
    if (!in) { open = false; return; } DWORD r = *g_host->lastRecentre; if (!open) { open = true; next = tick + 1000; re = r; was = p; moved = puts = down = ours = g_stick = 0; }
    moved += abs(p.x - was.x) + abs(p.y - was.y); was = p; if (r != re) { re = r; puts++; } if (GetAsyncKeyState(VK_LBUTTON) & 0x8000) down |= 1; if (GetAsyncKeyState(VK_RBUTTON) & 0x8000) down |= 2; if (g_held[VK_LBUTTON] || g_held[VK_RBUTTON]) ours = 1;
    if (!due::at(tick, next)) return; next = tick + 1000; if (!moved && !puts && !down) return;
    HWND wnd = g_picWnd; RECT c = {}, k = {}; POINT o = {}; if (wnd) { GetClientRect(wnd, &c); ClientToScreen(wnd, &o); } GetClipCursor(&k); lines++;
    logf_("creation: pointer at %ld,%ld of %ldx%ld, moved %d (our stick %d), put somewhere by the client %d times, mouse button %d%s, shown %d, confined to %ldx%ld at %ld,%ld, front %d %s", p.x - o.x, p.y - o.y, c.right, c.bottom, moved, g_stick, puts, down, ours ? " (ours)" : "", (int)cursor::shown(), k.right - k.left, k.bottom - k.top, k.left - o.x, k.top - o.y, g_front.told, g_link == 2 ? "marks" : "pointer");
    moved = puts = down = ours = g_stick = 0;
}
static volatile LONG g_touches, g_screen; // for addons: buttons pressed and the left stick used, so far; the screen of ours that has the buttons
static int live(const char* k) { return !strcmp(k, "input") ? (int)(g_touches & 0x7FFFFFFF) : !strcmp(k, "screen") ? (int)g_screen : !strcmp(k, "pointer") ? (int)cursor::shown() : !strcmp(k, "world") ? (int)inWorld() : !strcmp(k, "chatlines") ? (int)(chat::g_count & 0x7FFFFFFF) : !strcmp(k, "sweeps") ? (int)sweep::g_done : !strcmp(k, "sweepat") ? (int)(sweep::g_doneAt & 0x7FFFFFFF) : !strcmp(k, "sweepus") ? (int)sweep::g_doneUs : !strcmp(k, "login") ? (int)(early::state() == 1 || early::state() == 6) : !strcmp(k, "marks") ? (int)addons::g_marks : !strcmp(k, "fightage") ? due::since(GetTickCount(), realpress::g_fight) : -1; } // login: the login screen or the list of characters
static volatile DWORD g_padAt; static volatile LONG g_padUsed; // when anything of the controller was used last
static void devFacts(dev::Facts* f) { // from other threads, only to look
    DWORD p = 0; GetWindowThreadProcessId(GetForegroundWindow(), &p); f->front = p == GetCurrentProcessId(); f->login = g_front.on(); f->world = inWorld(); f->mode = g_cfg.mode; f->screen = (int)g_screen; f->pointer = cursor::shown(); f->typing = typing::g_on != 0; f->padAt = g_padAt; f->padUsed = g_padUsed != 0;
    f->moving = g_run.on || addons::g_following || (GetAsyncKeyState(VK_LBUTTON) < 0 && GetAsyncKeyState(VK_RBUTTON) < 0); for (int k : {'W', 'A', 'S', 'D'}) f->moving |= GetAsyncKeyState(k) < 0; for (bool m : g_move) f->moving |= m; // the controller walks with these keys, or with those the player has for it
}
static volatile LONG g_reloadAsk; static void toSmall(const char* s, int id) { addons::addLine(s, id); } /* an order of the director for the small interface */ static void devReload(bool go) { InterlockedExchange(&g_reloadAsk, go ? 1 : 2); } // 1: tools/dev wants the UI anew, 2: not after all
static bool devMode(int m) { pad::Change c = {"Settings", "Mode", ""}; snprintf(c.val, sizeof c.val, "%d", m); store::want(&c, 1); return true; } // for tools/dev: saved as whatever the UI sets
static void touches(uint32_t btn, bool stick) { // without L1, L2, R2 and the right stick: by themselves they choose a side of the hotbar or turn the camera
    static uint32_t was; static bool out; realpress::buttons(GetTickCount(), btn); if (btn || stick) { g_padAt = GetTickCount(); g_padUsed = 1; } btn &= ~(1u << pad::LB | 1u << pad::LT | 1u << pad::RT); if ((btn & ~was) || (stick && !out)) InterlockedIncrement(&g_touches); was = btn; out = stick;
}
static int g_page; // of the hotbar
static unsigned g_hit; // presses on the hotbar: a count times 64 plus the place
static unsigned g_entered; // what became of the last Enter the UI has asked for, for state.xml
static pad::PickUp g_pick; // with mouse and keyboard: whether somebody presses a button of a controller
static void sendState(int side, const pad::Menu& menu) { // written only when something changed
    g_screen = menu.light ? 0 : menu.open;
    static unsigned told, given; static LONG ticket; unsigned line = addons::g_line; if (line != given) { // first the lines, then the number that makes the UI read them
        static char xml[8192]; char p[MAX_PATH + 64]; int len = addons::lines(xml, sizeof xml); uiFile(p, "say.xml"); given = line; ticket = store::file(store::SAY, p, xml, len); }
    if (told != given && store::landed(store::SAY, ticket)) told = given; barThere(); if (store::second()) return; // state.xml belongs to the other game
    g_sendNow = false; static char was[560]; char s[560]; int n; pad::writeState(s, sizeof s, side, menu, g_cfgId, g_used.count, g_used.last(), told, chat::g_told, typing::state(), typing::publish(), g_hit, g_link, direct::report(), g_page, place::g_who.up, mouse::told(GetTickCount()), hand::g_stage.live, early::shaders(GetTickCount()), pad::pictures(g_cfg.pictures, g_kind), g_pick.told(g_connected), marks::g_told, g_entered); if (!strcmp(s, was)) return;
    char path[MAX_PATH + 64]; uiFile(path, "state.xml");
    HANDLE h = CreateFileA(path, GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_ALWAYS, 0, 0);
    if (h == INVALID_HANDLE_VALUE) return; // busy or UI not installed: try again next time round
    static unsigned serial = GetTickCount(); char all[560], before[48]; g_used.before(before, sizeof before); n = pad::numbered(all, sizeof all, s, ++serial, before); // not from 0: a new core must not begin where the UI has just been
    DWORD w; if (n < (int)sizeof all && WriteFile(h, all, n, &w, 0) && w == (DWORD)n) { SetEndOfFile(h); strcpy(was, s); } CloseHandle(h);
}
static HANDLE g_tail = INVALID_HANDLE_VALUE; // ClientLog.txt, open only while the menu is in use
static void findFront() { // where the game is, from what this session's log says so far: a new core may start in the middle of it
    FILETIME made, x, y, z, wrote; if (!GetProcessTimes(GetCurrentProcess(), &made, &x, &y, &z) || !GetFileTime(g_tail, 0, 0, &wrote) || CompareFileTime(&wrote, &made) < 0) return; // the last session's
    static char buf[16384], line[256]; int n = 0; DWORD got; while (ReadFile(g_tail, buf, sizeof buf, &got, 0) && got) for (DWORD i = 0; i < got; i++) {
        if (buf[i] != '\n') { if (n < (int)sizeof line - 1) line[n++] = buf[i]; continue; } line[n] = 0; n = 0; g_front.line(pad::parseFront(line)); }
}
// ---------- a new UI was installed ----------
static fresh::Wish g_wish; static fresh::Reload g_fresh; static DWORD g_outAt; // when the client was last not in the world
static uint64_t uiStamp() { char p[MAX_PATH + 64]; uiFile(p, "SwlPadBar.swf"); WIN32_FILE_ATTRIBUTE_DATA a; return GetFileAttributesExA(p, GetFileExInfoStandard, &a) ? (uint64_t)a.ftLastWriteTime.dwHighDateTime << 32 | a.ftLastWriteTime.dwLowDateTime : 0; }
static void remember() { char b[24]; snprintf(b, sizeof b, "%llx", (unsigned long long)g_fresh.running); SetEnvironmentVariableA("SWLPAD_UI", b); }
static void freshStart() { char b[24]; addons::g_mayNotice = store::number("Settings", "Notices", 1) != 0; g_fresh.look(uiStamp(), GetTickCount()); if (GetEnvironmentVariableA("SWLPAD_UI", b, sizeof b)) { g_fresh.running = strtoull(b, 0, 16); addons::notice("Controller core updated"); } else { g_fresh.loaded(); remember(); } }
static void uiStarted() { // the UI has said so in the log
    static bool before; g_fresh.look(uiStamp(), GetTickCount()); bool asked = g_fresh.waiting, news = g_fresh.news(); g_fresh.loaded(); remember(); if (asked || news || (before && GetTickCount() - g_outAt > 8000)) addons::notice(news ? "Controller UI updated and reloaded" : "Controller UI reloaded"); before = true;
}
static void freshStep(const char* busy, DWORD tick) { // busy: why not now, 0 if nothing speaks against it
    static DWORD next; if (due::at(tick, next)) { next = tick + 500; g_fresh.look(uiStamp(), tick); } static const char* told; if (!g_fresh.news()) told = 0; else if (busy && busy != told) { static int lines; if (lines++ < 60) logf_("new UI: not now, %s", busy); told = busy; }
    addons::g_mayNotice = g_cfg.notices != 0; int w = g_fresh.step(g_cfg.autoReload != 0, !busy, tick); if (w == fresh::WAITS) addons::notice("New controller UI: it loads as soon as you stand still"); else if (w == fresh::FAILED) addons::notice("The controller UI did not reload. Type /reloadui");
    else if (w == fresh::PRESS) { logf_("new UI: reloading"); g_press = {}; g_press.vk = VK_F1; g_press.ctrl = g_press.shift = true; g_pressing = true; }
}
static void tailOpen() {
    static DWORD next; static bool told; DWORD now = GetTickCount();
    if (g_tail != INVALID_HANDLE_VALUE) { // the client may start the file over
        if (due::at(now, next)) { next = now + 1000; DWORD at = SetFilePointer(g_tail, 0, 0, FILE_CURRENT); if (GetFileSize(g_tail, 0) < at) SetFilePointer(g_tail, 0, 0, FILE_BEGIN); }
        return;
    }
    if (!due::at(now, next)) return; next = now + 1000;
    char p[MAX_PATH + 16]; snprintf(p, sizeof p, "%sClientLog.txt", g_host->dir);
    g_tail = CreateFileA(p, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0);
    if (g_tail == INVALID_HANDLE_VALUE) { if (!told) logf_("menu: cannot read ClientLog.txt (%lu)", GetLastError()); told = true; } else { findFront(); SetFilePointer(g_tail, 0, 0, FILE_END); }
}
static void tailClose() { if (g_tail != INVALID_HANDLE_VALUE) CloseHandle(g_tail); g_tail = INVALID_HANDLE_VALUE; }
static click::Clicks g_clicks;
static unsigned g_uiLines; // has our interface of the world been heard? One is enough
static void heard(const char* u) { // a line of our interface. What the login screens say does not count: another window of ours, which works without the one in the world
    if (!strncmp(u, "started, potion icon", 20)) session::mark(session::find(), steps::UI, 1); else if (!strncmp(u, "small: started", 14)) session::mark(session::find(), steps::UI, 2); if (!g_uiLines && strncmp(u, "login screens", 13) && strncmp(u, "front ", 6) && !strstr(u, " shaderwait=")) g_uiLines = 1; }
static void tailApply(pad::Menu& menu) {
    static char line[2048]; static int n; static bool skip; char buf[4096]; DWORD got; enum { MOST = 160 }; static pad::Change c[MOST]; int nc = 0; bool keyNews = false; // a whole tab of settings can come at once
    DWORD pid = 0; GetWindowThreadProcessId(GetForegroundWindow(), &pid); bool front = pid == GetCurrentProcessId(); // g_focused is only known with a controller
    if (g_tail == INVALID_HANDLE_VALUE) return;
    while (nc < MOST && ReadFile(g_tail, buf, sizeof buf, &got, 0) && got) for (DWORD i = 0; i < got; i++) {
        if (buf[i] != '\n') { if (n < (int)sizeof line - 1) line[n++] = buf[i]; else skip = true; continue; }
        line[n] = 0; if (const char* u = skip ? 0 : pad::uiLine(line)) heard(u); if (const char* u = skip || !g_wish.on ? 0 : pad::uiLine(line); u && (!strncmp(u, "started, potion icon", 20) || !strncmp(u, "small: started", 14)) && g_wish.loaded()) dev::reloaded(""); if (!skip && dev::line(line)) { n = 0; continue; } if (const char* m = skip ? 0 : pad::uiCommand(line, "meter")) { addons::meter(m); n = 0; continue; } if (const char* m = skip ? 0 : pad::uiCommand(line, "big")) { logf_("big %.*s", (int)strcspn(m, "\r\n"), m); n = 0; continue; } /* SwlPadBig: written as it is, in every way of playing */ if (n > 511) skip = true; /* longer ones are only for the one before */ if (g_cfg.mode != pad::CONTROLLER && !(g_cfg.hotbars() ? pad::deskLine(line) : pad::nativeLine(line))) skip = true; if (!skip && hand::g_stage.line(line, menu, GetTickCount())) { n = 0; continue; } if (!skip) { int f = pad::parseFront(line); g_front.line(f); if (f >= 0) menu.deep = menu.want = false; if (f > 0) menu.beside = false; } pad::Bind b; if (int to = skip ? 0 : pad::parseScreen(line); to && (to == pad::SMALL) == (g_cfg.mode != pad::CONTROLLER)) { if (!menu.open || menu.light) g_wantMenu = to; else if (to == pad::Menu::MAP) menu.takeMap(); } // the map takes over from another screen: it needs the sticks
        if (unsigned at, v; !skip && pad::parseSteps(line, "felt", &v, &at)) motors::click(g_clicks.told(menu, at, v));
        if (unsigned at, v; !skip && menu.open == pad::Menu::RUMBLES && pad::parseSteps(line, "shake", &at, &v) && at == menu.opening()) { static const AddonRumble TRY[] = {{180, 255, 50}, {0, 0, 120}, {255, 230, 60}, {0, 0, 120}, {255, 255, 180}, {200, 110, 120}, {110, 50, 120}}; static const AddonHost own = {}; logf_("rumble: to try it%s", motors::offer(&own, TRY, sizeof TRY / sizeof *TRY) ? "" : ", but there is no controller that can"); } // "Try it" of the question, also while the addon is off
        if (unsigned at, v; !skip && menu.open == dress::SCREEN) { if (pad::parseSteps(line, "view", &at, &v) && at == menu.opening()) dress::view(v); else if (pad::parseSteps(line, "move", &at, &v) && at == menu.opening()) dress::by(v); } // the dressing room's camera
        if (unsigned at, v; !skip && menu.open) { if (pad::parseSteps(line, "deep", &at, &v)) menu.setDeep(at, v); else if (pad::parseSteps(line, "back", &at, &v)) menu.answer(at, v); else if (pad::parseSteps(line, "now", &at, &v)) menu.moved(at, v); }
        if (!skip && menu.open == 3 && pad::parseQuit(line)) { HWND w = g_wnd; DWORD p = 0; if (!w) { w = GetForegroundWindow(); GetWindowThreadProcessId(w, &p); if (p != GetCurrentProcessId()) w = 0; } logf_(w ? "exit game: asked the window to close" : "exit game: no window found"); if (w) PostMessageA(w, WM_CLOSE, 0, 0); menu.hide(); }
        if (!skip && menu.open && pad::parsePress(line, &b)) { g_press = b; g_pressing = true; menu.hide(); }
        if (!skip && (!menu.open || menu.light) && front && !(g_cfg.frontEnd && g_front.on()) && pad::parseAct(line, &b) && realpress::allowed(realpress::ACT, GetTickCount(), typing::g_ready, logf_)) { g_act = b; g_actAt = GetTickCount(); }
        if (!skip && strstr(line, "SwlPad - started, potion icon")) uiStarted();
        char dk[24], dv[128]; if (!skip && pad::parseData(line, dk, sizeof dk, dv, sizeof dv)) { addons::setData(dk, dv); realpress::fight(dk, GetTickCount()); }
        if ((g_cfg.hotbars() || g_cfg.mode == pad::CONTROLLER) && !skip) { if (int v = g_cfg.hotbars() ? pad::parseAsking(line) : -1; v >= 0) { bars::g_asked = 0; bars::g_asks = v; } if (int k = bars::told(line, g_wnd); k >= 0) { if (k || !bars::g_heard) keyNews = true; bars::g_heard = true; } }
        if (int v = skip ? -1 : pad::parseBeside(line); v >= 0) menu.beside = v;
        if (int h = skip ? -1 : pad::parseHidden(line); h >= 0) { typing::g_ours = h >= 2 && chat::g_slot && typing::g_ready; veil::told(); } // so the UI learns whether there is a typing bar at all
        if (static bool probe; !skip && g_cfg.mode == pad::CONTROLLER && pad::parseProbe(line)) probe = true; else if (const bool ours = !skip && g_cfg.mode == pad::CONTROLLER && pad::parseEnter(line); ours || (!skip && g_cfg.mode != pad::CONTROLLER && pad::parseFollow(line) && addons::runs("follow"))) { // the UI hears in any case what became of it: a line that somebody has written is not lost without a word
            static DWORD at; const bool may = (!menu.open || menu.light || !pad::Menu::asks(menu.open)) && front && !typing::g_on && !(g_cfg.frontEnd && g_front.on()) && GetTickCount() - at > 200 && (direct::g_held == 1 /* a line of ours waits for it, and that has been looked at already */ || (ours && typing::finished()) || realpress::allowed(ours && probe ? realpress::PROBE : realpress::ENTER, GetTickCount(), typing::g_ready, logf_));
            static int told; if (told++ < 30) logf_(may ? "chat: Enter for a line of ours" : "chat: no Enter for a line of ours"); if (may) { tapKey(VK_RETURN); at = GetTickCount(); } if (ours) { g_entered = pad::entered(line, may); probe = false; } }
        if (char o[128]; !skip && (!menu.open || menu.light) && typing::g_ours && typing::g_ready && pad::parseType(line, o, sizeof o)) { wchar_t w[128]; if (MultiByteToWideChar(CP_UTF8, 0, o, -1, w, 128)) typing::begin(w); }
        if (char o[256]; !skip && (!menu.open || !pad::Menu::asks(menu.open)) && typing::g_ours && typing::g_ready && pad::parseInsert(line, o, sizeof o)) { wchar_t w[256]; if (MultiByteToWideChar(CP_UTF8, 0, o, -1, w, 256)) typing::insert(w); }
        if (unsigned id; !skip) if (const int w = pad::parseChatLine(line, &id)) typing::answer(id, w == 2);
        if (int f = skip ? -1 : pad::parseChatFocus(line); f == 4) { if (typing::g_ours && !typing::g_on) { typing::open(L"", 0, "mouse"); if (menu.open == 15) menu.hide(); } } else if (f == 5) typing::leave(); else if (f >= 0) { typing::g_field = f & 1; typing::g_replies = f & 2; }
        if (int a[4]; !skip && pad::parseChatArea(line, a)) { for (int i = 0; i < 4; i++) typing::g_area[i] = a[i]; static int told; if (told++ < 30) logf_("chat: our window covers %d,%d to %d,%d of 10000", a[0], a[1], a[2], a[3]); }
        if (unsigned n, v; !skip && pad::parseWell(line, "wells", &n, &v)) { if (inWorld() && !store::second()) wells::ask(n, (int)v); } else if (!skip && front && pad::parseWell(line, "travel", &n, &v)) { if (inWorld() && realpress::allowed(realpress::TRAVEL, GetTickCount(), typing::g_ready, logf_)) wells::travel(v); } else if (int place = skip ? -1 : pad::parseMarks(line); place >= 0 && !store::second()) marks::ask(place);
        if (unsigned n; !skip && pad::parseAddon(line, &n, dk, sizeof dk)) addonPage(n, dk);
        int dx, dy, lk = skip || menu.open || !g_cfg.tabTarget || g_ptr != PTR_GAME ? 0 : pad::parseLook(line, &dx, &dy);
        if (lk == 1) { INPUT i = {}; i.type = INPUT_MOUSE; i.mi.dx = dx; i.mi.dy = dy; i.mi.dwFlags = MOUSEEVENTF_MOVE; inject(&i); } else if (lk == 2) { pad::Bind use = {}; use.vk = 'F'; tapCommand(use); }
        if (int id = skip ? 0 : pad::parseChat(line, dv, sizeof dv)) addons::command(id, dv);
        if (!skip && nc < MOST && pad::parseCommand(line, &c[nc])) { if (pad::ieq(c[nc].sec, "Addon")) addons::setOption(c[nc].key, c[nc].val); else { if (pad::ieq(c[nc].sec, "Addons") && atoi(c[nc].val)) addons::again(c[nc].key); nc++; } } n = 0; skip = false;
    }
    if (keyNews) { auto code = [](const char* id, int usual) { const auto& g = bars::g_theirs; int i = pad::gameKey(id); if (g.how[i] != pad::GameKeys::TOLD) return usual; const pad::Bind& b = g.key[i]; return !b.vk || b.alt ? 0 : b.vk | (b.shift ? 0x100 : 0) | (b.ctrl ? 0x200 : 0); }; typing::g_reply = code("Chat_FastReply", 'R'); typing::g_tell = code("Chat_FastTell", 'T' | 0x200); realpress::g_sprint.key = code("Movement_SprintToggle", 'X') & 0xFF;
        int odd = 0; for (auto h : bars::g_theirs.how) odd += h == pad::GameKeys::UNREAD; logf_("the keys of the game are known%s", odd ? "" : ", all of them"); if (odd) { std::string s; for (int i = 0; i < pad::GAMEMANY; i++) if (bars::g_theirs.how[i] == pad::GameKeys::UNREAD) s += std::string(" ") + pad::kGame[i].id; logf_("not understood, so the usual key counts:%s", s.c_str()); } loadConfig(false); }
    if (nc) store::want(c, nc);
}

// ---------- our own mouse pointer ----------
// Under XWayland the desktop's pointer does not follow a pointer moved by software, so in pointer mode the game's one is
// blanked and ours is drawn at the position the game sees. Touching the real mouse brings the normal one back.
static volatile bool g_cannotDraw;
static void pokeSlot(void** at, void* v) { DWORD o; if (VirtualProtect(at, sizeof v, PAGE_READWRITE, &o)) { *at = v; VirtualProtect(at, sizeof v, o, &o); } }
static void** importSlot(const char* name) { // where the client keeps the address of a function of USER32
    BYTE* b = (BYTE*)GetModuleHandleA(0); auto nt = (IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew);
    auto& dir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT]; if (!dir.VirtualAddress) return 0;
    for (auto d = (IMAGE_IMPORT_DESCRIPTOR*)(b + dir.VirtualAddress); d->Name; d++) {
        if (_stricmp((char*)b + d->Name, "USER32.dll") || !d->OriginalFirstThunk) continue;
        auto n = (IMAGE_THUNK_DATA*)(b + d->OriginalFirstThunk), a = (IMAGE_THUNK_DATA*)(b + d->FirstThunk);
        for (; n->u1.AddressOfData; n++, a++) if (!IMAGE_SNAP_BY_ORDINAL(n->u1.Ordinal) && !strcmp((char*)((IMAGE_IMPORT_BY_NAME*)(b + n->u1.AddressOfData))->Name, name)) return (void**)&a->u1.Function;
    }
    return 0;
}

// ---------- what the UI asks for ----------
static void pressed() { // a window of the game: one tap of its hotkey, now that the menu is out of the way
    if (!g_pressing) return; g_pressing = false; const pad::Bind& b = g_press;
    if (b.vk == pad::WRITE) { if (typing::g_ours && typing::g_ready) typing::open(L"", 0, "controller"); else tapKey(VK_RETURN); }
    else if (tapCommand(b)) logf_("menu: asked the game for %s", pad::kGame[pad::nameOf(b) - 1].id);
    else if (b.vk < 0x100) { if (b.ctrl) hold(VK_LCONTROL, true); if (b.shift) hold(VK_LSHIFT, true); hold(b.vk, true); Sleep(60); hold(b.vk, false); if (b.shift) hold(VK_LSHIFT, false); if (b.ctrl) hold(VK_LCONTROL, false); logf_("menu: tapped key %02X%s", b.vk, b.shift ? " with shift" : b.ctrl ? " with ctrl" : ""); }
}
static void clicked(bool pointer, int& page) { // a click on the hotbar. With a pointer up, a mouse button would click where the pointer is: on the hotbar again
    if (!g_act.vk) return; pad::Bind b = g_act; g_act = {}; bool click = b.vk == VK_LBUTTON || b.vk == VK_RBUTTON || b.vk == VK_MBUTTON; if (due::age(GetTickCount(), g_actAt) >= 400 || (click && pointer)) return;
    static int lines; if (lines++ < 20) logf_("mouse: a click for key %X", b.vk); if (b.vk >= pad::PAGE1 && b.vk <= pad::PAGE4) page = b.vk - pad::PAGE1; else if (int as = g_cfg.mode == pad::CONTROLLER ? pad::nameOf(b) : 0) { mapped(pad::COMMANDS + (as | pad::SURE), true); Sleep(60); mapped(pad::COMMANDS + (as | pad::SURE), false); } else if (b.vk >= 0x100) mapped(b.vk, true);
    else if (g_cfg.hotbars() && b.vk > 6) { g_slot = b.shift | b.ctrl << 1 | b.alt << 2; mapped(b.vk, true); Sleep(60); mapped(b.vk, false); g_slot = -1; }
    else { if (b.ctrl) hold(VK_LCONTROL, true); if (b.shift) hold(VK_LSHIFT, true); if (b.alt) hold(VK_LMENU, true); mapped(b.vk, true); Sleep(60); mapped(b.vk, false); if (b.alt) hold(VK_LMENU, false); if (b.shift) hold(VK_LSHIFT, false); if (b.ctrl) hold(VK_LCONTROL, false); }
}
// Our hotbars for mouse and keyboard, instead of the game's bar (Mode=1) or beside it (Mode=2 with HotbarTrial=1 and Extra=1): what the keys and clicks of the player ask for, every time round.
static bool g_deskOn; static unsigned char g_went[pad::KeyMap::ALL]; // which command of the game went out for a slot without a key, and 1: that is what has to end, also if the slot has something else by then
static bool deskGive(int slot, bool down) { // false: a key has to do. A key of the game's that was moved goes in the same way
    auto& went = g_went[slot]; if (!down) { if (!went) return false; give(went - 1, false); went = 0; return true; }
    const int i = slot >= pad::KeyMap::OURS ? slot - pad::KeyMap::OURS : pad::nameOf(g_cfg.desk.act[slot]) - 1; if (!give(i, true)) return false; went = (unsigned char)(i + 1); return true; }
static int g_mod; static DWORD g_modUp; static void modUp() { if (g_mod) hold(g_mod, false); g_mod = 0; }
static void deskKey(const pad::Bind& b, bool down) { // the game's own key instead, held for as long as the player holds theirs, as with a button of the controller
    if (b.vk >= 0x100) { if (down) mapped(b.vk, true); return; }
    if (b.vk >= VK_LSHIFT && b.vk <= VK_RMENU) { if (down) { modUp(); mapped(b.vk, true); g_mod = b.vk; g_modUp = GetTickCount() + 60; } return; } // the dodge: a tap, however long the slot's key is held, or Shift would go into every other key
    if (down) modUp(); if (down && b.vk < 3 && (cursor::shown() || classic::g_on)) { mapped(b.vk == VK_LBUTTON ? pad::ABILITY2 : pad::ABILITY4, true); return; } // a click would go to whatever is under the pointer
    if (down && b.vk < 7) { POINT p; if (!GetCursorPos(&p) || !bars::ours(p) || mouse::g_left) { static int lines; if (lines++ < 10) logf_("hotbar: no click sent, the mouse is not over the game"); return; } }
    if (b.vk > 6) { g_slot = b.shift | b.ctrl << 1 | b.alt << 2; mapped(b.vk, down); g_slot = -1; return; } // Shift itself is never sent for Shift+1: alone it is the dodge, and it would meet whatever else is held
    static int with[7]; const bool was = g_held[b.vk]; if (down && !was) { with[b.vk] = b.shift | b.ctrl << 1 | b.alt << 2; if (b.ctrl) hold(VK_LCONTROL, true); if (b.shift) hold(VK_LSHIFT, true); if (b.alt) hold(VK_LMENU, true); } mapped(b.vk, down); if (was && !g_held[b.vk]) { const int w = with[b.vk]; if (w & 4) hold(VK_LMENU, false); if (w & 1) hold(VK_LSHIFT, false); if (w & 2) hold(VK_LCONTROL, false); } // a button of the mouse brings no such thing along, so they are sent
}
static bool deskMouse() { // with ViewButton or NoAttack: does the mouse work as with a hotbar now? Only in the world, in front, and once the UI of this style is there: without it nobody would hear the clicks, so they stay the game's
    const bool may = g_cfg.mode == pad::DESK && typing::g_field >= 0 && inWorld() && bars::front(); mouse::g_tells = may && g_cfg.desk.clickTarget && !classic::g_on; /* there the client knows best who was clicked */ { const auto& d = g_cfg.desk; bool slot = false; for (int i = 0; i < pad::Desk::SLOTS && may && !d.turns(); i++) slot |= d.key[i].vk == VK_LBUTTON || d.key[i].vk == VK_RBUTTON; noattack::update(may && (d.quiet(0) || d.quiet(1) || slot), d.quiet(0), d.quiet(1)); bars::way(noattack::g_on); } return mouse::g_row = may && g_cfg.desk.turns();
}
static void classicStep(bool left, bool right, DWORD tick) { // the mouse as in The Secret World. Only while the UI of this style is there to say how to leave it, and never in the way of somebody who plays with a controller
    static DWORD at; static int part, key; static LONG ups; const auto& d = g_cfg.desk; const bool front = bars::front(); // part: of the click that a short one with the right button becomes. 1: wait for the pointer to be back, 2: the button is down, 3: until the client has dealt with its end, which a long frame can put off. Nothing sleeps here: the keys of the hotbars wait for this thread
    classic::update(g_cfg.mode == pad::DESK && d.classic && typing::g_field >= 0 && inWorld(), d.classicTurn, d.classicDrop && !part, d.classicCast, d.classicClick); // on nothing that click lets nobody go
    const bool tap = classic::step(left, right, front, typing::errand, g_picWnd, tick); if (part && (!classic::g_on || !front)) { if (part == 2) hold(key, false); part = 0; return; }
    if (!part && tap && d.classicTap) { static int lines; if (lines++ < 10) logf_("classic: a short click with the right button talks and opens"); part = 1; at = tick + 10; }
    else if (part && due::reached(tick, at)) {
        if (part == 1) { POINT p; const int far_ = 3 * classic::g_tap.near_; const bool there = GetCursorPos(&p) && abs(p.x - classic::g_tapX) <= far_ && abs(p.y - classic::g_tapY) <= far_;
            if (left || right || mouse::g_circle || (!there && tick - at > 100)) part = 0; /* a press of the player's own came first, an ability waits for its place, or the hand is elsewhere: a window may be there */ else if (there) { key = GetSystemMetrics(SM_SWAPBUTTON) ? VK_RBUTTON : VK_LBUTTON; ups = classic::g_handedUp; hold(key, true); part = 2; at = tick + 40; } }
        else if (part == 2) { hold(key, false); part = 3; at = tick + 1000; } else part = 0; }
    if (part == 3 && classic::g_handedUp != ups) part = 0;
}
static void deskLeave(const char* why) { bars::forget(); for (int i = 0; i < pad::KeyMap::ALL; i++) deskGive(i, false); releaseAll(); uint32_t none = 0; place::step(g_cfg, none, 0, false, g_picWnd, GetTickCount()); mouse::g_circle = false; logf_("hotbar: keys let go, %s", why); }
static void deskStep(pad::Menu& menu, DWORD tick) {
    const bool on = g_cfg.hotbars(); if (on != g_deskOn) { g_deskOn = bars::g_on = on; typing::g_turn = on ? bars::turn : 0; typing::g_clicked = on ? bars::click : 0; typing::g_field = -1; g_act = {}; bars::forget(); if (on) logf_(g_cfg.mode == pad::DESK ? "our hotbars for mouse and keyboard" : "extra hotbars, the game's bar and its keys stay"); else deskLeave("another style"); } if (!on) return;
    static bool was; static DWORD altUp; const bool front = bars::front(), world = inWorld(); if (!world) typing::g_field = -1; if (typing::g_field < 0) g_hit = 0; else if (!g_hit) g_hit = 127; /* p in state.xml: 0 asks the UI to say whether somebody types; 63 is no slot */ bars::look(world, menu.open != 0, tick); focus::note(); if (altUp && due::reached(tick, altUp)) { altUp = 0; hold(VK_LMENU, false); } if (g_mod && due::reached(tick, g_modUp)) modUp(); if (int vk = bars::g_asked) { bars::g_asked = 0; use(20 + vk); } // 22 and 24 to 26: that button of the mouse, for the window that waits for a key
    if (was && !(front && world)) { deskLeave(front ? "not in the world" : "another window"); altUp = 0; g_mod = 0; g_act = {}; } was = front && world; if (!was) return; { uint32_t none = 0; place::step(g_cfg, none, 0, true, g_picWnd, tick); mouse::g_circle = place::g_who.up; }
    bars::check(tick, coreHolds); for (pad::KeyMap::Event e; bars::take(e);) { static int lines; if (e.slot == pad::KeyMap::MODIFIER) { if (e.act.vk == VK_LSHIFT) { if (e.down) deskKey(e.act, true); } else { if (e.down) freeShift(); hold(e.act.vk, e.down); } continue; } if (e.slot == pad::KeyMap::TARGET) { mapped(e.act.vk, true); continue; } if (e.slot < 0) { if (!altUp) { hold(VK_LMENU, true); altUp = due::in(tick, 60); } continue; } if (e.down && e.slot < pad::KeyMap::OURS) { g_hit = (g_hit / 64 + 1) * 64 + e.slot; if (lines++ < 20) logf_("hotbar: a key for slot %c%d", 'A' + e.slot / 12, e.slot % 12 + 1); } if (e.act.vk && !deskGive(e.slot, e.down)) deskKey(e.act, e.down); }
    static LONG taps; if (LONG t = mouse::g_taps; t != taps) { taps = t; use(12); } // a click with the pointer of the game, see SwlPadDeskTarget.use
    static LONG far_; if (LONG t = classic::g_far; t != far_) { far_ = t; use(20); static int lines; if (lines++ < 5) logf_("classic: too far away, said so"); } // a click as in The Secret World on something too far away: the UI says so, see SwlPadDesk.use
    if (g_act.vk && pad::deskAct(g_act) && due::age(GetTickCount(), g_actAt) < 400 && tap(pad::nameOf(g_act) - 1)) g_act = {}; if (g_act.vk) g_act = pad::deskAct(g_act) ? bars::g_theirs.real(g_act) : pad::Bind(); int page = 0; clicked(cursor::shown(), page);
    static DWORD next; if (g_sendNow || due::at(tick, next)) { next = tick + 20; sendState(0, menu); } // a use and a Tab at once: an ability right after it means the new target
}
static void reloadStep(const pad::Menu& menu, bool native, bool buttons, DWORD tick) { // for tools/dev, every time round, with any controls and also without a controller. As careful as AutoReload, and it presses the same keys
    if (LONG a = InterlockedExchange(&g_reloadAsk, 0)) { if (a == 1) g_wish.ask(tick); else g_wish.stop(); } static DWORD next; if (!g_wish.on || !due::at(tick, next)) return; next = tick + 50;
    DWORD p = 0; GetWindowThreadProcessId(GetForegroundWindow(), &p); char fight[8] = ""; addons::hData(0, "combat", fight, sizeof fight); static POINT was; POINT m = was; GetCursorPos(&m); bool moved = abs(m.x - was.x) + abs(m.y - was.y) > 2; was = m; bool key = false; for (int i = 1; i < 255; i++) key |= GetAsyncKeyState(i) < 0;
    char which[64]; const int theirs = dev::game(which, sizeof which);
    const char* busy = p != GetCurrentProcessId() ? "the game is not in front" : !inWorld() ? "not in the world" : hand::g_stage.live ? "the stage is on" : menu.open || g_wantMenu ? "a window of ours is open" : typing::g_on || typing::writes() ? "somebody is typing" : g_run.on || addons::g_following ? "the character walks by itself" : theirs > 0 ? "a window of the game is open" : theirs < 0 && cursor::shown() ? "a pointer is on the screen, and nobody knows whether a window is open" : key || moved || g_pressing || buttons || (g_padUsed && tick - g_padAt < fresh::Reload::CALM) ? "somebody plays" : strcmp(fight, "0") ? "a fight, or nobody knows" : 0;
    int w = g_wish.step(!busy, tick); if (w == fresh::WAITS) dev::reloaded((std::string("no calm moment came: ") + (busy ? busy : "")).c_str()); else if (w == fresh::FAILED) dev::reloaded("the keys were pressed, but our interface has not reported back");
    else if (w == fresh::PRESS) { logf_("dev: reloading the UI"); if (!native) { g_fresh.asked = g_fresh.file; g_fresh.askedAt = tick; g_fresh.waiting = true; } /* AutoReload need not do it as well */ g_press = {}; g_press.vk = VK_F1; g_press.ctrl = g_press.shift = true; g_pressing = true; pressed(); }
}
// Nobody holds a controller, but our large UI is there: what it asks for by mouse is done all the same. A window of ours needs a pointer while the client aims, so for as long as one is open the client gets the pretended mouse, as beside a controller (mouse.h).
static volatile bool g_desk;
static void desk(pad::Menu& menu, int& page, DWORD tick) {
    typing::g_pointer = cursor::shown(); pressed(); clicked(typing::g_pointer, page);
    if (g_wantMenu) { menu.show(0, g_wantMenu); g_wantMenu = 0; logf_("menu opened (%d%s), for the mouse", menu.open, menu.light ? ", beside the game" : ""); } // a controller that comes while it is open takes part
    static bool was; bool open = menu.open != 0; if (was && !open) logf_("menu closed%s", menu.why); was = open; g_desk = open && !menu.light && menu.open != pad::Menu::WRITING && menu.open != pad::SMALL; /* the small UI asks the client for its pointer */
    static DWORD next; if (!due::at(tick, next)) return; next = tick + 20; g_page = page; sendState(0, menu);
}

// With mouse and keyboard, and only while nothing of ours uses a controller: is there one, and does somebody press a button? A handle of its own, so that the controller itself stays closed. Nothing of it reaches the game.
// Looking for one goes through all devices of the computer and can take many milliseconds. The controller's thread also turns the keys of our hotbars, so it does not look itself: a thread of its own does, and gives back what it has found.
struct Watch {
    enum { RESTS, LOOKS, DONE }; HidPad hid; int slot = -1; volatile LONG stage = RESTS, ends = 0; HANDLE thread = 0, go = 0; XPad::GetFn get = 0; int source = 0; DWORD nextScan = 0, nextLook = 0; // while it LOOKS, hid and slot are the other thread's
    static DWORD WINAPI search(void* p) { Watch& w = *(Watch*)p; while (WaitForSingleObject(w.go, INFINITE) == WAIT_OBJECT_0 && !w.ends) {
        if (XINPUT_STATE s; (w.source == 2 || !w.hid.open(logf_)) && w.get && w.source != 1) for (int i = 0; i < 4 && w.slot < 0 && !w.ends; i++) if (w.get(i, &s) == ERROR_SUCCESS) w.slot = i;
        InterlockedExchange(&w.stage, DONE); } return 0; }
    bool open() { return stage != LOOKS && (hid.isOpen() || slot >= 0); } // false while it looks: what it finds is asked for in the next round
    void close() { hid.close(); slot = -1; g_pick.gone(); } // only when open()
    bool end() { InterlockedExchange(&ends, 1); if (thread) { SetEvent(go); if (WaitForSingleObject(thread, 1500) != WAIT_OBJECT_0) return false; CloseHandle(thread); CloseHandle(go); thread = go = 0; stage = RESTS; } close(); return true; } // false: it hangs in a driver, so this DLL has to stay
    void step(DWORD tick) {
        if (stage == LOOKS) return; if (g_cfg.pickUp == pad::PickUp::NOTHING) { if (open()) close(); return; } if (!due::at(tick, nextLook)) return; nextLook = tick + pad::PickUp::LOOK;
        const bool may = inWorld() && bars::front(); XINPUT_STATE s = {}; ds::State d; uint32_t down = 0;
        if (!open()) { stage = RESTS; if (!may || !due::at(tick, nextScan)) return; nextScan = tick + pad::PickUp::SCAN; source = g_cfg.source;
            if (!thread) { if (!go) go = CreateEventA(0, FALSE, FALSE, 0); thread = go ? CreateThread(0, 0, search, this, 0, 0) : 0; if (!thread) return; } InterlockedExchange(&stage, LOOKS); SetEvent(go); return; }
        if (stage == DONE) { stage = RESTS; static int lines; if (lines++ < 20) logf_("a controller is there. Only its buttons are looked at, for the question whether to change to it (PickUp)"); }
        if (hid.isOpen()) { if (!hid.poll(&d)) { close(); return; } if (!hid.live()) return; down = d.buttons | (d.lt > g_cfg.trig ? 1u << pad::LT : 0) | (d.rt > g_cfg.trig ? 1u << pad::RT : 0); }
        else { if (get(slot, &s) != ERROR_SUCCESS) { close(); return; } down = s.Gamepad.wButtons | (s.Gamepad.bLeftTrigger > g_cfg.trig ? 1u << pad::LT : 0) | (s.Gamepad.bRightTrigger > g_cfg.trig ? 1u << pad::RT : 0); }
        if (!may) g_pick.rest(); else if (g_pick.look(down)) { static int lines; if (lines++ < 20) logf_("a button of the controller was pressed: the UI is told"); }
    }
};
static Watch g_watch; static bool g_stuck;

// ---------- controller thread ----------
static void troubles(int w, const char* why) { // what goes wrong with the settings is said in the game, whatever "Notices" says
    if (w & ~store::SECOND) session::give(session::find(), logf_, 403, parts::SETTINGS);
    if (w & store::SAVED_NOT) addons::warn("Your settings could not be saved: %s", why); if (w & store::HEALED) addons::warn("Your settings file was damaged or missing. We put the last good settings back");
    if (w & store::UNREADABLE) addons::warn("Your settings file cannot be read: %s. The last good settings are used", why); if (w & store::NOTHING) addons::warn("There are no settings for the controller and the hotbars. Please run the installer of SWL Enhanced again");
    if (w & store::SECOND) addons::warn("Another game runs from this folder. SWL Enhanced works in one game at a time");
}
static void ourselves(DWORD tick, int pad) { // once a second: the steps of this start that the core knows of, and whether our parts are at work (selfcheck.h). pad: 0 none, 1 DualSense, 2 XInput
    static selfcheck::Check c; static DWORD last; static int login = -1, mode = -1, was, turns; static bool world, fore, told; static const bool deck = [] { char v[4] = ""; return GetEnvironmentVariableA("SteamDeck", v, sizeof v) == 1 && *v == '1'; }(); session::Box* b = session::find(); const DWORD ms = last ? tick - last : 0; last = tick; DWORD p = 0; GetWindowThreadProcessId(GetForegroundWindow(), &p); const bool front = p == GetCurrentProcessId(), in = inWorld();
    if (const int l = early::state(); l != login) { login = l; if (l >= 0 && l != 12) session::mark(b, steps::LOGIN, l); } if (g_cfg.mode != mode) session::mark(b, steps::MODE, mode = g_cfg.mode); if (pad != was) session::mark(b, steps::CONTROLLER, was = pad); if (front != fore) { fore = front; if (turns++ < 12) session::mark(b, steps::FOCUS, front); } if (in != world) { world = in; if (!in) session::mark(b, steps::LOADING, b ? b->zone : 0); }
    bool keys = false; if (pad && in && front && !g_padUsed) for (int vk : {VK_LBUTTON, VK_RBUTTON, (int)'W', (int)'A', (int)'S', (int)'D', (int)'Q', (int)'E', (int)'F', VK_SPACE, VK_SHIFT, VK_TAB}) keys |= !g_held[vk] && GetAsyncKeyState(vk) < 0;
    const bool sum = c.look({in, g_cfg.mode == pad::CONTROLLER, pad != 0, front, g_padUsed != 0, g_tail != INVALID_HANDLE_VALUE, g_uiLines, deck, keys}, ms, [&](int n, int part) { session::give(b, logf_, n, part); }, [&](int part) { session::fine(b, part); });
    if (c.quiet && !told) { told = true; logf_("the controller has said nothing yet, in two minutes; keys or buttons of the mouse were down for %u s of them", c.typed / 1000); } if (!sum || !session::whole(b)) return;
    char yes[400] = "", no[400] = ""; for (int i = 0; i < parts::MANY; i++) { const bool bad = b->wrong >> i & ~(b->fine >> i) & 1; if (!bad && !(b->fine >> i & 1)) continue; char (&o)[400] = bad ? no : yes; const size_t k = strlen(o); snprintf(o + k, sizeof o - k, "%s%s", k ? ", " : "", parts::words(i)); } logf_("our check, fine: %s; not: %s", *yes ? yes : "nothing", *no ? no : "nothing"); }
static DWORD WINAPI padThread(void*) {
    XPad xpad; xpad.load(logf_); const auto get = xpad.get; const auto set = xpad.set;
    static HidPad hid; Watch& watch = g_watch; watch.get = get; pad::Asleep asleep; bool back = false;
    timeBeginPeriod(1); dxfiles::look(logf_); marks::look(); wells::look();
    static pad::Mapper mapper(mapped); bool (&move)[4] = g_move;
    static pad::Menu menu; DWORD nextTail = 0;
    int slot = -1; auto motor = [&](BYTE low, BYTE high) { if (hid.isOpen()) return hid.rumble(low, high); XINPUT_VIBRATION v = {(WORD)(low * 257), (WORD)(high * 257)}; return set && slot >= 0 && set(slot, &v) == ERROR_SUCCESS ? 1 : -1; };
    DWORD nextScan = 0, nextLook = 0;
    float ax = 0, ay = 0; bool pushed = false; DWORD focusAt = 0; LARGE_INTEGER f, last, now; QueryPerformanceFrequency(&f); QueryPerformanceCounter(&last);
    uint32_t lastBtn = 0;
    auto reset = [&] { ran(g_run.stop(), "all is let go"); mapper.reset(); releaseAll(); memset(move, 0, sizeof move); legacy::rest(); ax = ay = 0; menu.rest(); }; menu.id = GetTickCount() % 99999; while (!store::g_ready && !g_quit) Sleep(4); /* as a rule it is there already; 2 s at most, and only this thread waits */ sendState(0, menu); // the file may be from the last session
    for (; !g_quit; mouse::settle(), Sleep(4)) {
        QueryPerformanceCounter(&now); float dt = (float)(now.QuadPart - last.QuadPart) / f.QuadPart; last = now;
        if (dt > 0.05f) dt = 0.05f;
        DWORD tick = GetTickCount();
        if (static LONG seen; store::news(g_text, sizeof g_text, &seen)) { static pad::Config old; old = g_cfg; loadConfig(); // live reload. Saving a setting while playing must not let go of what is held
            if (old.layers != g_cfg.layers || old.layerKeys != g_cfg.layerKeys || old.cursorLayer != g_cfg.cursorLayer || old.tabLayer != g_cfg.tabLayer || old.tabTarget != g_cfg.tabTarget || memcmp(old.layer, g_cfg.layer, sizeof old.layer) || memcmp(&old.front, &g_cfg.front, sizeof old.front)) { reset(); mapper.holding(lastBtn); } nextLook = tick; }
        { static DWORD next; if (due::at(tick, next)) { next = tick + 50; parting::window(g_wnd, tick); } }
        if (due::at(tick, nextLook)) {
            nextLook = tick + 1000; if (InterlockedExchange(&addons::g_changed, 0)) loadConfig(false); // addons for the settings menu to list: must not let go of held keys
            char why[160]; if (const int w = store::words(why, sizeof why)) troubles(w, why); else if (store::g_ready && !store::g_spell.told) session::fine(session::find(), parts::SETTINGS); ourselves(tick, hid.isOpen() ? 1 : slot >= 0 ? 2 : 0);
            firstminute::update(g_host->dir, g_ini); padreport::update(inWorld()); early::update(g_cfg.frontEnd != 0, g_cfg.loginClip); ahead::want(g_cfg.fetchInGame); if (inWorld()) zoom::update(g_cfg.zoomOut); gone::update(); parked::update(); keep::update(g_cfg.mode == pad::DESK ? g_cfg.desk.keeps() : !g_cfg.tabTarget || g_cfg.keepTarget < 0 ? 0 : g_cfg.keepTarget > 2 ? 2 : g_cfg.keepTarget); legacy::update(g_cfg.freeCam != 0 && g_connected); if (g_cfg.hotbars() || g_cfg.mode == pad::CONTROLLER) focus::look(), order::look([](int i) { return pad::kGame[i].id; }, g_cfg.commands != 0); roll::update(g_cfg.mode == pad::CONTROLLER && g_connected); level::update(g_cfg.keepTilt != 0 && !g_cfg.camFollow && g_connected, g_cfg.lookDz); loot::update(g_cfg.ourLoot != 0);
        }
        const bool native = g_cfg.mode != pad::CONTROLLER; { static bool was; if (native != was) { was = native; logf_(native ? "the game's own controls: no controller is read, no key is pressed" : "controller mode"); if (native) { // as if the controller were pulled out, and nothing of ours were open
            if (hand::g_stage.live) hand::g_stage.end("the game's own controls", menu, tick); motors::quit(motor); hid.finish(100); hid.close(); slot = -1; g_connected = g_focused = 0; g_link = 0; g_layer = 0; g_wantMenu = 0; g_pressing = g_desk = false; g_press = {}; g_act = {};
            typing::close(false); typing::g_ours = false; typing::g_replies = typing::g_field = 0; for (int i = 0; i < 4; i++) typing::g_area[i] = 0; menu.beside = false; menu.hide(", the game's own controls"); g_ptr = PTR_GAME; memset(&g_pad, 0, sizeof g_pad); lastBtn = 0; reset(); } else { nextScan = tick; g_wantMenu = 0; asleep.all(); menu.hide(", a controller plays"); } sendState(0, menu); } }
        { auto mine = [](int vk) { return !g_held[vk] && GetAsyncKeyState(vk) < 0; }; const bool row = deskMouse(); { const int swap = GetSystemMetrics(SM_SWAPBUTTON) != 0; classicStep(mine(swap ? VK_RBUTTON : VK_LBUTTON), mine(swap ? VK_LBUTTON : VK_RBUTTON), tick); } /* GetAsyncKeyState knows the real buttons, the client hears the exchanged ones */ mouse::step(row || ((g_connected || g_desk) && !native && !(g_cfg.frontEnd && g_front.on())), row || g_desk || g_cfg.freeMouse, row || g_desk || g_cfg.ignoreMouse, g_picWnd, mine(VK_LBUTTON) || mine(VK_RBUTTON) || mine(VK_MBUTTON), tick, row || g_desk); }
        g_front.state(early::state()); g_front.look(tick - *g_host->lastRecentre < 250, tick); if (g_front.told > 0 && (typing::g_ours || typing::g_on)) { typing::close(false); typing::g_ours = false; } // the typing bar belongs to the world, and there are fields for names and passwords
        veil::update(typing::g_ours && inWorld(), tick); share::update(typing::g_ours && inWorld()); direct::update(g_cfg.directChat && typing::g_ours && inWorld(), typing::g_sent);
        { DWORD p = 0; GetWindowThreadProcessId(GetForegroundWindow(), &p); chat::g_hush = store::second(); chat::publish(tick, native); typing::g_screen = menu.open == 15; if (typing::g_leave) { typing::g_leave = false; if (menu.open == 15) menu.hide(); }
            if (realpress::g_sprint.news() && store::number("Addons", "sprint", 0)) use(47); // the UI then knows that you have ended the sprint, or begun it
            if (typing::g_escape) { typing::g_escape = false; if (menu.closes()) { static int lines; if (lines++ < 40) logf_("Escape: closes ours (%d%s)", menu.open, menu.beside ? ", the map" : ""); menu.escape(); sendState(0, menu); } } typing::g_window = menu.open && !menu.light ? 2 : menu.closes(); typing::watch(g_wnd, logf_); // before the pad: typing must work without one
            if (!g_connected && (!hand::g_stage.owns() || native) && p == GetCurrentProcessId()) { tailOpen(); if (g_tail != INVALID_HANDLE_VALUE && due::at(tick, nextTail)) { nextTail = tick + 40; tailApply(menu); } }
            { static LONG shown; LONG v = typing::g_on; if (v != shown) { shown = v; if (v) logf_("typing: bar opened (%s)", typing::g_why); else logf_("typing: bar closed"); } } // never what was written
            static unsigned told, rev, sent, signs, enter; static int was; int state = typing::state(); if (told != chat::g_told || was != state || rev != typing::g_rev || sent != direct::report() || signs != marks::g_told || enter != g_entered) { told = chat::g_told; was = state; rev = typing::g_rev; sent = direct::report(); signs = marks::g_told; enter = g_entered; if (!g_connected || !g_focused) sendState(0, menu); }
            static char made[128]; if (const char* v = early::shaders(tick); strcmp(v, made)) { snprintf(made, sizeof made, "%s", v); if (!g_connected || !g_focused) sendState(0, menu); } } // the clip on the character list waits by these numbers, also with the keyboard or while another window is in front
        dress::step((menu.open == dress::SCREEN || menu.open == pad::Menu::WRITING) && !menu.light && inWorld());
        { static bool was; const bool may = inWorld() && bars::front() && !typing::writes(); if (was && !may) { order::clear(); roll::forget(); } was = may; } // what waits for a frame of the game now would come at the wrong time
        deskStep(menu, tick); wells::step(tick, inWorld(), typing::later, g_wnd); marks::step(tick, inWorld(), typing::later, g_wnd); roll::step(); reloadStep(menu, native, lastBtn != 0, tick); if (!g_connected) menu.waitRelease = false; const bool small = native && (menu.open == pad::SMALL || g_wantMenu == pad::SMALL || menu.waitRelease); // a window of the small UI is open: a controller may choose in it. Until it is closed and all is let go, the game hears nothing of the buttons, and then the controller is closed again
        hand::g_mode = !native ? 0 : g_cfg.mode == pad::DESK ? 1 : g_cfg.desk.extra ? 3 : 2; { const int s = early::state(); hand::g_door = s == 6 ? stage::DOOR : s > 6 && (s < 12 || !inWorld()) ? stage::WAY : stage::INSIDE; }
        if (native) { DWORD p = 0; GetWindowThreadProcessId(GetForegroundWindow(), &p); const int mode = hand::g_stage.live; hand::small(menu, tick, p == GetCurrentProcessId(), inWorld(), !typing::g_on && !g_wantMenu, logf_); if (hand::g_stage.live != mode) sendState(0, menu); } // for the director, docs/showcase.md; the developer's stage itself is not there
        if (native && !small) { // nothing below here: it reads the controller, or acts for it
            if (hid.isOpen() || slot >= 0) { motors::quit(motor); hid.close(); slot = -1; g_connected = g_focused = 0; g_link = 0; memset(&g_pad, 0, sizeof g_pad); lastBtn = 0; reset(); logf_("the small window is closed: the controller is let go of"); }
            g_outAt = tick;
            watch.step(tick); motors::step(false, tick, logf_, motor); static DWORD next; if (!due::at(tick, next)) continue; next = tick + 100; sendState(0, menu); addons::g_mayNotice = g_cfg.notices != 0;
            static const BYTE keys[] = {1, 2, 4, 5, 6, 'W', 'A', 'S', 'D', 'Q', 'E', 'F', '1', '2', '3', '4', '5', VK_SPACE, VK_SHIFT, VK_CONTROL, VK_TAB, VK_UP, VK_DOWN, VK_LEFT, VK_RIGHT}; bool busy = !inWorld() || cursor::shown(); for (BYTE k : keys) busy |= GetAsyncKeyState(k) < 0;
            static POINT at; POINT p = at; GetCursorPos(&p); busy |= p.x != at.x || p.y != at.y; at = p; char fight[8] = ""; addons::hData(0, "combat", fight, sizeof fight); sweep::update(g_cfg.sweep != 0, !busy && strcmp(fight, "1"), !strcmp(fight, "1")); continue; } else if (small) g_outAt = tick;
        if (watch.open()) { watch.close(); nextScan = tick; } // a window of the small UI, or the controller plays: from here on it is read as ever
        if (!g_connected && (!hand::g_stage.live || native) && !g_quit) {
            DWORD p = 0; GetWindowThreadProcessId(GetForegroundWindow(), &p); if (p == GetCurrentProcessId() && inWorld()) desk(menu, mapper.page, tick);
            else { g_wantMenu = 0; g_pressing = g_desk = false; g_act = {}; if (menu.open && !inWorld()) { menu.hide(", not in the world"); sendState(0, menu); } } // nothing waits for later
        } else g_desk = false;
        XINPUT_STATE s = {};
        if (hid.isOpen()) {
            ds::State d;
            if (hid.poll(&d)) { s.Gamepad.wButtons = d.buttons; s.Gamepad.bLeftTrigger = d.lt; s.Gamepad.bRightTrigger = d.rt;
                s.Gamepad.sThumbLX = d.lx; s.Gamepad.sThumbLY = d.ly; s.Gamepad.sThumbRX = d.rx; s.Gamepad.sThumbRY = d.ry; }
            else { logf_("DualSense disconnected"); g_connected = 0; g_link = 0; menu.hide(", the controller is gone"); sendState(0, menu); g_ptr = PTR_GAME; memset(&g_pad, 0, sizeof g_pad); reset(); }
        } else if (slot >= 0 && get(slot, &s) != ERROR_SUCCESS) { logf_("controller %d disconnected", slot); slot = -1; g_connected = 0; g_link = 0; menu.hide(", the controller is gone"); sendState(0, menu); g_ptr = PTR_GAME; memset(&g_pad, 0, sizeof g_pad); reset(); }
        const bool shakes = hid.isOpen() ? hid.canRumble() : slot >= 0 && set; motors::step(shakes, tick, logf_, motor);
        if (!native) { DWORD p = 0; GetWindowThreadProcessId(GetForegroundWindow(), &p); auto& st = hand::g_stage; const bool had = st.owns(); const int mode = st.live; // the developer's stage, docs/stage.md
            if (had) { if (typing::g_on) st.end("the player is writing", menu, tick); tailOpen(); if (g_tail != INVALID_HANDLE_VALUE && due::at(tick, nextTail)) { nextTail = tick + 40; tailApply(menu); } }
            bool on = hand::step(menu, s.Gamepad, tick, p == GetCurrentProcessId(), inWorld(), !typing::g_on && !g_pressing && !g_wantMenu, typing::g_hand, logf_); static bool hands;
            if (on && !had) { reset(); hands = typing::g_hand; typing::g_hand = false; if (g_ptr == PTR_OURS) g_ptr = PTR_NONE; } else if (!on && had && !typing::g_hand) typing::g_hand = hands;
            if (on || had || st.live != mode) { g_page = mapper.page; sendState(st.side, menu); } if (on) { g_wantMenu = 0; g_pressing = false; if (hid.isOpen() || slot >= 0 || !due::at(tick, nextScan)) continue; } } // a controller may still be plugged in
        if (!hid.isOpen() && slot < 0) {
            if (!due::at(tick, nextScan)) continue;
            nextScan = tick + 1000;
            if (g_cfg.source != 2 && hid.open(logf_)) { g_connected = 1; asleep.all(); g_kind = pad::SHAPES; if (native) menu.prev = ~0u; sendState(0, menu); continue; } // the button that woke it chooses nothing
            if (get && g_cfg.source != 1) for (int i = 0; i < 4; i++) if (get(i, &s) == ERROR_SUCCESS) { slot = i; g_connected = 1; asleep.all(); g_kind = pad::LETTERS; if (native) menu.prev = ~0u; logf_("controller %d connected", i); for (int k = i + 1; k < 4; k++) if (XINPUT_STATE o; get(k, &o) == ERROR_SUCCESS) logf_("controller %d is there, too, and not used", k), session::give(session::find(), logf_, 302); /* asked only now, when nothing can be pressed yet */ sendState(0, menu); break; }
            if (slot < 0) continue;
        }
        g_pad = s.Gamepad;
        DWORD pid = 0; GetWindowThreadProcessId(GetForegroundWindow(), &pid);
        bool foc = pid == GetCurrentProcessId();
        if (foc != (bool)g_focused) { g_focused = foc; logf_("game focus: %d", foc); if (!foc) { reset(); sendState(0, menu); } focusAt = tick; back = foc;
            static bool ours; if (!foc) { ours = g_ptr == PTR_OURS; g_ptr = PTR_GAME; } else if (ours) g_ptr = PTR_OURS; } // back as it was
        if (!foc || tick - focusAt < 300) continue; // let Wine finish its focus-time key sync

        uint32_t btn = s.Gamepad.wButtons; // includes PS and Touch from the DualSense reader
        if (s.Gamepad.bLeftTrigger > g_cfg.trig) btn |= 1u << pad::LT;
        if (s.Gamepad.bRightTrigger > g_cfg.trig) btn |= 1u << pad::RT;
        if (back) { back = false; asleep.all(); menu.prev = 0; menu.lone = false; } btn = asleep.pass(btn, !hid.isOpen() || (hid.live() && !hid.quiet()));
        mapper.also = menu.also = btn; menu.holdMs = g_cfg.holdMs; btn = hand::g_stage.hands(btn); // also: before anything below takes a button for itself
        if (btn || abs(s.Gamepad.sThumbLX) > 8000 || abs(s.Gamepad.sThumbLY) > 8000 || abs(s.Gamepad.sThumbRX) > 8000 || abs(s.Gamepad.sThumbRY) > 8000) typing::g_hand = false;
        { float x = s.Gamepad.sThumbLX / 32767.f, y = s.Gamepad.sThumbLY / 32767.f; touches(btn, x * x + y * y > g_cfg.moveDz * g_cfg.moveDz); if (abs(s.Gamepad.sThumbRX) > 8000 || abs(s.Gamepad.sThumbRY) > 8000) g_padAt = tick, g_padUsed = 1; }
        { static bool ends; bool b = btn >> 13 & 1; if (!b) ends = false; else if (addons::g_following && !menu.open) ends = true; if (ends) btn &= ~(1u << 13); } // Circle ends following (the addon has just counted it), and does nothing else
        { static bool shut; bool b = btn >> 13 & 1; if (b && typing::g_on && !shut) { typing::close(false); shut = true; } else if (!b) shut = false; if (shut) btn &= ~(1u << 13); } // Circle leaves the typing bar, and does nothing else
        bool was = menu.open != 0; static bool front;
        tailOpen(); // always: the UI may ask for a screen at any time
        if (g_tail != INVALID_HANDLE_VALUE) {
            if (due::at(tick, nextTail)) { nextTail = tick + 40; tailApply(menu); }
        }
        if (bool f = g_cfg.frontEnd && g_front.on(); f != front) { front = f; reset(); menu.hide(); g_wantMenu = 0; g_pressing = false; was = false; g_link = f ? g_front.link() : 0; sendState(0, menu); logf_(f ? "before the world: login screens" : "in the world"); }
        lastBtn = btn; mapper.front = front; if (front) g_wantMenu = 0;
        menu.sticks(s.Gamepad.sThumbLX / 32767.f, s.Gamepad.sThumbLY / 32767.f, s.Gamepad.sThumbRX / 32767.f, s.Gamepad.sThumbRY / 32767.f, btn >> pad::LB & 1, tick);
        btn = menu.share(btn, tick); bool quiet = !menu.light && menu.update(btn, s.Gamepad.sThumbLX / 32767.f, s.Gamepad.sThumbLY / 32767.f, tick);
        if (int f = g_clicks.step(menu)) { motors::click(f); motors::step(shakes, tick, logf_, motor); } // felt in the round in which it was pressed
        { static unsigned seen; if (menu.count != seen) { seen = menu.count; if (menu.open == 14 && (menu.last[7] == 12 || menu.last[7] == pad::RT)) direct::earn(); } } // Cross or R2 on the on-screen keyboard
        if (was != (menu.open != 0)) logf_("menu closed%s", menu.why);
        if (native) { if (g_wantMenu) { menu.show(btn, g_wantMenu); g_wantMenu = 0; } sendState(0, menu); continue; } // nothing of it is for the game
        if (quiet) { if (menu.open == dress::SCREEN && !menu.turning) dress::stick(s.Gamepad.sThumbRX / 32767.f, s.Gamepad.sThumbRY / 32767.f, s.Gamepad.bRightTrigger / 255.f, s.Gamepad.bLeftTrigger / 255.f, g_cfg.lookDz, dt); // our screens need no pointer, unless the real mouse moves: many small steps, as below
            if (g_ptr == PTR_OURS) g_ptr = PTR_NONE; static POINT q; static DWORD at; static int steps, dist; POINT p; GetCursorPos(&p); int by = abs(p.x - q.x) + abs(p.y - q.y); q = p;
            if (tick - at > 200 || btn || due::since(tick, *g_host->lastRecentre) <= 400) steps = dist = 0; if (by) { at = tick; steps++; dist += by; } if (steps >= 4 && dist > 12 && g_ptr == PTR_NONE) g_ptr = PTR_GAME;
            sendState(0, menu); continue; }
        if (front || !inWorld()) g_outAt = tick;
        { const auto& g = s.Gamepad; bool still = abs(g.sThumbLX) < 6000 && abs(g.sThumbLY) < 6000 && abs(g.sThumbRX) < 6000 && abs(g.sThumbRY) < 6000; char fight[8] = ""; addons::hData(0, "combat", fight, sizeof fight);
            const char* busy = front || !inWorld() ? "not in the world" : menu.open ? "a window of ours" : typing::g_on ? "typing" : g_pressing || g_wantMenu || btn || !still ? "the controller is in use" : g_run.on ? "autorun" : g_cfg.pointer && cursor::shown() ? "a pointer" : !strcmp(fight, "1") ? "a fight" : 0; freshStep(busy, tick); sweep::update(g_cfg.sweep != 0, !busy, !strcmp(fight, "1")); }
        pressed();
        const uint32_t raw = btn; bool marks = false; if (front) {
            btn = g_front.route(btn, s.Gamepad.sThumbLX / 32767.f, s.Gamepad.sThumbLY / 32767.f, s.Gamepad.sThumbRX / 32767.f, s.Gamepad.sThumbRY / 32767.f, tick, menu); g_link = g_front.link(); marks = g_link == 2;
            const XINPUT_GAMEPAD& g = s.Gamepad; jumps(btn, abs(g.sThumbLX) > 8000 || abs(g.sThumbLY) > 8000 || abs(g.sThumbRX) > 8000 || abs(g.sThumbRY) > 8000, tick); watchPointer(tick); }
        static bool pointer; { // is the game showing a mouse pointer? Has to hold for 100 ms, so a flicker changes nothing
            static DWORD next, since; if (due::at(tick, next)) {
                next = tick + 25; bool v = (g_cfg.pointer || front) && cursor::shown();
                if (v == pointer) since = tick; else if (tick - since >= 100) { pointer = v; static int lines; if (lines++ < 200) logf_("pointer mode: %s", v ? "on" : "off"); }
            }
        }
        { // who moves the pointer decides whose is shown
            static POINT lastPos; static DWORD padAt, onAt, movedAt; static bool wasOn; static int steps, dist; POINT p; GetCursorPos(&p);
            int lx = abs(s.Gamepad.sThumbLX), ly = abs(s.Gamepad.sThumbLY), rx = abs(s.Gamepad.sThumbRX), ry = abs(s.Gamepad.sThumbRY);
            bool used = raw || lx > 8000 || ly > 8000 || rx > 8000 || ry > 8000; if (used || pushed) padAt = tick; pushed = false;
            if (pointer && !wasOn) onAt = tick; wasOn = pointer;
            // the real mouse moves in many small steps; a single jump is the game or the desktop putting the pointer somewhere
            int by = abs(p.x - lastPos.x) + abs(p.y - lastPos.y); if (tick - movedAt > 200) steps = dist = 0; if (by) { movedAt = tick; steps++; dist += by; }
            if (tick - padAt <= 400 || tick - onAt <= 600 || due::since(tick, *g_host->lastRecentre) <= 400) steps = dist = 0;
            if (!pointer || g_cannotDraw) g_ptr = PTR_GAME;
            else if (marks) { if (used || g_ptr == PTR_OURS) g_ptr = PTR_NONE; else if (steps >= 4 && dist > 12) g_ptr = PTR_GAME; }
            else if (used || tick - onAt < 50 || g_ptr == PTR_NONE) g_ptr = PTR_OURS;
            else if (steps >= 4 && dist > 12) g_ptr = PTR_GAME;
            lastPos = p;
        }
        typing::g_pointer = pointer; mapper.cursor = pointer; const uint32_t held = btn;
        clicked(pointer, mapper.page);
        if (place::step(g_cfg, btn, mapper.page, !front && inWorld(), g_picWnd, tick) && !g_held[VK_LBUTTON]) { mapped(VK_LBUTTON, true); Sleep(60); mapped(VK_LBUTTON, false); } // short, however long the button is held
        const int dodges = mapper.dodges, late = mapper.late; mapper.update(g_cfg, btn, tick); { static int lines; if (mapper.dodges != dodges && lines++ < 200) logf_("dodge: sent, presses %u ms apart, %s%s", mapper.gap, move[0] || move[1] || move[2] || move[3] ? "moving" : "standing", g_freed ? ", let go of an ability key first" : ""); else if (mapper.late != late && lines++ < 200) logf_("dodge: not sent, presses %u ms apart are too slow", mapper.gap); } g_layer = mapper.layer();
        if (g_wantMenu) { if (!(g_wantMenu & pad::LIGHT)) reset(); menu.show(btn, g_wantMenu); g_wantMenu = 0; logf_("menu opened (%d%s)", menu.open, menu.light ? ", beside the game" : ""); sendState(0, menu); continue; }
        { uint32_t mask = g_cfg.layer[g_layer].mask; int side = front ? 0 : mask >> pad::LT & 1 ? 1 : mask >> pad::RT & 1 ? 2 : 0; static uint32_t before; if (int at = pad::barSlot(held & ~before, side); at >= 0) g_hit = (g_hit / 16 + 1) * 16 + at; before = held; if (g_page != mapper.page) { g_page = mapper.page; static int lines; if (lines++ < 40) logf_("bar: page %d", g_page + 1); } sendState(side, menu); }
        float lx = s.Gamepad.sThumbLX / 32767.f, ly = s.Gamepad.sThumbLY / 32767.f;
        { // autorun stands in for the left stick
            if (addons::g_following) ran(g_run.stop(), "following somebody");
            bool may = !pointer && !front && mapper.canRun(g_cfg, btn, tick), rested = g_run.rested; if (pointer || front || !g_cfg.autoRun) ran(g_run.stop(), front ? "before the world" : pointer ? "a pointer is up" : "switched off");
            else { int what = g_run.step(may, lx, ly, g_cfg.moveDz); if (may && rested && !g_run.rested) mapper.zoomed(); ran(what, "the stick"); } }
        bool out = lx * lx + ly * ly > g_cfg.moveDz * g_cfg.moveDz, on = out && !pointer && !front; float m = sqrtf(lx * lx + ly * ly);
        bool want[4] = {on && ly > .38f * m, on && ly < -.38f * m, on && lx < -.38f * m, on && lx > .38f * m};
        legacy::walk(lx, ly, on, want); for (int vk : {1, 2, 0x51, 0x45, 0x31, 0x32, 0x5A, 0x43}) if (g_held[vk] && !pointer) legacy::g_attackAt = tick; if (attacks() && !pointer) legacy::g_attackAt = tick;
        go(want);

        float rx = s.Gamepad.sThumbRX / 32767.f, ry = s.Gamepad.sThumbRY / 32767.f, r = sqrtf(rx * rx + ry * ry);
        static bool zooming; static DWORD zoomAt; static float zoomWas; static int zoomLines; bool can = mapper.canZoom(g_cfg, btn, tick); if (!can) { if (zooming && zoomLines++ < 20) logf_("zoom: from %.1f to %.1f, the camera is at %.1f", zoomWas, zoom::distance(), zoom::seen()); zooming = false; }
        if (can && !zooming && fabsf(ry) > .5f && fabsf(ry) > fabsf(rx)) { zooming = true; zoomWas = zoom::distance(); zoomAt = tick; mapper.zoomed(); } // sideways it still looks around
        if (zooming) { // up is closer; the further the stick, the faster
            float n = (fabsf(ry) - .3f) / .7f; if (n > 1) n = 1; ax = ay = 0;
            if (n > 0 && inWorld() && zoom::nudge((ry > 0 ? -1 : 1) * n * n * dt * 9)) {} // smoothly, about a second from one end to the other
            else if (n > 0 && due::at(tick, zoomAt)) { wheel(ry > 0 ? WHEEL_DELTA : -WHEEL_DELTA); zoomAt = tick + (DWORD)(g_cfg.wheelMs * (2 - 1.5f * n)); }
        } else if (marks) ax = ay = 0; else if (pointer) { // left stick moves the pointer, right stick moves it slowly for small targets; look speed and inversion do not apply
            auto push = [&](float x, float y, float dz, float speed) { float l = sqrtf(x * x + y * y); if (l <= dz) return;
                float n = (l - dz) / (1 - dz); if (n > 1) n = 1; float k = n * n / l * speed * dt; ax += x * k; ay -= y * k; };
            push(lx, ly, .15f, g_cfg.ptrSpeed); push(rx, ry, g_cfg.lookDz, g_cfg.ptrSpeed * .35f);
            int ix = (int)ax, iy = (int)ay; ax -= ix; ay -= iy;
            if (ix || iy) { pushed = true; g_stick += abs(ix) + abs(iy); INPUT i = {}; i.type = INPUT_MOUSE; i.mi.dx = ix; i.mi.dy = iy; i.mi.dwFlags = MOUSEEVENTF_MOVE; inject(&i); }
        } else if (r > g_cfg.lookDz && !front) {
            float n = (r - g_cfg.lookDz) / (1 - g_cfg.lookDz); if (n > 1) n = 1;
            { static DWORD at; static float x0, y0; static int lines; if (n > .2f || fabsf(rx - x0) > .03f || fabsf(ry - y0) > .03f) { at = tick; x0 = rx; y0 = ry; } else if (due::age(tick, at) > 1500 && lines < 20) { lines++; at = tick + 10000; logf_("look: the right stick rests at %.2f,%.2f and turns the camera, the dead zone is %.2f", rx, ry, g_cfg.lookDz); } } // a worn stick, or a thumb that lies on it
            level::g_out = r; float vx, vy; look::rate(g_cfg, rx, ry, r, vx, vy); if (mouse::turn(vx, vy, g_cfg.evenCam != 0)) { ax = ay = 0; continue; } // each frame of the game takes its share
            ax += vx * dt; ay += vy * dt;
            int ix = (int)ax, iy = (int)ay; ax -= ix; ay -= iy;
            if ((ix || iy) && !mouse::push(ix, iy)) { INPUT i = {}; i.type = INPUT_MOUSE; i.mi.dx = ix; i.mi.dy = iy; i.mi.dwFlags = MOUSEEVENTF_MOVE; inject(&i); }
        } else ax = ay = 0;
    }
    hand::g_gone = 1; motors::quit(motor); hid.finish(100); reset(); tailClose(); hid.close(); g_stuck = !watch.end(); g_stuck = !store::stop() || g_stuck; timeEndPeriod(1); return 0;
}

// ---------- overlay (ClearView fills, which touch no pipeline state; the pointer swaps in a state of its own) ----------
static ptr::Painter g_painter;
static void blockyArrow(ID3D11DeviceContext1* c, ID3D11RenderTargetView* rtv, const D3D11_TEXTURE2D_DESC& d, int px, int py) { // only if the painter cannot work on this device
    static const char* art[] = {"#","##","#.#","#..#","#...#","#....#","#.....#","#......#","#.......#","#........#","#.........#","#......#####","#...#..#","#..##..#","#.# #..#","##  #..#","#    #..#","     #..#","      ##"};
    int k = (int)(d.Height / 600.f + .5f); if (k < 1) k = 1; D3D11_RECT r[2][64]; int n[2] = {};
    for (int y = 0; y < (int)(sizeof art / sizeof *art); y++) for (int x = 0; art[y][x];) {
        char t = art[y][x]; int e = x; while (art[y][e] == t) e++; int w = t == '.';
        if (t != ' ' && n[w] < 64) { D3D11_RECT q = {px + x * k, py + y * k, px + e * k, py + (y + 1) * k};
            if (q.right > (LONG)d.Width) q.right = d.Width; if (q.bottom > (LONG)d.Height) q.bottom = d.Height;
            if (q.left >= 0 && q.top >= 0 && q.left < q.right && q.top < q.bottom) r[w][n[w]++] = q; }
        x = e;
    }
    const float ink[4] = {.02f, .03f, .05f, 1}, fill[4] = {1, 1, 1, 1};
    if (n[0]) c->ClearView(rtv, ink, r[0], n[0]); if (n[1]) c->ClearView(rtv, fill, r[1], n[1]);
}
static void drawPointer(HWND w, ID3D11Device* dev, ID3D11DeviceContext1* c, ID3D11RenderTargetView* rtv, const D3D11_TEXTURE2D_DESC& d, bool hand) { // hand: the real mouse while you aim, otherwise the one the controller moves
    POINT p; RECT cl; if (!GetCursorPos(&p) || !ScreenToClient(w, &p) || !GetClientRect(w, &cl) || cl.right <= 0 || cl.bottom <= 0) return; if (hand && (p.x < 1 || p.y < 1 || p.x >= cl.right - 1 || p.y >= cl.bottom - 1)) return; // it has gone to another window
    static HCURSOR arrow = LoadCursorA(0, (LPCSTR)IDC_ARROW);
    int px = MulDiv(p.x, d.Width, cl.right), py = MulDiv(p.y, d.Height, cl.bottom);
    float k = ptr::unit(d.Height);
    static HRESULT told = S_OK; static int lines; HCURSOR was = g_painter.cur; bool ok = g_painter.draw(dev, c, rtv, d.Format, hand ? arrow : cursor::g_game, k, px, py);
    if (!ok) { if (told != g_painter.err) logf_("pointer: cannot blend (%08lx), simple arrow instead", told = g_painter.err); blockyArrow(c, rtv, d, px, py); }
    else if ((was != g_painter.cur || !lines) && lines < 20) { lines++; logf_("pointer: %s, %dx%d, format %d, %u samples", g_painter.own ? "our arrow (the game's cursor is not readable)" : "the game's cursor", g_painter.img.w, g_painter.img.h, d.Format, d.SampleDesc.Count); }
}
static void drawOverlay(IDXGISwapChain* sc, HWND w, bool pointer, bool hand) {
    ID3D11Texture2D* bb = 0; ID3D11Device* dev = 0; ID3D11DeviceContext* c0 = 0; ID3D11DeviceContext1* c = 0; ID3D11RenderTargetView* rtv = 0;
    static bool logged;
    if (SUCCEEDED(sc->GetBuffer(0, __uuidof(ID3D11Texture2D), (void**)&bb)) && SUCCEEDED(sc->GetDevice(__uuidof(ID3D11Device), (void**)&dev))) {
        dev->GetImmediateContext(&c0); D3D11_TEXTURE2D_DESC d; bb->GetDesc(&d);
        HRESULT q = c0->QueryInterface(__uuidof(ID3D11DeviceContext1), (void**)&c), v = S_OK; bool need = !logged || (g_overlay && !hand::g_live) || pointer || hand || addons::g_paints || addons::g_noticed; if (need) v = dev->CreateRenderTargetView(bb, 0, &rtv); // an addon that begins to show something is seen one frame later
        if (!logged) { logged = true; logf_("overlay: %ux%u ctx1=%08lx rtv=%08lx", d.Width, d.Height, q, v); }
        if (need) g_cannotDraw = !c || !rtv; // then the game keeps its own pointer
        if (c && rtv && g_overlay && !hand::g_live) {
            const int X = 24, Y = 24; XINPUT_GAMEPAD p = g_pad;
            auto box = [&](int x, int y, int w, int h, float r, float g, float b) {
                float col[4] = {r, g, b, 1}; D3D11_RECT rc = {X + x, Y + y, X + x + w, Y + y + h}; c->ClearView(rtv, col, &rc, 1); };
            auto btn = [&](int x, int y, int mask, float r, float g, float b) {
                bool d = p.wButtons & mask; float k = d ? 1.f : .28f; box(x, y, 16, 16, r * k, g * k, b * k); };
            box(0, 0, 260, 130, .06f, .06f, .08f);
            // status strip: red = no pad, amber = game unfocused, green = live, blue = layer held
            if (GetTickCount() - g_started < 1000) box(0, 0, 260, 5, 1, 1, 1); // white flash = core just (re)loaded
            else if (!g_connected) box(0, 0, 260, 5, .9f, .1f, .1f); else if (!g_focused) box(0, 0, 260, 5, .9f, .6f, .1f);
            else if (g_layer) { // blue, plus one pip per layer number
                box(0, 0, 260, 5, .2f, .5f, 1); for (int i = 0; i < g_layer; i++) box(82 + i * 6, 14, 4, 4, .2f, .5f, 1); } else box(0, 0, 260, 5, .1f, .9f, .2f);
            // small square, top centre: lit while the client is re-centring the cursor (reticle mode)
            bool ret = GetTickCount() - *g_host->lastRecentre < 250; box(124, 14, 12, 12, ret ? 1 : .2f, ret ? 1 : .2f, ret ? 1 : .2f);
            box(16, 14, 52, 8, .2f, .2f, .2f); box(16, 14, 52 * p.bLeftTrigger / 255, 8, 1, 1, 1);
            box(192, 14, 52, 8, .2f, .2f, .2f); box(192, 14, 52 * p.bRightTrigger / 255, 8, 1, 1, 1);
            box(16, 26, 52, 8, (p.wButtons & XINPUT_GAMEPAD_LEFT_SHOULDER) ? 1 : .28f, .28f, .28f);
            box(192, 26, 52, 8, (p.wButtons & XINPUT_GAMEPAD_RIGHT_SHOULDER) ? 1 : .28f, .28f, .28f);
            btn(34, 40, XINPUT_GAMEPAD_DPAD_UP, 1, 1, 1); btn(34, 76, XINPUT_GAMEPAD_DPAD_DOWN, 1, 1, 1);
            btn(16, 58, XINPUT_GAMEPAD_DPAD_LEFT, 1, 1, 1); btn(52, 58, XINPUT_GAMEPAD_DPAD_RIGHT, 1, 1, 1);
            btn(210, 40, XINPUT_GAMEPAD_Y, 1, .9f, .2f); btn(210, 76, XINPUT_GAMEPAD_A, .2f, 1, .3f);
            btn(192, 58, XINPUT_GAMEPAD_X, .3f, .5f, 1); btn(228, 58, XINPUT_GAMEPAD_B, 1, .25f, .25f);
            btn(104, 34, XINPUT_GAMEPAD_BACK, 1, 1, 1); btn(140, 34, XINPUT_GAMEPAD_START, 1, 1, 1);
            { bool d = p.wButtons & ds::TOUCH; float k = d ? 1.f : .28f; box(104, 56, 52, 10, k, k, k); } // touchpad click
            auto stick = [&](int x, int y, SHORT sx, SHORT sy, int mask) {
                box(x, y, 44, 44, .18f, .18f, .2f); bool d = p.wButtons & mask;
                box(x + 17 + sx * 17 / 32768, y + 17 - sy * 17 / 32768, 10, 10, 1, d ? .3f : 1, d ? .3f : 1); };
            stick(78, 74, p.sThumbLX, p.sThumbLY, XINPUT_GAMEPAD_LEFT_THUMB); stick(138, 74, p.sThumbRX, p.sThumbRY, XINPUT_GAMEPAD_RIGHT_THUMB);
        }
        if (c && (rtv || !need) && (addons::g_active || addons::g_noticed)) addons::draw(g_painter, sc, dev, c, rtv, d);
        if (c && rtv && (pointer || hand)) drawPointer(w, dev, c, rtv, d, !pointer); // last, so it is on top
    }
    if (rtv) rtv->Release(); if (c) c->Release(); if (c0) c0->Release(); if (dev) dev->Release(); if (bb) bb->Release();
}

// ---------- loader interface ----------
static void corePresent(IDXGISwapChain* sc) {
    motors::g_drawn = GetTickCount();
    DXGI_SWAP_CHAIN_DESC sd; if (FAILED(sc->GetDesc(&sd))) return;
    g_picW = sd.BufferDesc.Width; g_picH = sd.BufferDesc.Height; g_picWnd = sd.OutputWindow; cursor::sync(sd.OutputWindow); g_wnd = cursor::g_wnd;
    bool real = cursor::g_raised, ours = g_ptr == PTR_OURS && !real, hand = (g_cfg.showMouse || g_desk || g_deskOn) && !real && mouse::seen(); if (g_overlay || ours || hand || addons::g_active || addons::g_noticed) drawOverlay(sc, sd.OutputWindow, ours, hand); // never two: ours only where the real one could not be shown
}
static bool coreHolds(int vk) {
    if (vk < 0 || vk > 255) return false;
    if (vk == VK_SHIFT) vk = VK_LSHIFT; else if (vk == VK_CONTROL) vk = VK_LCONTROL; else if (vk == VK_MENU) vk = VK_LMENU;
    return g_held[vk] != 0;
}
static bool unhook() { // everything we have put into the client is taken out again. false: somebody is still in our code, so it must not go away
    typing::g_due = 0; if (order::g_in) typing::errand(order::finish, g_wnd); bool idle = cursor::stop(pokeSlot, typing::errand); idle = typing::stop(pokeSlot) && idle; idle = mouse::stop(pokeSlot) && idle; noattack::stop(); classic::stop(); idle = chat::stop() && idle; direct::stop(); share::stop(); veil::stop(); zoom::stop(); keep::stop(); gone::stop(); parked::stop(); parting::stop(); dress::stop(); level::stop(); roll::stop(); legacy::stop(); loot::stop(); early::g_files = 0; idle = ahead::stop() && idle; early::stop(); sweep::stop(); bool left = patch::quiet();
    return addons::stop() && idle && left;
}
static bool coreStop() {
    g_quit = 1; if (WaitForSingleObject(g_thread, 6000) != WAIT_OBJECT_0) { logf_("core: its controller thread does not end, so nothing of it can be taken out"); return false; } // at its end it waits itself for a driver and for the disk, 3.1 s at most. The loader's thread stands here, none of the game's
    const bool ok = unhook(); g_painter.release(); CloseHandle(g_thread); if (g_stuck) logf_("core: a file or a driver hangs, so its code stays loaded; everything else of it is out"); return ok && !g_stuck; // whatever hangs: the hooks and the addons go in any case, or the next core would be put on top of them. The loader has already stopped calling present
}
#ifdef SWLPAD_VERSION
#define OF_VERSION ", version " SWLPAD_VERSION
#else
#define OF_VERSION ""
#endif
static const Core g_core = {SWLPAD_ABI, __DATE__ " " __TIME__ OF_VERSION, TAG, corePresent, coreHolds, coreStop};
#ifndef CORE_ABI // another one: for test/retry.sh
#define CORE_ABI SWLPAD_ABI
#endif
extern "C" { extern __declspec(dllexport) const int swlpad_abi = CORE_ABI; } // asked by the loader before it stops the core that runs
extern "C" __declspec(dllexport) const Core* swlpad_start(const Host* h) {
    if (h->abi != SWLPAD_ABI) return 0;
    g_host = h; logf_ = h->log; snprintf(g_ini, sizeof g_ini, "%sswlpad.ini", h->dir); g_started = GetTickCount();
    store::g_window = []() -> HWND { return g_picWnd; }; if (!store::start(g_ini, logf_)) { logf_("core: could not start (%lu)", GetLastError()); return 0; }
    addons::g_live = live; hand::g_order = toSmall; dev::start(devFacts, coreHolds, devMode, devReload); padreport::start(h->dir); outside::start(h->dir); addons::start(h->dir, logf_); freshStart(); focus::g_log = logf_; cursor::start(importSlot, pokeSlot, [] { return g_ptr != PTR_GAME && !(g_cfg.showMouse && mouse::away()); }, [] { return (g_cfg.showMouse || g_desk || g_deskOn) && mouse::wanted(g_focused); }, logf_); noattack::start(TAG, logf_); classic::start(logf_); mouse::start(importSlot, pokeSlot, h->lastRecentre, TAG, logf_); { char a[MAX_PATH + 64], b[MAX_PATH + 64]; uiFile(a, "chat.xml"); uiFile(b, "chatall.xml"); const bool ours = !store::second(); chat::g_hush = !ours; chat::start(a, b, logf_); uiFile(a, "wells.xml"); wells::start(a, logf_); uiFile(a, "marks.xml"); if (ours) DeleteFileA(a); /* what an earlier session wrote is not true any more */ marks::start(a, logf_); sweep::start(logf_); uiFile(a, "typed.xml"); if (ours) DeleteFileA(a); typing::start(a, importSlot, pokeSlot, coreHolds, TAG, logf_); typing::g_due = order::run; } early::start(logf_); ahead::start(h->dir, logf_, [] { return g_wnd; }); parting::begin(GetModuleHandleA(0), logf_, [] { return g_wnd; }); early::g_files = ahead::line; veil::start(logf_); share::start(logf_); direct::start(logf_); zoom::start(logf_); keep::start(logf_); gone::start(logf_); parked::start(logf_); legacy::start(logf_); roll::start(logf_); level::start(logf_); dress::start(logf_); place::start(logf_); loot::start(logf_);
#ifndef CORE_FAILS // for test/reload.sh
    g_thread = CreateThread(0, 0, padThread, 0, 0, 0);
#endif
    if (g_thread) return &g_core; logf_("core: could not start (%lu), everything is put back", GetLastError()); // the loader lets go of us now
    if (HMODULE m; !(store::stop() & unhook())) GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_PIN | GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, (LPCSTR)&g_core, &m); return 0;
}
