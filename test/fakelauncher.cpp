// Stands in for Funcom's launcher: the same kind of window (layered, drawn by handing over a picture), the same loop, the same way of asking where the pointer is and of reading a value. It speaks to nobody.
// FAKE_MS: ends by itself after that long. FAKE_WRONG=code|place|version: not the launcher we know. FAKE_LICENCE: Start asks for the licence. shot.txt: the next picture goes to shot.bmp. back.bmp: what it shows. FAKE_MAP="sx tx sy ty": the Flash lies in the window like that
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>
#include <map>
#include "launch/model.h"
#include "../src/launcherknown.h"
extern "C" __declspec(dllimport) DWORD WINAPI ReportFault(void*, DWORD);
static Model g; static HWND g_wnd; static HDC g_dc; static uint32_t* g_px; static int g_frames; static BYTE g_gui[0x200]; static DWORD t0; static char g_wrong[16]; static bool g_drawn; static float g_offset;
#undef OUT
#define OUT(...) (printf("%lu ", GetTickCount() - t0), printf(__VA_ARGS__), puts(""), fflush(stdout))
struct Value { void* owner; DWORD type; union { double n; bool b; void* p; } u; DWORD more[2]; };
static std::map<std::string, int> g_names, g_places; static float g_want[launch::PLACES]; static int g_texts;
struct Owner { void** table; }; static void __attribute__((thiscall)) dropText(void*, Value* v, void*) { v->type = 0; g_texts--; } static void* g_ownerTable[3] = {0, 0, (void*)dropText}; static Owner g_owner = {g_ownerTable};
static bool __attribute__((thiscall)) getVar(void*, Value* v, const char* name) {
    if (auto i = g_places.find(name); i != g_places.end()) { v->type = 5; v->u.n = g_want[i->second] + (i->second == 7 ? g_offset : 0); return true; }
    auto i = g_names.find(name); if (i == g_names.end()) { static const char* const own[] = {"_root.patcher._x", "_root.patcher._y", "_root.patcher._xscale", "_root.patcher._yscale"}; const double at[] = {g.map.tx, g.map.ty, g.map.sx * 100, g.map.sy * 100}; for (int j = 0; j < 4; j++) if (!strcmp(name, own[j])) { v->type = 5; v->u.n = at[j]; return true; } static int said; if (said++ < 5) OUT("ASKED FOR %s", name); return false; } launch::Values a = g.values(); char k = a.kind[i->second]; if (!k) { static bool once; if (!once) { once = true; g_texts++; v->type = 6 | 0x40; v->owner = &g_owner; return true; } return false; } // once a text, which has to be given back
    v->type = k == 'b' ? 2 : 5; if (k == 'b') v->u.b = a.v[i->second] != 0; else v->u.n = a.v[i->second]; return true;
}
static void* g_inTable[64]; static void** g_inner = g_inTable; static void* g_movieObj[4] = {0, 0, 0, &g_inner}; static void* g_movie = g_movieObj;
static BYTE g_code[4] = {0x11, 0x22, 0x33, 0x44};
extern "C" { __declspec(dllexport) LauncherKnown standin_known; }
static BYTE* base() { return (BYTE*)GetModuleHandleA(0); }
static void** slot(const char* fn) { BYTE* b = base(); auto nt = (IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew); for (auto d = (IMAGE_IMPORT_DESCRIPTOR*)(b + nt->OptionalHeader.DataDirectory[1].VirtualAddress); d->Name; d++) { if (_stricmp((char*)b + d->Name, "user32.dll")) continue; auto n = (IMAGE_THUNK_DATA*)(b + d->OriginalFirstThunk), a = (IMAGE_THUNK_DATA*)(b + d->FirstThunk); for (; n->u1.AddressOfData; n++, a++) if (!strcmp((char*)((IMAGE_IMPORT_BY_NAME*)(b + n->u1.AddressOfData))->Name, fn)) return (void**)&a->u1.Function; } return 0; }
static decltype(&UpdateLayeredWindow) oLayered;
// The light line of the frame in the picture handed over, against every place it may be around: is it exactly one of them, and which. Below the buttons the hints are light too, so only down to there.
static void whereFrame(HDC from) { DIBSECTION s; if (!GetObjectA(GetCurrentObject(from, OBJ_BITMAP), sizeof s, &s)) return; GdiFlush(); auto px = (uint32_t*)s.dsBm.bmBits; int x0 = 9999, y0 = 9999, x1 = -1, y1 = -1; for (int y = 0; y < (int)g.map.y(560); y++) for (int x = 0; x < 792; x++) if (px[y * 792 + x] != g_px[y * 792 + x] && (px[y * 792 + x] & 255) > 225) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; }
    static int seen, astray; static std::string was; if (x1 < 0) return; seen++; std::string at; auto is = [&](launch::Box b, const std::string& n) { b = g.map.box(b); if (abs(x0 - (int)b.x0 + 3) <= 2 && abs(y0 - (int)b.y0 + 3) <= 2 && abs(x1 - (int)b.x1 - 2) <= 2 && abs(y1 - (int)b.y1 - 2) <= 2) at = n; };
    if (g.ask >= 0) { is({221,401,396,446}, "YES"); is({396,401,571,446}, "NO"); } else if (g.list >= 0) { auto& h = launch::ctls[launch::lists[g.list]]; for (int i = 0; i < g.visible; i++) { float y = 80.9f + h.y + 21.25f + i * 18.8f, x = 43.15f + h.x + 103; is({x - 101, y, x + 101, y + 18.8f}, "row" + std::to_string(g.scroll + i)); } } else for (auto& c : launch::ctls) is(c.at, c.name);
    if (at.empty() && ++astray <= 5) OUT("FRAME ASTRAY at %d,%d-%d,%d", x0, y0, x1, y1); if (at != was && !at.empty()) { was = at; OUT("%sframe around %s", seen == 1 ? "first " : "", at.c_str()); } }
static BOOL WINAPI recorder(HWND h, HDC a, POINT* b, SIZE* c, HDC from, POINT* d, COLORREF e, BLENDFUNCTION* f, DWORD i) { // Windows' own, as far as our DLL can tell: sees the picture as it is handed over
    if (from != g_dc && !g_drawn) { g_drawn = true; OUT("something is drawn on the picture"); } if (from != g_dc) whereFrame(from);
    if (GetFileAttributesA("shot.txt") != INVALID_FILE_ATTRIBUTES) { DIBSECTION s; if (GetObjectA(GetCurrentObject(from, OBJ_BITMAP), sizeof s, &s)) { BITMAPFILEHEADER fh = {0x4D42, (DWORD)(54 + 792 * 692 * 4), 0, 0, 54}; BITMAPINFOHEADER ih = {40, 792, -692, 1, 32}; if (FILE* o = fopen("shot.new", "wb")) { fwrite(&fh, 14, 1, o); fwrite(&ih, 40, 1, o); fwrite(s.dsBm.bmBits, 792 * 692 * 4, 1, o); fclose(o); DeleteFileA("shot.txt"); MoveFileExA("shot.new", "shot.bmp", MOVEFILE_REPLACE_EXISTING); } } }
    return oLayered(h, a, b, c, from, d, e, f, i); }
static void render() { SIZE s = {792, 692}; POINT p = {}; BLENDFUNCTION b = {AC_SRC_OVER, 0, 255, AC_SRC_ALPHA}; UpdateLayeredWindow(g_wnd, 0, 0, &s, g_dc, &p, 0, &b, ULW_ALPHA); g_frames++; }
static INT_PTR CALLBACK mail(HWND h, UINT m, WPARAM w, LPARAM) { if (m == WM_INITDIALOG) { CreateWindowExA(0, "EDIT", "", WS_CHILD | WS_VISIBLE | WS_TABSTOP, 5, 5, 100, 20, h, (HMENU)7, 0, 0); CreateWindowExA(0, "BUTTON", "Send", WS_CHILD | WS_VISIBLE | WS_TABSTOP | BS_DEFPUSHBUTTON, 5, 30, 60, 20, h, (HMENU)IDOK, 0, 0); SetTimer(h, 1, 2500, 0); return TRUE; } if (m == WM_COMMAND && LOWORD(w) < 3) { OUT("MAIL ANSWERED %d", LOWORD(w)); EndDialog(h, 1); } if (m == WM_TIMER) { OUT("mail left alone"); EndDialog(h, 0); } return FALSE; }

static LRESULT CALLBACK proc(HWND h, UINT m, WPARAM w, LPARAM l) {
    if (m >= WM_MOUSEMOVE && m <= WM_MOUSEWHEEL) { POINT p; RECT r; GetCursorPos(&p); GetWindowRect(h, &r); float x = (float)(p.x - r.left), y = (float)(p.y - r.top);
        if (m == WM_MOUSEMOVE) g.move(x, y); if (m == WM_LBUTTONDOWN) g.down(x, y); if (m == WM_LBUTTONUP) g.up(x, y); if (m == WM_MOUSEWHEEL) g.wheel((short)HIWORD(w));
        std::vector<std::string> did; did.swap(g.did); for (auto& s : did) { OUT("click %s", s.c_str());
            if (s == "m_StartButton" && !g.lic) { OUT("START THE GAME"); PostMessageW(h, WM_CLOSE, 0, 0); } if (s == "m_EULA.m_AcceptButton") { OUT("ACCEPTED"); PostMessageW(h, WM_CLOSE, 0, 0); } if (s == "YES") PostMessageW(h, WM_CLOSE, 0, 0);
            if (s == "m_AccountButton") OUT("box: %d", MessageBoxW(h, L"Really?", L"Launcher", MB_YESNO | MB_DEFBUTTON2));
            if (s == "m_NotesButton") { struct { DLGTEMPLATE t; WORD z[3]; } d = {{WS_POPUP | WS_VISIBLE | WS_CAPTION, 0, 0, 10, 10, 150, 60}, {}}; DialogBoxIndirectParamW(0, &d.t, h, mail, 0); } }
        return 0; }
    if (m == WM_CLOSE) { DestroyWindow(h); return 0; } if (m == WM_DESTROY) { PostQuitMessage(0); return 0; } return DefWindowProcW(h, m, w, l);
}
int main() {
    t0 = GetTickCount(); char ms[16] = "5000"; GetEnvironmentVariableA("FAKE_MS", ms, sizeof ms); GetEnvironmentVariableA("FAKE_WRONG", g_wrong, sizeof g_wrong); g.licenceAsked = GetEnvironmentVariableA("FAKE_LICENCE", 0, 0) != 0; if (!strcmp(g_wrong, "place")) g_offset = 9; { char m[64]; if (GetEnvironmentVariableA("FAKE_MAP", m, sizeof m)) sscanf(m, "%f %f %f %f", &g.map.sx, &g.map.tx, &g.map.sy, &g.map.ty); }
    if (t0 == 1) ReportFault(0, 0); char n[launch::NAME]; for (int i = 0; i < launch::VALUES; i++) { launch::nameOf(i, n, sizeof n); g_names[n] = i; } for (int i = 0; i < launch::PLACES; i++) { launch::placeOf(i, n, sizeof n, &g_want[i]); g_places[n] = i; }
    for (auto& f : g_inTable) f = (void*)getVar; HDC s = GetDC(0); g_dc = CreateCompatibleDC(s); BITMAPINFO b = {}; b.bmiHeader = {40, 792, -692, 1, 32}; void* px; SelectObject(g_dc, CreateDIBSection(g_dc, &b, 0, &px, 0, 0)); g_px = (uint32_t*)px; for (int i = 0; i < 792 * 692; i++) g_px[i] = 0xFF606060; for (auto& c : launch::ctls) { const launch::Box b = g.map.box(c.at); for (int y = (int)b.y0; y < b.y1; y++) for (int x = (int)b.x0; x < b.x1; x++) if (x >= 0 && x < 792 && y >= 0 && y < 692) g_px[y * 792 + x] = 0xFF303030; }
    if (FILE* f = fopen("back.bmp", "rb")) { DWORD at = 0; fseek(f, 10, 0); fread(&at, 4, 1, f); fseek(f, at, 0); fread(g_px, 792 * 4, 692, f); fclose(f); for (int i = 0; i < 792 * 692; i++) g_px[i] |= 0xFF000000; }
    WNDCLASSW c = {}; c.lpfnWndProc = proc; c.lpszClassName = L"ConanPatcherWindow"; c.hInstance = GetModuleHandleA(0); RegisterClassW(&c); g_wnd = CreateWindowExW(WS_EX_LAYERED | WS_EX_APPWINDOW, c.lpszClassName, L"Launcher", WS_POPUP, 0, 0, 792, 692, 0, 0, c.hInstance, 0); *(HWND*)(g_gui + 0x110) = g_wnd; static BYTE* gui = g_gui; static uint32_t before; before = g_px[12345];
    void** layered = slot("UpdateLayeredWindow"); void** cursor = slot("GetCursorPos"); DWORD o; VirtualProtect(layered, 4, PAGE_READWRITE, &o); oLayered = (decltype(oLayered))*layered; *layered = (void*)recorder; VirtualProtect(layered, 4, o, &o); void *l0 = *layered, *c0 = *cursor;
    { auto rva = [](void* p) { return (unsigned long)((BYTE*)p - base()); }; auto nt = (IMAGE_NT_HEADERS*)(base() + ((IMAGE_DOS_HEADER*)base())->e_lfanew); auto& k = standin_known; k.movie = rva(&g_movie); k.gui = rva(&gui); k.getVariable = rva((void*)getVar); k.getCursorPos = rva(cursor); k.updateLayered = rva(layered); for (auto& q : k.code) q = {rva(g_code), "1122??44", "a piece of code"}; if (!strcmp(g_wrong, "code")) k.code[4].bytes = "11223345"; k.stamp = nt->FileHeader.TimeDateStamp + !strcmp(g_wrong, "version"); MemoryBarrier(); k.size = nt->OptionalHeader.SizeOfImage; }
    ShowWindow(g_wnd, SW_SHOW); SetForegroundWindow(g_wnd); DWORD end = t0 + atoi(ms); MSG m; bool run = true, hooked = false; OUT("window");
    while (run) { while (PeekMessageW(&m, 0, 0, 0, PM_REMOVE)) { if (m.message == WM_QUIT) run = false; TranslateMessage(&m); DispatchMessageW(&m); } if (!run) break; render(); if (!hooked && *layered != l0) { hooked = true; OUT("entries taken"); } if ((LONG)(GetTickCount() - end) >= 0) { OUT("time is up"); DestroyWindow(g_wnd); } MsgWaitForMultipleObjects(0, 0, 0, 10, QS_ALLINPUT); }
    DWORD gone = GetTickCount(); while ((*layered != l0 || *cursor != c0) && GetTickCount() - gone < 1500) Sleep(1); OUT("entries as before: %s, after %s", *layered == l0 && *cursor == c0 ? "yes" : "NO", GetTickCount() - gone < 200 ? "a moment" : "LONG");
    OUT("own picture untouched: %s, texts not given back: %d", g_px[12345] == before ? "yes" : "NO", g_texts); printf("frames %d\n", g_frames); return 0;
}
