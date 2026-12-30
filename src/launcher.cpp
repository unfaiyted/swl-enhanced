// The controller in Funcom's launcher (ClientPatcher.exe). A DLL of its own that the loader starts there and nowhere else; nothing of the core or the addons is in it.
// It presses only what the player presses: what and when is decided in launch.h. It reads places, numbers and yes/no of the launcher's Flash, never a text; no command line, no file but swlpad.ini; it sends nothing.
// Two entries in the program's list of borrowed functions are ours while its window is there: UpdateLayeredWindow (a picture is ready) and GetCursorPos (only during a message of ours). Study: docs/client/launcher.md
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <windowsx.h>
#include <stdio.h>
#include <stdarg.h>
#include "launchdraw.h"
#include "launcherknown.h"
#include "hidpad.h"
#include "xpad.h"

static FILE* g_log; static CRITICAL_SECTION g_logLock; static int g_lines;
static void logf_(const char* f, ...) {
    EnterCriticalSection(&g_logLock); if (g_log && g_lines++ < 2000) { SYSTEMTIME t; GetLocalTime(&t); fprintf(g_log, "%02d:%02d:%02d.%03d ", t.wHour, t.wMinute, t.wSecond, t.wMilliseconds); va_list a; va_start(a, f); vfprintf(g_log, f, a); va_end(a); fputc('\n', g_log); fflush(g_log); } LeaveCriticalSection(&g_logLock);
}
static BYTE* g_base; static const LauncherKnown* g_known;
template <class T> static T& at(DWORD rva) { return *(T*)(g_base + rva); }

// ---------- is this the launcher we know ----------
static bool readable(const void* p, size_t n) { MEMORY_BASIC_INFORMATION m; if (!VirtualQuery(p, &m, sizeof m) || m.State != MEM_COMMIT || m.Protect & (PAGE_NOACCESS | PAGE_GUARD)) return false; return (BYTE*)p + n <= (BYTE*)m.BaseAddress + m.RegionSize; }
static bool inImage(const void* p) { return (BYTE*)p >= g_base && (BYTE*)p < g_base + g_known->size; }
static bool same(const BYTE* p, const char* hex) { auto d = [](char c) { return c <= '9' ? c - '0' : (c | 32) - 'a' + 10; }; size_t n = strlen(hex) / 2; if (!readable(p, n)) return false; for (size_t i = 0; i < n; i++) if (hex[i * 2] != '?' && p[i] != (d(hex[i * 2]) << 4 | d(hex[i * 2 + 1]))) return false; return true; }
static void** importSlot(const char* name) {
    auto nt = (IMAGE_NT_HEADERS*)(g_base + ((IMAGE_DOS_HEADER*)g_base)->e_lfanew); auto& dir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT]; if (!dir.VirtualAddress) return 0;
    for (auto d = (IMAGE_IMPORT_DESCRIPTOR*)(g_base + dir.VirtualAddress); d->Name; d++) { if (_stricmp((char*)g_base + d->Name, "USER32.dll") || !d->OriginalFirstThunk) continue;
        auto n = (IMAGE_THUNK_DATA*)(g_base + d->OriginalFirstThunk), a = (IMAGE_THUNK_DATA*)(g_base + d->FirstThunk); for (; n->u1.AddressOfData; n++, a++) if (!IMAGE_SNAP_BY_ORDINAL(n->u1.Ordinal) && !strcmp((char*)((IMAGE_IMPORT_BY_NAME*)(g_base + n->u1.AddressOfData))->Name, name)) return (void**)&a->u1.Function; }
    return 0;
}
static bool setSlot(void** s, void* v) { DWORD o; if (!VirtualProtect(s, sizeof v, PAGE_READWRITE, &o)) return false; InterlockedExchangePointer(s, v); VirtualProtect(s, sizeof v, o, &o); return true; }
static bool known() {
    auto nt = (IMAGE_NT_HEADERS*)(g_base + ((IMAGE_DOS_HEADER*)g_base)->e_lfanew); if (nt->FileHeader.TimeDateStamp != g_known->stamp || nt->OptionalHeader.SizeOfImage != g_known->size) { logf_("another version of the launcher (%08lX): nothing is done here", nt->FileHeader.TimeDateStamp); return false; }
    for (auto& c : g_known->code) if (!same(g_base + c.at, c.bytes)) { logf_("this launcher is not as expected (%s): nothing is done here", c.what); return false; }
    if (importSlot("GetCursorPos") != &at<void*>(g_known->getCursorPos) || importSlot("UpdateLayeredWindow") != &at<void*>(g_known->updateLayered)) { logf_("this launcher is not as expected (its functions): nothing is done here"); return false; }
    return true;
}

// ---------- the controller, as its thread sees it ----------
static volatile LONG g_held, g_pressed, g_lx, g_ly, g_ry, g_pad /* 0 none, 1 with shapes, 2 with letters */, g_giveUp, g_off; static HWND volatile g_wnd;

// ---------- in the launcher's own thread, after each of its pictures ----------
typedef BOOL (WINAPI *LayeredFn)(HWND, HDC, POINT*, SIZE*, HDC, POINT*, COLORREF, BLENDFUNCTION*, DWORD); typedef BOOL (WINAPI *CursorFn)(POINT*); static LayeredFn oLayered; static CursorFn oCursor;
static bool g_fake; static POINT g_fakeAt; static DWORD g_main; // the pointer's place for the one message being sent; the launcher asks once for each
static BOOL WINAPI hCursor(POINT* p) { if (p && GetCurrentThreadId() == g_main && g_fake) { g_fake = false; *p = g_fakeAt; return TRUE; } return oCursor(p); }
static void say(UINT msg, WPARAM w, float x, float y) { HWND h = g_wnd; RECT r; if (g_off || !IsWindow(h) || !GetWindowRect(h, &r)) return; g_fakeAt = {r.left + (int)x, r.top + (int)y}; g_fake = true; SendMessageW(h, msg, w, msg == WM_MOUSEWHEEL ? MAKELPARAM(g_fakeAt.x, g_fakeAt.y) : MAKELPARAM((int)x, (int)y)); g_fake = false; }
struct GfxValue { struct Owner { void** table; }* owner; DWORD type; union { double number; bool yes; void* thing; } u; DWORD more[2]; };
static_assert(sizeof(GfxValue) == 0x18, "as the launcher has it");
typedef bool (__attribute__((thiscall)) *GetVarFn)(void*, GfxValue*, const char*);
static void* movie() { // the Flash, if it is there and looks like it
    void* m = at<void*>(g_known->movie); if (!m) return 0; static void* good; if (m == good) return m; if (!readable(m, 16)) return 0;
    void** inner = ((void***)m)[3]; if (!inner || !readable(inner, 4)) return 0; void** table = (void**)*inner; if (!inImage(table) || !readable(table, 0xA4) || !inImage(table[0xA0 / 4])) return 0; return good = m; }
static char ask(void* m, const char* name, double* out) {
    GfxValue v; ZeroMemory(&v, sizeof v); *out = 0; if (!((GetVarFn)(g_base + g_known->getVariable))(m, &v, name)) return 0;
    if (v.type & 0x40) { if (v.owner) { typedef void (__attribute__((thiscall)) *DropFn)(void*, GfxValue*, void*); ((DropFn)v.owner->table[2])(v.owner, &v, v.u.thing); } return 0; } // a text or a thing: given back unread
    switch (v.type & 0x8F) { case 2: *out = v.u.yes; return 'b'; case 5: *out = v.u.number; return 'n'; } return 0;
}
static char g_names[launch::VALUES][launch::NAME]; static launch::Brain g_brain;
static HDC g_dc; static HBITMAP g_bmp; static uint32_t* g_px; static BYTE* g_ink[launch::WORDS]; static launch::Mask g_mask[launch::WORDS];
static bool canvas() {
    if (g_px) return true; static bool tried; if (tried) return false; tried = true; BITMAPINFO b = {}; b.bmiHeader = {sizeof(BITMAPINFOHEADER), launch::W, -launch::H, 1, 32, BI_RGB}; void* p = 0;
    if (!(g_dc = CreateCompatibleDC(0)) || !(g_bmp = CreateDIBSection(g_dc, &b, DIB_RGB_COLORS, &p, 0, 0))) return false; SelectObject(g_dc, g_bmp);
    HFONT f = CreateFontA(-14, 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, 0, 0, ANTIALIASED_QUALITY, FF_SWISS, "Segoe UI"); HGDIOBJ was = SelectObject(g_dc, f); SetTextColor(g_dc, RGB(255, 255, 255)); SetBkColor(g_dc, 0);
    for (int i = 0; i < launch::WORDS; i++) { SIZE s = {}; int n = lstrlenA(launch::words[i]); GetTextExtentPoint32A(g_dc, launch::words[i], n, &s); if (s.cx < 1 || s.cx > 300 || s.cy < 1 || s.cy > 40) s = {1, 1}; RECT r = {0, 0, s.cx, s.cy}; ExtTextOutA(g_dc, 0, 0, ETO_OPAQUE, &r, launch::words[i], n, 0); GdiFlush();
        BYTE* m = g_ink[i] = (BYTE*)malloc(s.cx * s.cy); if (!m) return false; for (int y = 0; y < s.cy; y++) for (int x = 0; x < s.cx; x++) m[y * s.cx + x] = (BYTE)(((uint32_t*)p)[y * launch::W + x] >> 8); g_mask[i] = {m, (int)s.cx, (int)s.cy}; }
    SelectObject(g_dc, was); DeleteObject(f); g_px = (uint32_t*)p; return true;
}
static int g_fit; // 1: the Flash is the one we know
static bool fits(void* m) {
    if (g_fit) return g_fit > 0; static DWORD next, begun; DWORD now = GetTickCount(); if (!begun) begun = now; if ((LONG)(now - next) < 0) return false; next = now + 250;
    char kind[launch::PLACES]; double v[launch::PLACES]; char n[launch::NAME]; float want; int bad; for (int i = 0; i < launch::PLACES; i++) { launch::placeOf(i, n, sizeof n, &want); kind[i] = ask(m, n, &v[i]); }
    int r = launch::placesFit(kind, v, &bad); if (r == 1) { g_fit = 1; logf_("the launcher is as expected"); return true; }
    static int odd; if (r < 0 && ++odd >= 20) { launch::placeOf(bad, n, sizeof n, &want); logf_("%s is at %.2f and not at %.2f: another launcher, nothing is done here", n, v[bad], want); g_fit = -1; InterlockedExchange(&g_giveUp, 1); } // it may still be moving into place
    static bool told; if (!r && !told && now - begun > 30000) { told = true; logf_("the launcher's buttons cannot be read yet"); } return false;
}
static BOOL WINAPI hLayered(HWND h, HDC to, POINT* pos, SIZE* size, HDC from, POINT* src, COLORREF key, BLENDFUNCTION* blend, DWORD flags) {
    static bool inside; if (inside || g_off || g_giveUp || !size || size->cx != launch::W || size->cy != launch::H || (src && (src->x || src->y))) return oLayered(h, to, pos, size, from, src, key, blend, flags);
    BYTE* gui = at<BYTE*>(g_known->gui); if (!gui || *(HWND*)(gui + 0x110) != h) return oLayered(h, to, pos, size, from, src, key, blend, flags);
    if (!g_wnd) { g_main = GetCurrentThreadId(); g_wnd = h; logf_("the launcher's window is there"); }
    inside = true; launch::Out o; const LONG pad = g_pad; static LONG was; if (pad != was) { was = pad; logf_(pad ? "controller: %s" : "no controller", pad == 1 ? "DualSense" : "XInput"); }
    LONG pressed = InterlockedExchange(&g_pressed, 0); static bool used; if (pad) used = true; void* m = used ? movie() : 0;
    if (m && fits(m)) {
        launch::Values v; for (int i = 0; i < launch::VALUES; i++) v.kind[i] = ask(m, g_names[i], &v.v[i]);
        launch::In in; in.now = GetTickCount(); in.front = GetForegroundWindow() == h && !IsIconic(h) && IsWindowEnabled(h); in.pad = pad != 0; in.held = (uint16_t)g_held; in.pressed = (uint16_t)pressed; in.lx = g_lx / 32767.f; in.ly = g_ly / 32767.f; in.ry = g_ry / 32767.f;
        static POINT last; static bool first = true; POINT p = last; oCursor(&p); in.mouse = (!first && (abs(p.x - last.x) > 3 || abs(p.y - last.y) > 3)) || GetAsyncKeyState(VK_LBUTTON) < 0; if (first || in.mouse) last = p; first = false;
        g_brain.step(launch::look(v), in, o); if (*o.note) { logf_("%s", o.note); if (!strncmp(o.note, "where things", 12)) { double n[4]; char k[4]; static const char* const of[4] = {"_x", "_y", "_xscale", "_yscale"}; for (int i = 0; i < 4; i++) { char s[launch::NAME]; snprintf(s, sizeof s, "_root.patcher.%s", of[i]); k[i] = ask(m, s, &n[i]); } logf_("the launcher's own numbers for it: at %.2f, %.2f, scale %.2f, %.2f%s", n[0], n[1], n[2], n[3], k[0] == 'n' && k[1] == 'n' && k[2] == 'n' && k[3] == 'n' ? "" : " (not all can be read)"); } }
        if (o.refused) InterlockedExchange(&g_giveUp, 1);
    }
    BOOL r; bool drawn = false;
    if ((o.show || o.hints) && canvas() && BitBlt(g_dc, 0, 0, launch::W, launch::H, from, 0, 0, SRCCOPY)) { GdiFlush(); if (o.show) launch::frame(g_px, o.frame); launch::hints(g_px, o.hints, pad == 1, g_mask, o.map); drawn = true; }
    r = oLayered(h, to, pos, size, drawn ? g_dc : from, src, key, blend, flags); // the launcher's own picture is never written to
    for (int i = 0; i < o.n; i++) { auto& a = o.acts[i]; switch (a.t) { case launch::Act::MOVE: say(WM_MOUSEMOVE, 0, a.x, a.y); break; case launch::Act::PRESS: say(WM_LBUTTONDOWN, MK_LBUTTON, a.x, a.y); break; case launch::Act::RELEASE: say(WM_LBUTTONUP, 0, a.x, a.y); break; case launch::Act::WHEEL: say(WM_MOUSEWHEEL, MAKEWPARAM(0, a.wheel), a.x, a.y); break; } }
    inside = false; return r;
}

// ---------- the launcher's message boxes ----------
// Windows' own small questions stand still in the launcher's thread, so the controller's thread serves them, with the keys Windows has for it. One with anything else in it than texts and buttons is left alone: the crash report has a field for an address.
static BOOL CALLBACK onlyButtons(HWND c, LPARAM ok) { char n[32] = ""; GetClassNameA(c, n, sizeof n); if (_stricmp(n, "Button") && _stricmp(n, "Static")) { *(bool*)ok = false; return FALSE; } return TRUE; }
static bool plainBox(HWND h) { DWORD p = 0; char n[16] = ""; if (!h || !GetWindowThreadProcessId(h, &p) || p != GetCurrentProcessId() || !GetClassNameA(h, n, sizeof n) || strcmp(n, "#32770")) return false; bool ok = true; EnumChildWindows(h, onlyButtons, (LPARAM)&ok); return ok; }
static void box(HWND fg, bool pad, WORD held, WORD pressed) {
    static HWND was; static DWORD since; static bool armed; if (!pad) { armed = false; return; } if (fg != was) { was = fg; since = GetTickCount(); armed = false; } if (!held) { armed = true; if (!pressed) return; } if (!pressed || !armed || !plainBox(fg)) return;
    armed = false; if (GetTickCount() - since < launch::SETTLE) return;
    WORD key = pressed & launch::A ? VK_RETURN : pressed & launch::B ? VK_ESCAPE : pressed & (launch::LEFT | launch::UP) ? VK_LEFT : pressed & (launch::RIGHT | launch::DOWN) ? VK_RIGHT : 0; if (!key) return;
    GUITHREADINFO g = {}; g.cbSize = sizeof g; HWND to = GetGUIThreadInfo(GetWindowThreadProcessId(fg, 0), &g) && g.hwndFocus && (g.hwndFocus == fg || IsChild(fg, g.hwndFocus)) ? g.hwndFocus : fg; PostMessageW(to, WM_KEYDOWN, key, 1); PostMessageW(to, WM_KEYUP, key, 0xC0000001); logf_("message box: %s", key == VK_RETURN ? "confirmed" : key == VK_ESCAPE ? "Escape" : "the other button");
}

extern "C" __declspec(dllexport) void swlpad_launcher(const char* dir) { // on a thread the loader made for it; comes back when the launcher's window is gone
    InitializeCriticalSection(&g_logLock); char p[MAX_PATH + 32], s[32]; snprintf(p, sizeof p, "%sswlpad_launcher.log", dir); g_log = fopen(p, "w"); logf_("swlpad in the launcher (built " __DATE__ " " __TIME__ ")");
    snprintf(p, sizeof p, "%sswlpad.ini", dir); if (GetPrivateProfileIntA("Settings", "Mode", 0, p) == 2) { logf_("the game's own controls are set: no controller is read"); if (g_log) fclose(g_log); g_log = 0; return; } GetPrivateProfileStringA("Settings", "Source", "auto", s, sizeof s, p);
    g_base = (BYTE*)GetModuleHandleA(0);
#ifdef STANDIN
    g_known = (const LauncherKnown*)GetProcAddress((HMODULE)g_base, "standin_known"); if (!g_known) { logf_("no stand-in"); return; } while (!*(volatile DWORD*)&g_known->size) Sleep(1); // it is still filling it in
#else
    g_known = &launcherKnown;
#endif
    for (int i = 0; i < launch::VALUES; i++) launch::nameOf(i, g_names[i], sizeof g_names[i]);
    void **layered = 0, **cursor = 0; if (known()) { layered = &at<void*>(g_known->updateLayered); cursor = &at<void*>(g_known->getCursorPos); oLayered = (LayeredFn)*layered; oCursor = (CursorFn)*cursor; }
    if (!layered || !setSlot(cursor, (void*)hCursor) || !setSlot(layered, (void*)hLayered)) { if (cursor && *cursor == (void*)hCursor) setSlot(cursor, (void*)oCursor); logf_("end"); if (g_log) fclose(g_log); g_log = 0; return; }
    logf_("ready");
    static HidPad hid; XPad x; bool haveX = false; int slot = -1; DWORD scan = 0, front = 0; WORD last = 0;
    for (;; Sleep(8)) { // the controller is read only while the launcher or a message box of its is in front, and let go of two seconds after
        HWND w = g_wnd; if (g_giveUp || (w && !IsWindow(w))) break; if (!w) { Sleep(50); continue; }
        HWND fg = GetForegroundWindow(); DWORD now = GetTickCount(), who = 0; if (fg) GetWindowThreadProcessId(fg, &who); if (who == GetCurrentProcessId()) front = now;
        if (!front || now - front > 2000) { if (hid.isOpen()) hid.close(); slot = -1; g_pad = g_held = g_pressed = 0; last = 0; Sleep(50); continue; }
        ds::State st = {}; bool ok = false;
        if (hid.isOpen()) ok = hid.poll(&st) && hid.live(); else if (slot >= 0) { XINPUT_STATE xs = {}; if (x.get(slot, &xs) == ERROR_SUCCESS) { auto& g = xs.Gamepad; st = {g.wButtons, g.bLeftTrigger, g.bRightTrigger, g.sThumbLX, g.sThumbLY, g.sThumbRX, g.sThumbRY}; ok = true; } else slot = -1; }
        if (!hid.isOpen() && slot < 0 && (LONG)(now - scan) >= 0) { scan = now + 1000; if (_stricmp(s, "xinput")) hid.open(logf_); if (!hid.isOpen() && _stricmp(s, "dualsense")) { if (!haveX) { haveX = true; x.load(logf_); } for (int i = 0; x.get && i < 4 && slot < 0; i++) { XINPUT_STATE xs; if (x.get(i, &xs) == ERROR_SUCCESS) slot = i; } } }
        if (!ok) { InterlockedExchange(&g_pad, 0); g_held = 0; InterlockedExchange(&g_pressed, 0); last = 0xFFFF; box(fg, false, 0, 0); continue; } // 0xFFFF: what is held when it comes back counts as held, not as pressed
        WORD all = launch::PRESSES | 15, held = st.buttons & all, pressed = held & ~last; last = held; g_lx = st.lx; g_ly = st.ly; g_ry = st.ry; g_held = held; InterlockedExchange(&g_pad, hid.isOpen() ? 1 : 2);
        if (fg == w) InterlockedOr(&g_pressed, pressed); else box(fg, true, held, pressed);
    }
    InterlockedExchange(&g_off, 1); hid.close(); if (*layered == (void*)hLayered) setSlot(layered, (void*)oLayered); if (*cursor == (void*)hCursor) setSlot(cursor, (void*)oCursor);
    logf_("the controller is let go, everything is as it was"); EnterCriticalSection(&g_logLock); if (g_log) fclose(g_log); g_log = 0; LeaveCriticalSection(&g_logLock);
}
BOOL WINAPI DllMain(HINSTANCE h, DWORD why, void*) { if (why == DLL_PROCESS_ATTACH) DisableThreadLibraryCalls(h); return TRUE; }
