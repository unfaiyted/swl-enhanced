// Loads the addons in swlpad\addons\<name>\, reloads them when their files change and draws their panels.
// One thread loads and stops them; the game's drawing thread only runs frame().
#pragma once
#include <windows.h>
#include <d3d11_1.h>
#include <math.h>
#include <stdarg.h>
#include <stdio.h>
#include <algorithm>
#include <string>
#include <vector>
#include "addon.h"
#include "inifile.h"
#include "pointer.h"
#include "luaaddon.h"
#include "stagehand.h"
#include "motors.h"
#include "cards.h"
#include "copies.h"
#include "due.h"
#include "session.h"
#include "store.h"
namespace addons {
static void (*say)(const char*, ...); static char g_root[MAX_PATH + 32];

// ---------- game data, sent by the UI ----------
struct Datum { char key[24], val[128]; }; static Datum g_data[64]; static int g_count; static SRWLOCK g_dataLock = SRWLOCK_INIT;
static void setData(const char* k, const char* v) {
    AcquireSRWLockExclusive(&g_dataLock); int i = 0; while (i < g_count && strcmp(g_data[i].key, k)) i++;
    if (i < 64) { if (i == g_count) { g_count++; lstrcpynA(g_data[i].key, k, 24); } lstrcpynA(g_data[i].val, v, 128); } ReleaseSRWLockExclusive(&g_dataLock);
}
// What our interface says of its own cost while Perf records ("meter <n> ...", ui/SwlPadRecord.as): a line for each second and some for each minute, handed on once, by the key "meter". If nobody takes them the oldest go.
static struct { char line[64][480]; unsigned in, out; } g_meter; static SRWLOCK g_meterLock = SRWLOCK_INIT;
static void meter(const char* s) { AcquireSRWLockExclusive(&g_meterLock); if (g_meter.in - g_meter.out == 64) g_meter.out++; char* o = g_meter.line[g_meter.in++ % 64]; int n = 0; for (; *s && *s != '\r' && n < 479; s++) if ((unsigned char)*s >= 32) o[n++] = *s; o[n] = 0; ReleaseSRWLockExclusive(&g_meterLock); }
static int metered(char* o, int n) { int r = -1; AcquireSRWLockExclusive(&g_meterLock); if (g_meter.out != g_meter.in) { const char* s = g_meter.line[g_meter.out++ % 64]; lstrcpynA(o, s, n); r = (int)strlen(s); } ReleaseSRWLockExclusive(&g_meterLock); return r; }
static int (*g_live)(const char* key); // what the core itself knows at this moment: "input", "screen", "pointer", "world"; -1 for any other key
static int hData(const AddonHost* h, const char* k, char* o, int n) {
    if (h && n > 0 && !strcmp(k, "meter")) { *o = 0; return strcmp(h->name, "perf") ? -1 : metered(o, n); }
    if (int v = g_live ? g_live(k) : -1; v >= 0) { char b[16]; int l = snprintf(b, sizeof b, "%d", v); if (n > 0) lstrcpynA(o, b, n); return l; }
    int r = -1; if (n > 0) *o = 0; AcquireSRWLockShared(&g_dataLock);
    for (int i = 0; i < g_count; i++) if (!strcmp(g_data[i].key, k)) { r = (int)strlen(g_data[i].val); if (n > 0) lstrcpynA(o, g_data[i].val, n); }
    ReleaseSRWLockShared(&g_dataLock); return r;
}
static void hLog(const AddonHost* h, const char* f, ...) { char b[512]; va_list a; va_start(a, f); vsnprintf(b, sizeof b, f, a); va_end(a); say("[%s] %s", h->name, b); }
static int ini(const AddonHost* h, const char* file, const char* sec, const char* k, const char* d, char* o, int n) { char p[MAX_PATH + 80]; snprintf(p, sizeof p, "%s%s", h->dir, file); return (int)GetPrivateProfileStringA(sec, k, d, o, n, p); }
static bool onWindows() { static const bool is = getenv("SWLPAD_LIKE_WINDOWS") || !GetProcAddress(GetModuleHandleA("ntdll.dll"), "wine_get_version"); return is; } // Microsoft's own, not Wine. The variable is for tests
static bool otherDefault(const char* file, const char* key, char* o, int n) { return onWindows() && GetPrivateProfileStringA("Windows", key, "", o, n, file) > 0; } // options.ini may name another default for real Windows, in [Windows]: Key=default
static int hSetting(const AddonHost* h, const char* k, const char* d, char* o, int n) { // what addon.ini does not name is as options.ini has it, so that a default has one place
    int l = ini(h, "addon.ini", "Settings", k, "\x01", o, n); if (l != 1 || *o != 1) return l;
    char b[160], v[16]; if (ini(h, "options.ini", "Options", k, "", b, sizeof b) > 0 && sscanf(b, "%*63[^|]|%*c|%15[^|]", v) == 1) d = v; char p[MAX_PATH + 80], w[16]; snprintf(p, sizeof p, "%soptions.ini", h->dir); if (otherDefault(p, k, w, sizeof w)) d = w; lstrcpynA(o, d, n); return (int)strlen(o);
}
static int hSaved(const AddonHost* h, const char* k, const char* d, char* o, int n) { return ini(h, "saved.ini", "Saved", k, d, o, n); }
static void hSave(const AddonHost* h, const char* k, const char* v) { char p[MAX_PATH + 80]; snprintf(p, sizeof p, "%ssaved.ini", h->dir);
    for (int i = 0; i < 5; i++) { if (WritePrivateProfileStringA("Saved", k, v, p)) return; Sleep(5); } // another program may have it open for a moment
    say("addon %s: %s could not be saved (%lu)", h->name, k, GetLastError()); }

// ---------- lines for the chat window: say.xml, printed by the UI when the number in state.xml goes up ----------
struct Line { unsigned n; std::string text; int dev = 0; }; /* dev: no line for the chat but an order for our UI, for tools/dev, with this number */ static std::vector<Line> g_lines; static SRWLOCK g_lineLock = SRWLOCK_INIT; static volatile unsigned g_line;
static volatile LONG g_following; static volatile DWORD g_followEnd; // the addon "follow" walks after somebody: it says so in lines for our UI, "[follow] 1 ..." and "[follow] 0 ..."
static void following(bool v) { if (!v && g_following) g_followEnd = GetTickCount(); g_following = v; }
static void addLine(const char* t, int dev) { AcquireSRWLockExclusive(&g_lineLock); if (!g_line) g_line = GetTickCount() / 1000; g_lines.push_back({++g_line, t, dev}); if (g_lines.size() > 20) g_lines.erase(g_lines.begin()); ReleaseSRWLockExclusive(&g_lineLock); }
static void (*g_heard)(const char* who, const char* text); static void (*g_tick)(); // devhand.h: what addons say, and a turn twice a second
static void hPrint(const AddonHost* h, const char* t) { if (t && !strcmp(h->name, "follow") && !strncmp(t, "[follow] ", 9) && (t[9] == '0' || t[9] == '1')) following(t[9] == '1'); addLine(t ? t : "", 0); if (g_heard) g_heard(h->name, t ? t : ""); }

// ---------- panels: painted on the CPU, and only when something in them changed ----------
struct Cmd { bool text; int align; float x, y, w, h, r; unsigned col; std::wstring s; bool operator==(const Cmd& o) const { return text == o.text && align == o.align && x == o.x && y == o.y && w == o.w && h == o.h && r == o.r && col == o.col && s == o.s; } };
struct Panel { float x = 0, y = 0, w = 0, h = 0; std::vector<Cmd> now, was; ID3D11ShaderResourceView* tex = 0; int tw = 0, th = 0; bool linear = false; };
static std::wstring wide(const char* s) { wchar_t b[512]; int n = MultiByteToWideChar(CP_UTF8, 0, s ? s : "", -1, b, 512); b[511] = 0; return n ? b : L""; }
struct Pen { // GDI text into a small bitmap; white on black, so brightness = coverage
    HDC dc; HFONT f; HGDIOBJ old;
    Pen(float px) { dc = CreateCompatibleDC(0); f = CreateFontW(-(int)(px + .5f), 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, 0, 0, ANTIALIASED_QUALITY, 0, L"Tahoma"); old = SelectObject(dc, f); }
    ~Pen() { SelectObject(dc, old); DeleteObject(f); DeleteDC(dc); }
    SIZE measure(const std::wstring& s) { SIZE z = {}; GetTextExtentPoint32W(dc, s.c_str(), (int)s.size(), &z); return z; }
};
static void blend(ptr::Image& m, int x, int y, unsigned col, float cover) {
    if (x < 0 || y < 0 || x >= m.w || y >= m.h) return; float a = (col >> 24) / 255.f * cover; if (a <= 0) return;
    BYTE* p = &m.px[(y * m.w + x) * 4]; float b = p[3] / 255.f, o = a + b * (1 - a);
    for (int c = 0; c < 3; c++) p[c] = (BYTE)(((col >> (16 - c * 8) & 255) * a + p[c] * b * (1 - a)) / o + .5f); p[3] = (BYTE)(o * 255 + .5f);
}
static void paint(ptr::Image& m, const Cmd& c, float k) {
    if (!c.text) { // rounded box, from the distance to its edge
        float x = c.x * k, y = c.y * k, w = c.w * k / 2, h = c.h * k / 2, r = fminf(c.r * k, fminf(w, h));
        for (int j = std::max(0, (int)y - 1); j < std::min(m.h, (int)(y + 2 * h) + 2); j++) for (int i = std::max(0, (int)x - 1); i < std::min(m.w, (int)(x + 2 * w) + 2); i++) {
            float u = fabsf(i + .5f - x - w) - w + r, v = fabsf(j + .5f - y - h) - h + r, d = hypotf(fmaxf(u, 0), fmaxf(v, 0)) + fminf(fmaxf(u, v), 0) - r; blend(m, i, j, c.col, fminf(1, fmaxf(0, .5f - d))); }
        return; }
    if (c.s.empty()) return; Pen pen(c.h * k); SIZE z = pen.measure(c.s); int w = std::min((int)z.cx + 2, m.w), h = std::min((int)z.cy, m.h); if (w <= 0 || h <= 0) return;
    BITMAPINFO b = {}; b.bmiHeader.biSize = sizeof b.bmiHeader; b.bmiHeader.biWidth = w; b.bmiHeader.biHeight = -h; b.bmiHeader.biPlanes = 1; b.bmiHeader.biBitCount = 32;
    BYTE* p = 0; HBITMAP bm = CreateDIBSection(pen.dc, &b, DIB_RGB_COLORS, (void**)&p, 0, 0); if (!bm) return; HGDIOBJ old = SelectObject(pen.dc, bm);
    SetTextColor(pen.dc, 0xffffff); SetBkMode(pen.dc, TRANSPARENT); TextOutW(pen.dc, 0, 0, c.s.c_str(), (int)c.s.size()); GdiFlush();
    int x = (int)(c.x * k - (c.align == 2 ? z.cx : c.align == 1 ? z.cx / 2.f : 0) + .5f), y = (int)(c.y * k + .5f);
    for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) blend(m, x + i, y + j, c.col, p[(j * w + i) * 4 + 1] / 255.f);
    SelectObject(pen.dc, old); DeleteObject(bm);
}
struct Canvas : AddonCanvas { // the pointer an addon gets is one of these
    std::vector<Panel> panels; int used = 0; float k = 1;
    static Canvas* me(const AddonCanvas* c) { return (Canvas*)c; }
    static void cPanel(const AddonCanvas* c, float x, float y, float w, float h) { auto m = me(c); if (m->used == 8) { m->used = 9; return; } if (m->used > 8) return; if ((int)m->panels.size() == m->used) m->panels.emplace_back(); Panel& p = m->panels[m->used++]; p.x = x; p.y = y; p.w = w; p.h = h; p.now.clear(); }
    static void add(const AddonCanvas* c, Cmd&& q) { auto m = me(c); if (m->used && m->used <= 8 && m->panels[m->used - 1].now.size() < 512) m->panels[m->used - 1].now.push_back(std::move(q)); }
    static void cBox(const AddonCanvas* c, float x, float y, float w, float h, float r, unsigned col) { if (w > 0 && h > 0) add(c, {false, 0, x, y, w, h, r, col, {}}); }
    static void cText(const AddonCanvas* c, float x, float y, float h, unsigned col, const char* s, int al) { if (h > 0 && h < 200) add(c, {true, al, x, y, 0, h, 0, col, wide(s)}); }
    static float cWidth(const AddonCanvas* c, float h, const char* s) { float k = me(c)->k; Pen p(h * k); return p.measure(wide(s)).cx / k; }
    Canvas() { size = sizeof(AddonCanvas); width = height = 0; frame = 0; panel = cPanel; box = cBox; text = cText; textWidth = cWidth; swapChain = 0; }
    void drop() { for (auto& p : panels) { ptr::drop(p.tex); p.was.clear(); } }
};

// ---------- notices: a line at the top of the screen for a few seconds. The core draws them, as the UI may be the thing that is just reloading ----------
struct Notice { std::string text; DWORD at; }; static std::vector<Notice> g_notices; static SRWLOCK g_noticeLock = SRWLOCK_INIT; static volatile LONG g_noticed; static volatile bool g_mayNotice = true; static Canvas g_board; enum { SHOWN = 6000 };
static void put(const char* b, bool may) {
    say("notice: %s", b); if (!may) return;
    AcquireSRWLockExclusive(&g_noticeLock); g_notices.push_back({b, 0}); if (g_notices.size() > 4) g_notices.erase(g_notices.begin()); g_noticed = 1; ReleaseSRWLockExclusive(&g_noticeLock);
}
static void notice(const char* f, ...) { char b[200]; va_list a; va_start(a, f); vsnprintf(b, sizeof b, f, a); va_end(a); put(b, g_mayNotice); } // any thread
static void warn(const char* f, ...) { char b[200]; va_list a; va_start(a, f); vsnprintf(b, sizeof b, f, a); va_end(a); put(b, true); } // something does not work: also for those who switched the notices off
static void board(Canvas& v) { // drawing thread
    AcquireSRWLockExclusive(&g_noticeLock); DWORD now = due::stamp(GetTickCount()); for (auto& n : g_notices) if (!n.at) n.at = now; /* its time runs from the first picture it is in */ while (!g_notices.empty() && now - g_notices[0].at > SHOWN) g_notices.erase(g_notices.begin()); auto l = g_notices; g_noticed = !l.empty(); ReleaseSRWLockExclusive(&g_noticeLock);
    float y = v.height * .11f; for (auto& n : l) { float w = Canvas::cWidth(&v, 16, n.text.c_str()) + 40; Canvas::cPanel(&v, (v.width - w) / 2, y, w, 34); Canvas::cBox(&v, 0, 0, w, 34, 5, 0xe0101318); Canvas::cBox(&v, 0, 0, 4, 34, 2, 0xffd9b45a); Canvas::cText(&v, w / 2, 8, 16, 0xffe6edf7, n.text.c_str(), 1); y += 40; }
}

// ---------- the addons ----------
static bool hCommand(const AddonHost*, const char*, const char*, void (*)(const char*));
struct Slot { AddonHost host = {}; char name[25] = "", dir[MAX_PATH + 64] = "", file[MAX_PATH + 128] = ""; HMODULE mod = 0; const Addon* a = 0; luaaddon::Script* lua = 0; bool script = false, told = false; FILETIME dll = {}, conf = {}; Canvas canvas; volatile LONG frames = 0; bool on = false, tried = false, marked = false, coming = false; /* a new version, and nobody has heard how that went */ volatile bool kept = false, again = false, busy = false; /* busy: starting anew at this moment, which is no error */ /* kept: off, as the last two starts did not get far. again: the player wants it all the same */ double slow = 0; int tries = 0; /* in a row its file could not be had: a virus scanner or a copy that is still going on */ };
static std::vector<Slot*> g_slots; static SRWLOCK g_lock = SRWLOCK_INIT; // guards `a`, held during frame()
static HANDLE g_thread, g_stopping; static volatile LONG g_last; /* of our thread and stop(): whoever comes second unloads the addons */ static volatile LONG g_active, g_changed; static ID3D11Device* g_dev; // g_changed: tell the settings menu
static LONGLONG g_until; static void hRest(const AddonHost*, long long t) { if (t > g_until) g_until = t; } // see rest()
struct Known { char name[25], title[51], about[204]; FILETIME says[2]; }; /* title from addon.ini, about from cards.ini; says: when cards.ini and options.ini were written */ static std::vector<Known> g_known; static SRWLOCK g_knownLock = SRWLOCK_INIT;
// ---------- chat commands: /name runs the file Scripts\\name, which sets a variable our UI watches; the UI logs its number ----------
struct Command { int id; Slot* slot; char name[21], help[80]; void (*run)(const char*); };
struct Entry { int id, who; Slot* slot; char text[41], why[80]; void (*run)(const char*); }; static std::vector<Entry> g_entries; // in our menu for a player; numbers and lock are those of the commands
static std::vector<Command> g_cmds; static SRWLOCK g_cmdLock = SRWLOCK_INIT; static int g_nextCmd; static char g_scripts[MAX_PATH + 16]; static const char MARK[] = "/option SwlPadArgs ", OLDER[] = "/setoption SwlPadArgs "; // the same function of the client, but after /setoption it writes "Changed variable ..." into the chat. OLDER: files of versions up to 0.1.0-pre.13
static bool ours(const char* f) { char b[sizeof OLDER] = ""; FILE* h = fopen(f, "rb"); if (!h) return false; fread(b, 1, sizeof OLDER - 1, h); fclose(h); return !strncmp(b, MARK, sizeof MARK - 1) || !strcmp(b, OLDER); }
static bool addCommand(Slot* s, int id, const char* name, const char* help, void (*run)(const char*)) {
    char f[MAX_PATH + 48]; snprintf(f, sizeof f, "%s%s", g_scripts, name); if (GetFileAttributesA(f) != INVALID_FILE_ATTRIBUTES && !ours(f)) return false; // a script of the player's
    AcquireSRWLockExclusive(&g_cmdLock); bool taken = false; for (auto& c : g_cmds) taken |= !strcmp(c.name, name);
    if (!taken) { if (FILE* h = fopen(f, "wb")) { fprintf(h, "%s\"%%1 %%2 %%3 %%4 %%5 %%6 %%7 %%8 %%9\"\n/option SwlPadCommand %d\n", MARK, id); fclose(h); Command c = {id, s, "", "", run}; lstrcpynA(c.name, name, sizeof c.name); lstrcpynA(c.help, help ? help : "", sizeof c.help); g_cmds.push_back(c); } else taken = true; }
    ReleaseSRWLockExclusive(&g_cmdLock); g_changed = 1; return !taken;
}
static void dropCommands(Slot* s) { // null: all of them
    AcquireSRWLockExclusive(&g_cmdLock); for (size_t i = 0; i < g_cmds.size();) { if (s && g_cmds[i].slot != s) { i++; continue; } char f[MAX_PATH + 48]; snprintf(f, sizeof f, "%s%s", g_scripts, g_cmds[i].name); if (ours(f)) DeleteFileA(f); g_cmds.erase(g_cmds.begin() + i); g_changed = 1; }
    for (size_t i = 0; i < g_entries.size();) if (s && g_entries[i].slot != s) i++; else { g_entries.erase(g_entries.begin() + i); g_changed = 1; } ReleaseSRWLockExclusive(&g_cmdLock);
}
static void (*g_report)(const char* words); // /padreport, see tell.h
static void ownCommands() { // numbers below 100 are carried out by the UI, see SwlPadChat.as
    CreateDirectoryA(g_scripts, 0); char p[MAX_PATH + 300]; snprintf(p, sizeof p, "%s*", g_scripts); WIN32_FIND_DATAA d; HANDLE h = FindFirstFileA(p, &d); // left over from a crash
    if (h != INVALID_HANDLE_VALUE) { do { snprintf(p, sizeof p, "%s%s", g_scripts, d.cFileName); if (!(d.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) && ours(p)) DeleteFileA(p); } while (FindNextFileA(h, &d)); FindClose(h); }
    static const char* const own[][2] = {{"pad", "the controller menu"}, {"padsettings", "the settings"}, {"padhud", "move and resize the HUD"}, {"padaddons", "switch addons on and off"}, {"padtarget", "tab targeting on or off"}, {"padhelp", "this list"}, {"padchat", "go through the chat with the controller"}, {"padecho", ""}, {"padmode", "the controller, or the game's own controls"}, {"padsetup", "how do you want to play?"}};
    int i = 0; for (auto& c : own) if (!addCommand(0, ++i, c[0], c[1], 0)) say("chat command /%s is not available", c[0]);
    if (!addCommand(0, 12, "padsprint", "sprint by itself outside fights: on or off", 0)) say("chat command /%s is not available", "padsprint"); // 11 is taken: /pad cost in SwlPadChat.as
    if (g_report && !addCommand(0, 99, "padreport", "report a problem; behind it, if you like, what happened. Makes a file and sends nothing", g_report)) say("chat command /%s is not available", "padreport");
}
static bool stamp(const char* f, FILETIME* t) { WIN32_FILE_ATTRIBUTE_DATA a; *t = {}; if (!GetFileAttributesExA(f, GetFileExInfoStandard, &a)) return false; *t = a.ftLastWriteTime; return true; }
static void unload(Slot& s) {
    s.kept = s.again = false;
    if (s.marked) { char m[MAX_PATH + 80]; snprintf(m, sizeof m, "%sstarting", s.dir); DeleteFileA(m); s.marked = false; }
    dropCommands(&s); motors::drop(&s.host);
    if (s.lua) { auto l = s.lua; AcquireSRWLockExclusive(&g_lock); s.lua = 0; s.canvas.drop(); ReleaseSRWLockExclusive(&g_lock); InterlockedDecrement(&g_active); luaaddon::close(l); say("addon %s: stopped", s.name); }
    if (!s.a) return; if (!strcmp(s.name, "stage")) hand::g_drop = 1; const Addon* a = s.a; AcquireSRWLockExclusive(&g_lock); s.a = 0; s.canvas.drop(); ReleaseSRWLockExclusive(&g_lock); InterlockedDecrement(&g_active);
    bool gone = !a->stop || a->stop(); motors::drop(&s.host); if (gone) { FreeLibrary(s.mod); DeleteFileA(s.file); say("addon %s: stopped", s.name); } else say("addon %s: still busy, left in memory", s.name), session::give(session::find(), say, 207, parts::PUTBACK);
    s.mod = 0; if (!strcmp(s.name, "follow")) following(false); if (!strcmp(s.name, "stage")) hand::g_drop = 1; // it may have asked for something while it was leaving
}
static bool hPerson(const AddonHost*, const char*, int, const char*, void (*)(const char*));
static void load(Slot& s) {
    enum { MOST = 10 }; s.tried = true; char src[MAX_PATH + 80], mark[MAX_PATH + 80], name[80], game[MAX_PATH + 32]; snprintf(src, sizeof src, "%saddon.dll", s.dir); snprintf(mark, sizeof mark, "%sstarting", s.dir);
    // The marker holds how many starts in a row did not get as far as 120 frames. One may be a game that was closed at once, so only the second keeps the addon off.
    FILETIME m; int unfinished = 0; if (stamp(mark, &m) && CompareFileTime(&s.dll, &m) <= 0) { if (FILE* f = fopen(mark, "rb")) { if (fscanf(f, "%d", &unfinished) != 1 || unfinished < 1) unfinished = 1; fclose(f); } else unfinished = 1; }
    if (unfinished > 1) { say("addon %s: the game did not survive its last two starts, so it stays off. Switch it off and on, or replace it, to try again", s.name); s.kept = true; return; }
    if (unfinished && !s.tries) say("addon %s: its last start was cut short, trying once more", s.name);
    static unsigned n; snprintf(name, sizeof name, "swlpad_%s_%lu_%lx_%u.dll", s.name, GetCurrentProcessId(), GetTickCount(), n++); snprintf(game, sizeof game, "%.*s", (int)(strlen(g_root) - strlen("swlpad\\addons\\")), g_root); // the game's folder
    if (!s.script && !copies::make(game, src, name, s.file, sizeof s.file)) { const DWORD e = GetLastError(); s.tries++; if (s.tries == 1 || s.tries == MOST) say(s.tries == 1 ? "addon %s: cannot copy it (%lu), trying on" : "addon %s: cannot load it (%lu)", s.name, e); if (s.tries == MOST) s.tries = -1; return; } // nothing of it has run, so this is no start that failed
    if (FILE* f = fopen(mark, "wb")) { fprintf(f, "%d", unfinished + 1); fclose(f); s.marked = true; }
    s.host = {ADDON_ABI, s.name, s.dir, hLog, hData, hSetting, hSave, hSaved, hCommand, hPrint, hand::offer, hRest, motors::offer, hPerson, motors::feel}; s.frames = 0; s.slow = 0;
    const struct Doing { DWORD what; Doing(const char* n) : what(steps::name(n)) { session::doing(session::find(), steps::ADDON, what); } ~Doing() { session::doing(session::find(), 0); } } doing(s.name); auto stands = [&](bool ok) { session::mark(session::find(), steps::ADDON | (ok ? 0 : steps::FAILED), doing.what); };
    if (s.script) { s.told = false; if (auto l = luaaddon::open(&s.host)) { AcquireSRWLockExclusive(&g_lock); s.lua = l; ReleaseSRWLockExclusive(&g_lock); InterlockedIncrement(&g_active); stands(true); say("addon %s: started, Lua", s.name); } else { stands(false); unload(s); } return; }
    typedef const Addon* (*Start)(const AddonHost*); Start go = 0; const Addon* a = 0;
    if ((s.mod = LoadLibraryA(s.file))) go = (Start)GetProcAddress(s.mod, "swlpad_addon"); DWORD e = GetLastError(); if (s.mod) s.tries = 0;
    if (!s.mod && s.tries >= 0 && ++s.tries < MOST) { if (s.tries == 1) say("addon %s: it does not load (%lu), trying on", s.name, e); DeleteFileA(s.file); unload(s); if (unfinished) if (FILE* f = fopen(mark, "wb")) { fprintf(f, "%d", unfinished); fclose(f); } return; } /* the mark is as it was */ if (!s.mod) s.tries = -1;
    if (go) { auto built = (const int*)GetProcAddress(s.mod, "swlpad_abi"); s.host.abi = !built ? 6 : *built; } // 6 did not say so yet; its host is the beginning of ours
    if (go && s.host.abi <= ADDON_ABI) a = go(&s.host);
    if (!a || a->abi != s.host.abi) { stands(false); if (a && a->stop) a->stop(); say(!go ? "addon %s: cannot load it (%lu)" : a || s.host.abi > ADDON_ABI ? "addon %s: made for another version" : "addon %s: refused to start", s.name, e); if (s.mod) FreeLibrary(s.mod); s.mod = 0; DeleteFileA(s.file); unload(s); return; }
    AcquireSRWLockExclusive(&g_lock); s.a = a; ReleaseSRWLockExclusive(&g_lock); InterlockedIncrement(&g_active); stands(true); say("addon %s: started, %s", s.name, a->title ? a->title : "");
}
static bool goodName(const char* s) { int n = 0; for (; s[n]; n++) if (!((s[n] >= 'a' && s[n] <= 'z') || (s[n] >= '0' && s[n] <= '9'))) return false; return n > 0 && n < 25; } // lower case and digits, as the settings menu can send them back
static bool hCommand(const AddonHost* h, const char* name, const char* help, void (*run)(const char*)) {
    if (!name || !run || !goodName(name) || strlen(name) > 20) { say("[%s] not a usable command name: %s", h->name, name ? name : "(none)"); return false; }
    bool ok = addCommand((Slot*)h, 100 + g_nextCmd++, name, help, run); say(ok ? "[%s] chat command /%s" : "[%s] chat command /%s is taken", h->name, name); return ok; // the host is the first thing in its slot
}
static bool hPerson(const AddonHost* h, const char* text, int who, const char* why, void (*run)(const char*)) {
    if (!run || (text && (!*text || (who != FOR_ANYBODY && who != FOR_GROUP)))) { say("[%s] not a usable entry for the menu of a player", h->name); return false; }
    Slot* s = (Slot*)h; int mine = 0; bool ok = true; AcquireSRWLockExclusive(&g_cmdLock); size_t i = 0; while (i < g_entries.size() && !(g_entries[i].slot == s && g_entries[i].run == run)) i++; for (auto& e : g_entries) mine += e.slot == s;
    if (!text) { if (i < g_entries.size()) g_entries.erase(g_entries.begin() + i); }
    else if (i == g_entries.size() && (mine >= 4 || i >= 16)) ok = false;
    else { if (i == g_entries.size()) g_entries.push_back({100 + g_nextCmd++, who, s, "", "", run}); Entry& e = g_entries[i]; e.who = who; lstrcpynA(e.text, text, sizeof e.text); lstrcpynA(e.why, why ? why : "", sizeof e.why); }
    ReleaseSRWLockExclusive(&g_cmdLock); g_changed = 1; if (!ok) say("[%s] no room for \"%s\" in the menu of a player", h->name, text); return ok;
}
static volatile LONG g_marks; // how often somebody marked the moment ("/perf mark", also from a slot): our UI then writes down how large names, fight numbers and signs are (SwlPadBig), and an addon may ask for the count, "marks"
static void marked(const char* name, const char* words) { if (strcmp(name, "perf") || _strnicmp(words, "mark", 4) || (words[4] && words[4] != ' ')) return; InterlockedIncrement(&g_marks); addLine("big", -1); }
static void command(int id, const char* words) { // the UI saw a command of an addon, or its entry was chosen. Looked up under g_lock, as in typed()
    AcquireSRWLockExclusive(&g_lock); Command c = {}; AcquireSRWLockShared(&g_cmdLock); for (auto& q : g_cmds) if (q.id == id) c = q; for (auto& q : g_entries) if (q.id == id) { c.slot = q.slot; c.run = q.run; } ReleaseSRWLockShared(&g_cmdLock);
    if (c.run && c.slot && (c.slot->a || c.slot->lua)) c.run(words); ReleaseSRWLockExclusive(&g_lock); if (!c.run) return; if (!c.slot) c.run(words); /* our own: it is part of this DLL and may take the lock itself */ else marked(c.name, words);
}
static bool typed(const char* name, const char* words) { // as if the player had typed it, from a thread of ours that holds no lock. Looked up under the lock, so that its addon cannot go away meanwhile
    AcquireSRWLockExclusive(&g_lock); Command c = {}; AcquireSRWLockShared(&g_cmdLock); for (auto& q : g_cmds) if (q.slot && q.run && !strcmp(q.name, name)) c = q; ReleaseSRWLockShared(&g_cmdLock); bool ok = c.run && (c.slot->a || c.slot->lua); if (ok) c.run(words); ReleaseSRWLockExclusive(&g_lock); if (ok) marked(name, words); return ok;
}
// ---------- options: options.ini says what the settings menu may change in addon.ini. Key=Title|b|default or Key=Title|n|default|min|max|step or Key=Title|c|words of a chat command of the addon, without the slash ----------
struct Option { char key[25], title[64], def[40]; bool number, act; double min, max, step; };
static std::vector<Option> options(const char* addon) {
    std::vector<Option> o; char f[MAX_PATH + 80]; static thread_local char b[16384]; snprintf(f, sizeof f, "%s%s\\options.ini", g_root, addon); GetPrivateProfileSectionA("Options", b, sizeof b, f);
    for (char* l = b; *l && o.size() < cards::MOST; l += strlen(l) + 1) {
        Option q = {}; char t = 0; char* e = strchr(l, '='); if (!e || e - l > 24 || e == l) continue; memcpy(q.key, l, e - l); bool good = true; for (char* k = q.key; *k; k++) good &= isalnum((BYTE)*k) != 0;
        int n = sscanf(e + 1, "%63[^|]|%c|%39[^|]|%lf|%lf|%lf", q.title, &t, q.def, &q.min, &q.max, &q.step); q.number = t == 'n'; q.act = t == 'c'; if (!q.act) { q.def[15] = 0; if (char w[16]; n >= 3 && otherDefault(f, q.key, w, sizeof w)) strcpy(q.def, w); }
        if (good && (((t == 'b' || t == 'c') && n == 3) || (t == 'n' && n == 6 && q.min < q.max && q.step > 0))) o.push_back(q); else say("addon %s: options.ini, cannot read %s", addon, q.key);
    }
    return o;
}
static bool setOption(const char* what, const char* val) { // "addon.Key"; only what options.ini allows. True: it is written
    char name[25] = ""; const char* k = strchr(what, '.'); if (!k || k - what > 24) return false; memcpy(name, what, k - what); k++; if (!goodName(name)) return false;
    for (auto& o : options(name)) if (!o.act && !strcmp(o.key, k)) { char* e; double v = strtod(val, &e); if (e == val || *e || !(o.number ? v >= o.min && v <= o.max : v == 0 || v == 1)) return false;
        char f[MAX_PATH + 80]; snprintf(f, sizeof f, "%s%s\\addon.ini", g_root, name); bool ok = inifile::click(f, k, val); if (ok) say("addon %s: %s=%s", name, k, val); else say("addon %s: %s could not be set to %s, as addon.ini cannot be written now", name, k, val); return ok; } return false; // the change restarts the addon
}
static bool runs(const char* name) { bool r = false; AcquireSRWLockShared(&g_lock); for (auto s : g_slots) r |= s->a && pad::ieq(s->name, name); ReleaseSRWLockShared(&g_lock); return r; }
static void again(const char* name) { AcquireSRWLockShared(&g_lock); for (auto s : g_slots) if (s->kept && pad::ieq(s->name, name)) s->again = true; ReleaseSRWLockShared(&g_lock); } // switched on in the menu, though it is on in the file already
static void newest(const char* dir, FILETIME* t) { // of a Lua addon's files, any of which restarts it
    char p[MAX_PATH + 80]; snprintf(p, sizeof p, "%s*.lua", dir); WIN32_FIND_DATAA d; HANDLE h = FindFirstFileA(p, &d); if (h == INVALID_HANDLE_VALUE) return; do if (CompareFileTime(&d.ftLastWriteTime, t) > 0) *t = d.ftLastWriteTime; while (FindNextFileA(h, &d)); FindClose(h);
}
static cards::Cards cardsOf(const char* addon) {
    char f[MAX_PATH + 80]; snprintf(f, sizeof f, "%s%s\\cards.ini", g_root, addon); FILE* h = fopen(f, "rb"); if (!h) return cards::Cards(); std::string t; char b[4096]; size_t n; while (t.size() < 131072 && (n = fread(b, 1, sizeof b, h)) > 0) t.append(b, n); fclose(h); return cards::parse(t.c_str());
}
static void scan() {
    char p[MAX_PATH + 80]; snprintf(p, sizeof p, "%s*", g_root); WIN32_FIND_DATAA d; std::vector<Known> k;
    HANDLE h = FindFirstFileA(p, &d); if (h != INVALID_HANDLE_VALUE) { do if ((d.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) && goodName(d.cFileName) && k.size() < 32) {
        char f[MAX_PATH + 80]; FILETIME t; snprintf(f, sizeof f, "%s%s\\addon.dll", g_root, d.cFileName); if (!stamp(f, &t)) { snprintf(f, sizeof f, "%s%s\\main.lua", g_root, d.cFileName); if (!stamp(f, &t)) continue; }
        Known n = {}; lstrcpynA(n.name, d.cFileName, 25); snprintf(f, sizeof f, "%s%s\\addon.ini", g_root, d.cFileName); GetPrivateProfileStringA("Addon", "Title", n.name, n.title, sizeof n.title, f); for (int i = 0; i < 2; i++) { snprintf(f, sizeof f, "%s%s\\%s", g_root, d.cFileName, i ? "options.ini" : "cards.ini"); stamp(f, &n.says[i]); }
        if (n.says[0].dwHighDateTime) { bool had = false; for (auto& q : g_known) if (!strcmp(q.name, n.name) && !CompareFileTime(&q.says[0], &n.says[0])) { memcpy(n.about, q.about, sizeof n.about); had = true; } if (!had) lstrcpynA(n.about, cardsOf(n.name).about.c_str(), sizeof n.about); } // read once, not at every look
        k.push_back(n);
    } while (FindNextFileA(h, &d)); FindClose(h); }
    bool same = k.size() == g_known.size(); for (size_t i = 0; same && i < k.size(); i++) same = !memcmp(&k[i], &g_known[i], sizeof(Known));
    if (!same) { AcquireSRWLockExclusive(&g_knownLock); g_known = k; ReleaseSRWLockExclusive(&g_knownLock); g_changed = 1; static int told = -1; if (told != (int)k.size()) say("addons: %d found", told = (int)k.size()); }
    for (auto& n : k) { bool have = false; for (auto s : g_slots) have |= !strcmp(s->name, n.name); if (have) continue; auto s = new Slot; strcpy(s->name, n.name); snprintf(s->dir, sizeof s->dir, "%s%s\\", g_root, n.name); AcquireSRWLockExclusive(&g_lock); g_slots.push_back(s); ReleaseSRWLockExclusive(&g_lock); }
    std::string off; for (auto s : g_slots) { if (WaitForSingleObject(g_stopping, 0) == WAIT_OBJECT_0) return; // the core goes, so nothing is started any more
        bool here = false; for (auto& n : k) here |= !strcmp(s->name, n.name); bool on = here && store::number("Addons", s->name, 0) != 0;
        char f[MAX_PATH + 80]; FILETIME a, b; snprintf(f, sizeof f, "%saddon.dll", s->dir); s->script = !stamp(f, &a); if (s->script) newest(s->dir, &a); snprintf(f, sizeof f, "%saddon.ini", s->dir); stamp(f, &b);
        bool code = s->tried && s->on && on && CompareFileTime(&a, &s->dll); // a new version of a running one
        bool fresh = CompareFileTime(&a, &s->dll) || CompareFileTime(&b, &s->conf); s->dll = a; s->conf = b;
        bool news = fresh || on != s->on, was = s->kept; const bool waited = s->tries > 0; if (s->again) { snprintf(f, sizeof f, "%sstarting", s->dir); DeleteFileA(f); say("addon %s: turned on again by the player", s->name); fresh = news = true; }
        if (s->on && !on) { unload(*s); snprintf(f, sizeof f, "%sstarting", s->dir); DeleteFileA(f); } // switching it off forgives a crash
        else if (on && (!s->tried || !s->on || fresh || s->tries > 0)) { if (fresh || !s->on) s->tries = 0; if (code) s->coming = true; s->busy = true; unload(*s); if (WaitForSingleObject(g_stopping, 0) != WAIT_OBJECT_0) load(*s); s->busy = false; if (s->coming && s->tries <= 0) { s->coming = false; char t[48]; snprintf(f, sizeof f, "%saddon.ini", s->dir); GetPrivateProfileStringA("Addon", "Title", s->name, t, sizeof t, f); notice(s->a || s->lua ? "Addon updated: %s" : "Addon updated, but it does not start: %s", t); } }
        if (!on) s->tries = 0, s->coming = false; news |= waited && s->tries <= 0; if (s->lua && s->lua->dead && !s->told) news = s->told = true;
        if (s->kept && !was) { snprintf(f, sizeof f, "%saddon.ini", s->dir); char t[48]; GetPrivateProfileStringA("Addon", "Title", s->name, t, sizeof t, f); off += (off.empty() ? "" : ", ") + std::string(t); }
        s->on = on; if (news) g_changed = 1; // only now is its state known
        if (s->marked && s->frames > 120) { snprintf(f, sizeof f, "%sstarting", s->dir); DeleteFileA(f); s->marked = false; }
    }
    if (!off.empty()) notice("The game ended early twice, so these addons stay off: %s", off.c_str()); // seen at the login already. In the world our UI asks, see SwlPadAgain
}
static void ends() { for (auto s : g_slots) { unload(*s); delete s; } g_slots.clear(); g_board.drop(); dropCommands(0); }
static void (*g_more)(); // a command of the core that has more to do, outside.h
static DWORD WINAPI run(void*) { ownCommands(); if (g_more) g_more(); do { if (store::g_ready) scan(); /* before, all of them would be off */ if (g_tick) g_tick(); } while (WaitForSingleObject(g_stopping, 500) == WAIT_TIMEOUT); if (InterlockedExchange(&g_last, 1)) ends(); return 0; }
static void start(const char* dir, void (*log)(const char*, ...)) {
    say = log; snprintf(g_root, sizeof g_root, "%sswlpad\\addons\\", dir); snprintf(g_scripts, sizeof g_scripts, "%sScripts\\", dir); g_stopping = CreateEventA(0, TRUE, FALSE, 0); g_thread = CreateThread(0, 0, run, 0, 0, 0);
}
enum { PATIENT = 35000 }; // as long as an addon may take to go: Perf gives itself 30 s to put everything back (addon.cpp, LEAVES), and our thread may be at that just now, because one of its settings was changed. The thread of the loader waits here, none of the game's
static bool stop() { // the loader has already stopped calling draw(). Two Perfs at once would change the same places in the client, so the next core does not come before its addons are out. false: our thread hangs in a file; then it takes them out itself as soon as it goes on
    SetEvent(g_stopping); if (WaitForSingleObject(g_thread, PATIENT) != WAIT_OBJECT_0 && !InterlockedExchange(&g_last, 1)) { say("addons: a file hangs, so they are stopped as soon as it goes on"); return false; }
    WaitForSingleObject(g_thread, 1000); ends(); CloseHandle(g_thread); CloseHandle(g_stopping); return true;
}
// The rows of the settings page, for bar.xml: values from swlpad.ini, titles from each addon.ini.
static std::string escaped(const char* s) { std::string t; for (; *s && t.size() < 280; s++) { if (*s == '&') t += "&amp;"; else if (*s == '<') t += "&lt;"; else if (*s == '"') t += "&quot;"; else if ((BYTE)*s >= 32) t += *s; } plaintext::whole(t); return t; }
static int lines(char* o, int cap) { // say.xml
    std::string t = "<Say>\n"; char l[64]; AcquireSRWLockShared(&g_lineLock); for (auto& x : g_lines) { if (x.dev) snprintf(l, sizeof l, "<D n=\"%010u\" i=\"%d\" c=\"", x.n, x.dev); else snprintf(l, sizeof l, "<L n=\"%010u\" t=\"", x.n); t += l + escaped(x.text.c_str()) + "\"/>\n"; } ReleaseSRWLockShared(&g_lineLock); t += "</Say>\n";
    if ((int)t.size() >= cap) { *o = 0; return 0; } strcpy(o, t.c_str()); return (int)t.size();
}
static int state(const char* name) { // 1 running, 0 off, 2 switched on but not running, 3 kept off after two starts that ended early
    if (!store::number("Addons", name, 0)) return 0; bool runs = false, tried = false, kept = false; AcquireSRWLockShared(&g_lock); for (auto s : g_slots) if (!strcmp(s->name, name)) runs = s->a || s->busy || s->tries > 0 || (s->lua && !s->lua->dead), tried = s->tried, kept = s->kept; ReleaseSRWLockShared(&g_lock); return kept ? 3 : runs || !tried ? 1 : 2;
}
static int describe(char* o, int cap) { // r: see state()
    std::string all; char l[1000]; AcquireSRWLockShared(&g_knownLock); auto known = g_known; ReleaseSRWLockShared(&g_knownLock);
    for (auto& k : known) {
        int r = state(k.name); bool on = r > 0;
        snprintf(l, sizeof l, "<V k=\"Addons.%s\" v=\"%d\" t=\"%s\" r=\"%d\"%s%s%s/>\n", k.name, on, escaped(k.title).c_str(), r, *k.about ? " i=\"" : "", escaped(k.about).c_str(), *k.about ? "\"" : ""); all += l; if (!on) continue;
        char f[MAX_PATH + 80], v[24]; snprintf(f, sizeof f, "%s%s\\addon.ini", g_root, k.name);
        for (auto& q : options(k.name)) if (!q.act) { GetPrivateProfileStringA("Settings", q.key, q.def, v, sizeof v, f); snprintf(l, sizeof l, "<V k=\"Addon.%s.%s\" v=\"%s\" t=\"%s\" y=\"%c\" d=\"%s\" a=\"%g\" b=\"%g\" s=\"%g\"/>\n", k.name, q.key, escaped(v).c_str(), escaped(q.title).c_str(), q.number ? 'n' : 'b', escaped(q.def).c_str(), q.min, q.max, q.step); all += l; }
    }
    AcquireSRWLockShared(&g_cmdLock); for (auto& c : g_cmds) { snprintf(l, sizeof l, "<C n=\"%s\" h=\"%s\"/>\n", c.name, escaped(c.help).c_str()); all += l; }
    for (auto& e : g_entries) { snprintf(l, sizeof l, "<E e=\"%d\" w=\"%d\" t=\"%s\" h=\"%s\"/>\n", e.id, e.who, escaped(e.text).c_str(), escaped(e.why).c_str()); all += l; } ReleaseSRWLockShared(&g_cmdLock);
    if ((int)all.size() >= cap) { *o = 0; return 0; } strcpy(o, all.c_str()); return (int)all.size();
}
// One addon with all it says about itself, for its page in our window: addon.xml, written when the UI asks with "addon <n> <name>". These texts are long, so they are not in bar.xml, which is read at every change of a setting.
static std::string page(const char* name, unsigned n) {
    Known k = {}; AcquireSRWLockShared(&g_knownLock); for (auto& q : g_known) if (!strcmp(q.name, name)) k = q; ReleaseSRWLockShared(&g_knownLock); if (!*k.name) return "";
    using cards::xml; auto c = cardsOf(name); std::string o, groups; char f[MAX_PATH + 80], opt[MAX_PATH + 80], v[24], l[200]; snprintf(f, sizeof f, "%s%s\\addon.ini", g_root, name); snprintf(opt, sizeof opt, "%s%s\\options.ini", g_root, name); for (auto& g : c.groups) groups += (groups.empty() ? "" : "|") + xml(g);
    snprintf(l, sizeof l, "<Addon n=\"%u\" k=\"%s\" r=\"%d\" t=\"", n, name, state(name)); o = l + xml(k.title) + "\" i=\"" + xml(c.about) + "\" g=\"" + groups + "\">\n";
    for (auto& q : options(name)) {
        if (q.act) *v = 0; else GetPrivateProfileStringA("Settings", q.key, q.def, v, sizeof v, f); const char* t = q.title; while (*t == ' ') t++;
        snprintf(l, sizeof l, "<O k=\"%s\" y=\"%c\" a=\"%g\" b=\"%g\" s=\"%g\" v=\"", q.key, q.act ? 'c' : q.number ? 'n' : 'b', q.min, q.max, q.step); o += l + xml(v) + "\" d=\"" + xml(q.def) + "\" t=\"" + xml(t) + "\"";
        if (const cards::Card* w = c.find(q.key)) { auto put = [&](const char* as, const std::string& s) { if (!s.empty()) o += std::string(" ") + as + "=\"" + xml(s) + "\""; }; put("g", w->group); put("n", w->name); put("i", w->about); put("c", w->notice); put("m", w->measured); put("z", w->state); char there[16]; put("e", !w->wanted.empty() && otherDefault(opt, q.key, there, sizeof there) ? there : w->wanted); } // what has a default of its own on real Windows is recommended there as that, or "Use the recommended settings" would undo it
        o += "/>\n";
    }
    AcquireSRWLockShared(&g_cmdLock); for (auto& q : g_cmds) if (q.slot && !strcmp(q.slot->name, name)) o += std::string("<C n=\"") + q.name + "\" d=\"" + std::to_string(q.id) + "\" h=\"" + xml(q.help) + "\"/>\n"; ReleaseSRWLockShared(&g_cmdLock); return o + "</Addon>\n";
}
// The wait an addon has asked for: a precise timer for most of it, the last bit by looking at the clock.
static void rest() {
    LONGLONG t = g_until; g_until = 0; if (!t) return; LARGE_INTEGER f, n; QueryPerformanceFrequency(&f); QueryPerformanceCounter(&n); if (t - n.QuadPart > f.QuadPart / 10) t = n.QuadPart + f.QuadPart / 10;
    typedef HANDLE (WINAPI *Make)(void*, LPCWSTR, DWORD, DWORD); static struct Timer { HANDLE h; Timer() { auto m = (Make)GetProcAddress(GetModuleHandleA("kernel32.dll"), "CreateWaitableTimerExW"); h = m ? m(0, 0, 2, TIMER_ALL_ACCESS) : 0; if (!h) h = CreateWaitableTimerA(0, FALSE, 0); } ~Timer() { if (h) CloseHandle(h); } } w; // 2: high resolution
    LONGLONG d = (t - n.QuadPart) * 10000000 / f.QuadPart - 5000; if (d > 0 && w.h) { LARGE_INTEGER due; due.QuadPart = -d; if (SetWaitableTimer(w.h, &due, 0, 0, 0, FALSE)) WaitForSingleObject(w.h, 100); }
    do { YieldProcessor(); QueryPerformanceCounter(&n); } while (n.QuadPart < t);
}
static bool g_paints; // there was something of theirs on the screen last time
static void draw(ptr::Painter& paintr, IDXGISwapChain* sc, ID3D11Device* dev, ID3D11DeviceContext1* c, ID3D11RenderTargetView* rtv, const D3D11_TEXTURE2D_DESC& d) {
    static LARGE_INTEGER f; if (!f.QuadPart) QueryPerformanceFrequency(&f); float k = ptr::unit(d.Height); bool lin = ptr::isLinear(d.Format); if (!paintr.ready(dev)) return;
    AcquireSRWLockExclusive(&g_lock); g_paints = false; if (g_dev != dev) { g_dev = dev; for (auto s : g_slots) s->canvas.drop(); g_board.drop(); }
    auto put = [&](Canvas& v) { g_paints |= v.used > 0; for (int i = 0; rtv && i < v.used && i < 8; i++) { Panel& p = v.panels[i]; int w = (int)ceilf(p.w * k), h = (int)ceilf(p.h * k); if (w < 1 || h < 1 || w > 2048 || h > 2048) continue;
            if (!p.tex || w != p.tw || h != p.th || lin != p.linear || !(p.now == p.was)) { ptr::drop(p.tex); ptr::Image m; m.w = w; m.h = h; m.px.assign(w * h * 4, 0); for (auto& q : p.now) paint(m, q, k); ptr::texture(dev, m, lin, &p.tex); p.tw = w; p.th = h; p.linear = lin; p.was = p.now; }
            if (p.tex) paintr.quad(c, rtv, p.tex, (float)(int)(p.x * k + .5f), (float)(int)(p.y * k + .5f), (float)w, (float)h); } };
    for (auto s : g_slots) { if (!s->a && !s->lua) continue; s->frames++; const bool unseen = hand::g_live && strcmp(s->name, "stage"); if (unseen && hand::g_live != stage::PLAYING) continue; /* not in the pictures. While the player plays they go on, as the game may run better for them, but show nothing */ if (s->lua ? s->lua->dead : !s->a->frame) continue;
        Canvas& v = s->canvas; v.k = k; v.width = d.Width / k; v.height = d.Height / k; v.swapChain = sc; v.used = 0; LARGE_INTEGER t0, t1; QueryPerformanceCounter(&t0); if (s->lua) luaaddon::frame(s->lua, &v); else s->a->frame(&v); v.frame++;
        if (!unseen) put(v);
        QueryPerformanceCounter(&t1); if (s->slow >= 0) { s->slow = s->slow * .98 + (t1.QuadPart - t0.QuadPart) * 1000. / f.QuadPart * .02; if (s->frames > 300 && s->slow > 3) { say("addon %s: slow, %.1f ms a frame", s->name, s->slow); s->slow = -1; } } }
    if (g_noticed && !hand::g_live) { Canvas& v = g_board; v.k = k; v.width = d.Width / k; v.height = d.Height / k; v.used = 0; board(v); put(v); }
    ReleaseSRWLockExclusive(&g_lock); rest();
}
}
