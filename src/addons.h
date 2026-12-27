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
#include "pointer.h"
namespace addons {
static void (*say)(const char*, ...); static char g_root[MAX_PATH + 32], g_ini[MAX_PATH + 16];

// ---------- game data, sent by the UI ----------
struct Datum { char key[24], val[128]; }; static Datum g_data[64]; static int g_count; static SRWLOCK g_dataLock = SRWLOCK_INIT;
static void setData(const char* k, const char* v) {
    AcquireSRWLockExclusive(&g_dataLock); int i = 0; while (i < g_count && strcmp(g_data[i].key, k)) i++;
    if (i < 64) { if (i == g_count) { g_count++; lstrcpynA(g_data[i].key, k, 24); } lstrcpynA(g_data[i].val, v, 128); } ReleaseSRWLockExclusive(&g_dataLock);
}
static int hData(const AddonHost*, const char* k, char* o, int n) {
    int r = -1; if (n > 0) *o = 0; AcquireSRWLockShared(&g_dataLock);
    for (int i = 0; i < g_count; i++) if (!strcmp(g_data[i].key, k)) { r = (int)strlen(g_data[i].val); if (n > 0) lstrcpynA(o, g_data[i].val, n); }
    ReleaseSRWLockShared(&g_dataLock); return r;
}
static void hLog(const AddonHost* h, const char* f, ...) { char b[512]; va_list a; va_start(a, f); vsnprintf(b, sizeof b, f, a); va_end(a); say("[%s] %s", h->name, b); }
static int ini(const AddonHost* h, const char* file, const char* sec, const char* k, const char* d, char* o, int n) { char p[MAX_PATH + 80]; snprintf(p, sizeof p, "%s%s", h->dir, file); return (int)GetPrivateProfileStringA(sec, k, d, o, n, p); }
static int hSetting(const AddonHost* h, const char* k, const char* d, char* o, int n) { return ini(h, "addon.ini", "Settings", k, d, o, n); }
static int hSaved(const AddonHost* h, const char* k, const char* d, char* o, int n) { return ini(h, "saved.ini", "Saved", k, d, o, n); }
static void hSave(const AddonHost* h, const char* k, const char* v) { char p[MAX_PATH + 80]; snprintf(p, sizeof p, "%ssaved.ini", h->dir); WritePrivateProfileStringA("Saved", k, v, p); }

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

// ---------- the addons ----------
struct Slot { AddonHost host = {}; char name[25] = "", dir[MAX_PATH + 64] = "", file[MAX_PATH + 80] = ""; HMODULE mod = 0; const Addon* a = 0; FILETIME dll = {}, conf = {}; Canvas canvas; volatile LONG frames = 0; bool on = false, tried = false, marked = false; double slow = 0; };
static std::vector<Slot*> g_slots; static SRWLOCK g_lock = SRWLOCK_INIT; // guards `a`, held during frame()
static HANDLE g_thread, g_stopping; static volatile LONG g_active, g_changed; static ID3D11Device* g_dev; // g_changed: tell the settings menu
struct Known { char name[25], title[48]; }; static std::vector<Known> g_known; static SRWLOCK g_knownLock = SRWLOCK_INIT;
static bool stamp(const char* f, FILETIME* t) { WIN32_FILE_ATTRIBUTE_DATA a; *t = {}; if (!GetFileAttributesExA(f, GetFileExInfoStandard, &a)) return false; *t = a.ftLastWriteTime; return true; }
static void unload(Slot& s) {
    if (s.marked) { char m[MAX_PATH + 80]; snprintf(m, sizeof m, "%sstarting", s.dir); DeleteFileA(m); s.marked = false; }
    if (!s.a) return; const Addon* a = s.a; AcquireSRWLockExclusive(&g_lock); s.a = 0; s.canvas.drop(); ReleaseSRWLockExclusive(&g_lock); InterlockedDecrement(&g_active);
    if (!a->stop || a->stop()) { FreeLibrary(s.mod); DeleteFileA(s.file); say("addon %s: stopped", s.name); } else say("addon %s: still busy, left in memory", s.name);
    s.mod = 0;
}
static void load(Slot& s) {
    s.tried = true; char src[MAX_PATH + 80], mark[MAX_PATH + 80], tmp[MAX_PATH]; snprintf(src, sizeof src, "%saddon.dll", s.dir); snprintf(mark, sizeof mark, "%sstarting", s.dir);
    FILETIME m; if (stamp(mark, &m) && CompareFileTime(&s.dll, &m) <= 0) { say("addon %s: the game did not survive its last start, so it stays off. Switch it off and on, or replace it, to try again", s.name); return; }
    if (FILE* f = fopen(mark, "wb")) { fclose(f); s.marked = true; }
    static unsigned n; GetTempPathA(sizeof tmp, tmp); snprintf(s.file, sizeof s.file, "%sswlpad_%s_%lu_%lx_%u.dll", tmp, s.name, GetCurrentProcessId(), GetTickCount(), n++); // a copy, so the original can be replaced
    typedef const Addon* (*Start)(const AddonHost*); Start go = 0; const Addon* a = 0;
    if (CopyFileA(src, s.file, FALSE) && (s.mod = LoadLibraryA(s.file))) go = (Start)GetProcAddress(s.mod, "swlpad_addon"); DWORD e = GetLastError();
    s.host = {ADDON_ABI, s.name, s.dir, hLog, hData, hSetting, hSave, hSaved}; if (go) a = go(&s.host);
    if (!a || a->abi != ADDON_ABI) { if (a && a->stop) a->stop(); say(!go ? "addon %s: cannot load it (%lu)" : a ? "addon %s: made for another version" : "addon %s: refused to start", s.name, e); if (s.mod) FreeLibrary(s.mod); s.mod = 0; DeleteFileA(s.file); unload(s); return; }
    s.frames = 0; s.slow = 0; AcquireSRWLockExclusive(&g_lock); s.a = a; ReleaseSRWLockExclusive(&g_lock); InterlockedIncrement(&g_active); say("addon %s: started, %s", s.name, a->title ? a->title : "");
}
static bool goodName(const char* s) { int n = 0; for (; s[n]; n++) if (!((s[n] >= 'a' && s[n] <= 'z') || (s[n] >= '0' && s[n] <= '9'))) return false; return n > 0 && n < 25; } // lower case and digits, as the settings menu can send them back
static void scan() {
    char p[MAX_PATH + 80]; snprintf(p, sizeof p, "%s*", g_root); WIN32_FIND_DATAA d; std::vector<Known> k;
    HANDLE h = FindFirstFileA(p, &d); if (h != INVALID_HANDLE_VALUE) { do if ((d.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) && goodName(d.cFileName) && k.size() < 32) {
        char f[MAX_PATH + 80]; FILETIME t; snprintf(f, sizeof f, "%s%s\\addon.dll", g_root, d.cFileName); if (!stamp(f, &t)) continue;
        Known n = {}; lstrcpynA(n.name, d.cFileName, 25); snprintf(f, sizeof f, "%s%s\\addon.ini", g_root, d.cFileName); GetPrivateProfileStringA("Addon", "Title", n.name, n.title, sizeof n.title, f); k.push_back(n);
    } while (FindNextFileA(h, &d)); FindClose(h); }
    bool same = k.size() == g_known.size(); for (size_t i = 0; same && i < k.size(); i++) same = !memcmp(&k[i], &g_known[i], sizeof(Known));
    if (!same) { AcquireSRWLockExclusive(&g_knownLock); g_known = k; ReleaseSRWLockExclusive(&g_knownLock); g_changed = 1; say("addons: %d found", (int)k.size()); }
    for (auto& n : k) { bool have = false; for (auto s : g_slots) have |= !strcmp(s->name, n.name); if (have) continue; auto s = new Slot; strcpy(s->name, n.name); snprintf(s->dir, sizeof s->dir, "%s%s\\", g_root, n.name); AcquireSRWLockExclusive(&g_lock); g_slots.push_back(s); ReleaseSRWLockExclusive(&g_lock); }
    for (auto s : g_slots) {
        bool here = false; for (auto& n : k) here |= !strcmp(s->name, n.name); bool on = here && GetPrivateProfileIntA("Addons", s->name, 0, g_ini) != 0;
        char f[MAX_PATH + 80]; FILETIME a, b; snprintf(f, sizeof f, "%saddon.dll", s->dir); stamp(f, &a); snprintf(f, sizeof f, "%saddon.ini", s->dir); stamp(f, &b);
        bool fresh = CompareFileTime(&a, &s->dll) || CompareFileTime(&b, &s->conf); s->dll = a; s->conf = b;
        if (s->on && !on) { unload(*s); snprintf(f, sizeof f, "%sstarting", s->dir); DeleteFileA(f); } // switching it off forgives a crash
        else if (on && (!s->tried || !s->on || fresh)) { unload(*s); load(*s); }
        s->on = on; if (s->marked && s->frames > 120) { snprintf(f, sizeof f, "%sstarting", s->dir); DeleteFileA(f); s->marked = false; }
    }
}
static DWORD WINAPI run(void*) { do scan(); while (WaitForSingleObject(g_stopping, 500) == WAIT_TIMEOUT); return 0; }
static void start(const char* dir, const char* iniFile, void (*log)(const char*, ...)) {
    say = log; snprintf(g_root, sizeof g_root, "%sswlpad\\addons\\", dir); lstrcpynA(g_ini, iniFile, sizeof g_ini); g_stopping = CreateEventA(0, TRUE, FALSE, 0); g_thread = CreateThread(0, 0, run, 0, 0, 0);
}
static bool stop() { // the loader has already stopped calling draw()
    SetEvent(g_stopping); if (WaitForSingleObject(g_thread, 3000) != WAIT_OBJECT_0) return false;
    for (auto s : g_slots) { unload(*s); delete s; } g_slots.clear(); CloseHandle(g_thread); CloseHandle(g_stopping); return true;
}
// The rows of the settings page, for bar.xml: values from swlpad.ini, titles from each addon.ini.
static int describe(char* o, int cap) {
    int n = 0; *o = 0; AcquireSRWLockShared(&g_knownLock);
    for (auto& k : g_known) { char t[300]; int m = 0; for (const char* s = k.title; *s && m < 280; s++) { const char* e = *s == '&' ? "&amp;" : *s == '<' ? "&lt;" : *s == '"' ? "&quot;" : 0; if (e) m += snprintf(t + m, sizeof t - m, "%s", e); else if ((BYTE)*s >= 32) t[m++] = *s; } t[m] = 0;
        char l[400]; int w = snprintf(l, sizeof l, "<V k=\"Addons.%s\" v=\"%d\" t=\"%s\"/>\n", k.name, GetPrivateProfileIntA("Addons", k.name, 0, g_ini) != 0, t); if (w > 0 && w < (int)sizeof l && n + w < cap) { strcpy(o + n, l); n += w; } }
    ReleaseSRWLockShared(&g_knownLock); return n;
}
static void draw(ptr::Painter& paintr, IDXGISwapChain* sc, ID3D11Device* dev, ID3D11DeviceContext1* c, ID3D11RenderTargetView* rtv, const D3D11_TEXTURE2D_DESC& d) {
    static LARGE_INTEGER f; if (!f.QuadPart) QueryPerformanceFrequency(&f); float k = ptr::unit(d.Height); bool lin = ptr::isLinear(d.Format); if (!paintr.ready(dev)) return;
    AcquireSRWLockExclusive(&g_lock); if (g_dev != dev) { g_dev = dev; for (auto s : g_slots) s->canvas.drop(); }
    for (auto s : g_slots) { if (!s->a) continue; s->frames++; if (!s->a->frame) continue;
        Canvas& v = s->canvas; v.k = k; v.width = d.Width / k; v.height = d.Height / k; v.swapChain = sc; v.used = 0; LARGE_INTEGER t0, t1; QueryPerformanceCounter(&t0); s->a->frame(&v); v.frame++;
        for (int i = 0; i < v.used && i < 8; i++) { Panel& p = v.panels[i]; int w = (int)ceilf(p.w * k), h = (int)ceilf(p.h * k); if (w < 1 || h < 1 || w > 2048 || h > 2048) continue;
            if (!p.tex || w != p.tw || h != p.th || lin != p.linear || !(p.now == p.was)) { ptr::drop(p.tex); ptr::Image m; m.w = w; m.h = h; m.px.assign(w * h * 4, 0); for (auto& q : p.now) paint(m, q, k); ptr::texture(dev, m, lin, &p.tex); p.tw = w; p.th = h; p.linear = lin; p.was = p.now; }
            if (p.tex) paintr.quad(c, rtv, p.tex, (float)(int)(p.x * k + .5f), (float)(int)(p.y * k + .5f), (float)w, (float)h); }
        QueryPerformanceCounter(&t1); if (s->slow >= 0) { s->slow = s->slow * .98 + (t1.QuadPart - t0.QuadPart) * 1000. / f.QuadPart * .02; if (s->frames > 300 && s->slow > 3) { say("addon %s: slow, %.1f ms a frame", s->name, s->slow); s->slow = -1; } } }
    ReleaseSRWLockExclusive(&g_lock);
}
}
