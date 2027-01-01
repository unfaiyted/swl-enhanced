#include <windows.h>
#include <d3d11_1.h>
#include "../src/pointer.h"
#include <dxgi.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <tlhelp32.h>
#include "../src/first.h"
extern "C" __declspec(dllimport) DWORD WINAPI ReportFault(void*, DWORD);
#include "fakeplace.h"
#include "fakewells.h"
#include "fakemarks.h"
#include "fakefollow.h"
#include "fakeperf.h"
static int spaces, ws, moves; static bool g_aiming; static int g_turn; static POINT g_mid; static bool (*g_onKey)(int);
// g_aiming: as the client does it, back to the middle after every move
static void pointer(bool);
#include "fakelook.h"
#ifdef FAKE_CLASSIC
#include "fakeclassic.h"
#endif
#include "fakefocus.h"
static int g_calls; static HCURSOR g_cur; static bool g_hid; // as the client does it: the count until it has the right sign, then the cursor
static void pointer(bool on) { g_calls = 1; if (on) while (ShowCursor(TRUE) < 0) g_calls++; else while (ShowCursor(FALSE) >= 0) g_calls++; g_hid = !on; SetCursor(on ? g_cur : 0); printf("pointer %s after %d\n", on ? "shown" : "hidden", g_calls); }
static LRESULT CALLBACK wp(HWND h, UINT m, WPARAM w, LPARAM l) {
    if (m == WM_KEYDOWN && w == 'W') ws++; if (m == WM_KEYUP && w == 'W') printf("UP W\n"); if (m == WM_KEYUP && w == '1') printf("UP 1\n"); if (m == WM_MOUSEMOVE) moves++;
    if (m == WM_MOUSEMOVE && g_aiming) { int by = (short)LOWORD(l) - g_mid.x; if (by) { g_turn += by; POINT p = g_mid; ClientToScreen(h, &p); SetCursorPos(p.x, p.y); } }
    if (m == WM_KEYUP && w != 'W') printf("up %02X\n", (unsigned)w);
    if (getenv("FAKE_CODES") && (m == WM_KEYDOWN || m == WM_KEYUP)) printf("code %02X %lx\n", (unsigned)w, (long)l);
    if (m == WM_KEYDOWN && w != 'W' && g_onKey) g_onKey((int)w);
    static bool mods = getenv("FAKE_MODS") != 0; if (mods && m == WM_KEYDOWN && !(w >= VK_SHIFT && w <= VK_MENU)) { int b = (GetKeyState(VK_LSHIFT) < 0) | (GetKeyState(VK_LCONTROL) < 0) << 1 | (GetKeyState(VK_LMENU) < 0) << 2; if (b) printf("mods %02X %d\n", (unsigned)w, b); } // as the client asks for them
    if (m == WM_KEYDOWN && w != 'W') printf("key %02X ext%d\n", (unsigned)w, (int)(l >> 24 & 1));
#ifdef FAKE_CLASSIC
    classicMessage(h, m, l);
#endif
    static bool lines = getenv("FAKE_FOCUS") != 0; if (lines && m == WM_KEYDOWN && !(l >> 30 & 1)) focusKey((int)w);
    if (g_places) placeMessage(m, w); if (g_wells && m == WM_KEYDOWN) wellsKey(w); if (g_marks && m == WM_KEYDOWN) marksKey(w);
    if (m == WM_XBUTTONDOWN) printf("xbutton %d\n", HIWORD(w)); if (m == WM_MOUSEWHEEL) printf("wheel %d\n", (short)HIWORD(w));
    static bool hides = getenv("FAKE_HOLD") != 0, held; if (hides && !g_aiming && ((m == WM_LBUTTONDOWN && !g_hid) || (m == WM_LBUTTONUP && held))) { held = m == WM_LBUTTONDOWN; pointer(!held); } // as the client: no pointer while a button is held on the world
    if (m == WM_LBUTTONDOWN || m == WM_MBUTTONDOWN || m == WM_MBUTTONUP) printf("%s %d,%d\n", m == WM_LBUTTONDOWN ? "click" : m == WM_MBUTTONDOWN ? "middle" : "middle up", (short)LOWORD(l), (short)HIWORD(l));
    if (m == WM_RBUTTONDOWN || m == WM_RBUTTONUP) printf("right %s\n", m == WM_RBUTTONUP ? "up" : "down");
    if (m == WM_CLOSE) { printf("close\n"); return 0; } // as the game: it only begins to count down
    return DefWindowProcA(h, m, w, l); }
static long long now() { FILETIME f; GetSystemTimeAsFileTime(&f); return ((long long)f.dwHighDateTime << 32 | f.dwLowDateTime) / 10000 - 11644473600000LL; } // as test/xcursor.py counts
static bool is(const char* var, const char* v) { const char* e = getenv(var); return e && !strcmp(e, v); }
static HCURSOR makeCursor() { // FAKE_CUR; test/pointer.sh knows these patterns
    if (is("FAKE_CUR", "bad")) return (HCURSOR)0x1234;
    if (is("FAKE_CUR", "file")) return LoadCursorFromFileA("cursor.cur");
    if (is("FAKE_CUR", "mono")) { BYTE a[128], x[128]; for (int i = 0; i < 128; i++) { a[i] = i % 4 / 2 ? 255 : 0; x[i] = i < 64 ? 0 : 255; } // black, clear / white, inverted
        return CreateCursor(0, 5, 7, 32, 32, a, x); }
    bool alpha = is("FAKE_CUR", "argb"); if (!alpha && !is("FAKE_CUR", "noalpha")) return LoadCursorA(0, (LPCSTR)IDC_ARROW);
    BITMAPINFO b = {}; b.bmiHeader.biSize = sizeof b.bmiHeader; b.bmiHeader.biWidth = 32; b.bmiHeader.biHeight = -32; b.bmiHeader.biPlanes = 1; b.bmiHeader.biBitCount = 32;
    BYTE* p; HBITMAP col = CreateDIBSection(0, &b, DIB_RGB_COLORS, (void**)&p, 0, 0); BYTE m[128];
    for (int y = 0; y < 32; y++) for (int x = 0; x < 32; x++, p += 4) { bool clear = !alpha && x >= 16; p[0] = clear ? 0 : 40; p[1] = clear ? 0 : y * 8; p[2] = clear ? 0 : 200; p[3] = alpha ? x * 8 : 0; }
    for (int i = 0; i < 128; i++) m[i] = i % 4 / 2 ? 255 : 0;
    ICONINFO ii = {FALSE, 5, 7, CreateBitmap(32, 32, 1, 1, m), col}; return CreateIconIndirect(&ii); }
static HRESULT STDMETHODCALLTYPE noShader(ID3D11Device*, const void*, SIZE_T, ID3D11ClassLinkage*, ID3D11PixelShader**) { return E_FAIL; }
// A chat tab as the client has it: the class name and the two tables MSVC would write, a slot that leads to the tab, and strings of its kind.
#define CHATCLASS ".?AV?$SlotFull2@VChatWindowNode_c@@U?$SignalSignatureObj2@XV?$Ptr_c@VChatGroupNode_c@@@@V?$Ptr_c@VChatGroupMessage_c@@@@VChatWindowNode_c@@@@XV?$Ptr_c@VChatGroupNode_c@@@@V?$Ptr_c@VChatGroupMessage_c@@@@@@"
static struct { void* a; void* b; char name[sizeof CHATCLASS + 4]; } kType __attribute__((used)) = {0, 0, CHATCLASS}; static struct { DWORD sig, off, cd; void* type; void* h; } kLoc __attribute__((used)) = {0, 0, 0, &kType, 0};
static volatile int g_passed; __attribute__((thiscall, noinline)) static void chatTab(void*, void* g, void* m) { if (is("FAKE_DO", "slow")) Sleep(400); if (g && m) g_passed = g_passed + 1; }
static struct { void* loc; void* f[3]; } kTable __attribute__((used)) = {&kLoc, {0, 0, (void*)chatTab}};
static void put(char* o, int at, const char* s) { DWORD n = (DWORD)strlen(s); if (n < 16) { strcpy(o + at, s); *(DWORD*)(o + at + 20) = 15; } else { *(char**)(o + at) = _strdup(s); *(DWORD*)(o + at + 20) = n; } *(DWORD*)(o + at + 16) = n; }
static void chat(const char* tab, const char* channel, const char* from, const char* text) {
    static char node[0x100], group[0x100], msg[0x100], slot[0x40]; memset(node, 0, 256); memset(group, 0, 256); memset(msg, 0, 256); put(node, 0x30, tab); put(node, 0x4C, "x"); put(group, 0x1C, channel); put(group, 0x38, ""); put(msg, 0x24, from); put(msg, 0x40, text);
    *(void**)slot = kTable.f; *(char**)(slot + 8) = node + 0x10; typedef void (__attribute__((thiscall)) *Fn)(void*, void*, void*); ((Fn volatile*)kTable.f)[2](slot, group, msg); }
#include "fakechat.h"
// The places src/early.h looks for, with the client's bytes: the check of added clips (this one runs), its login state, and whether it came through Steam.
extern "C" { char* fk_session __attribute__((used)); unsigned char fk_steam __attribute__((used)) = 1; int fk_cookie __attribute__((used)); int fk_guard(void* module); }
__asm__(".text\n_fk_nul: ret $8\n_fk_nop: ret\n.balign 16\n_fk_mode: .byte 0x55,0x8B,0xEC,0x83,0xE4,0xF8,0x83,0xEC,0x28,0xA1; .long _fk_cookie; .byte 0x33,0xC4,0x89,0x44,0x24,0x24,0x56,0x57,0x6A,0,0x6A,0,0x8D,0x4C,0x24,0x18; call _fk_nul; .byte 0x6A,7,0x68; .long _fk_name; leal 8(%esp),%esp; popl %edi; popl %esi; movl $4,%eax; xorl %edx,%edx; movl %ebp,%esp; popl %ebp; ret\n"
    ".globl _fk_guard\n_fk_guard: pushl %ebx; pushl %esi; movl 12(%esp),%esi; movb $1,%bl; .byte 0x80,0x7E,0x4D,0,0x74,0x12; call _fk_mode; .byte 0x83,0xE0,4,0x33,0xD2,0x0B,0xC2,0x74,4,0x32,0xDB,0xEB,0x3E,0x84,0xDB,0x74,0x3A; .fill 0x3A,1,0x90; movzbl %bl,%eax; popl %esi; popl %ebx; ret\n"
    "_fk_state: .byte 0xA1; .long _fk_session; .byte 0x85,0xC0,0x75,0x24,0x50,0x6A,8,0x68,0xB0,1,0,0; call _fk_nop; .byte 0x83,0xC4,0x0C,0x85,0xC0,0x74,9,0x8B,0xF0; call _fk_nop; .byte 0xEB,2,0x33,0xC0,0xA3; .long _fk_session; .byte 0x8B,0x40,0x24,0x83,0xF8,0x0C,0x75,0; ret\n"
    "_fk_isSteam: .byte 0xA0; .long _fk_steam; ret\n_fk_bind: .byte 0xBF; .long _fk_isSteam; call _fk_nop; .byte 0x6A,0x0D,0x68; .long _fk_sname; ret; .fill 32,1,0x90\n.section .rdata,\"dr\"\n_fk_name: .asciz \"guimode\"\n_fk_sname: .asciz \"IsSteamClient\"\n.text\n");
// The place src/driverask.h looks for, with the client's bytes: is the driver outdated, and has the player not ticked that away? fk_old: what the client's own look at the driver found. fk_drivers: 1 if it would ask
extern "C" { volatile unsigned char fk_old __attribute__((used)); int fk_drivers(); extern unsigned char fk_drv[]; }
__asm__(".text\n_fk_yes: movb $1,%al; ret\n.globl _fk_drivers\n_fk_drivers: pushl %ebp; movl %esp,%ebp; subl $0x70,%esp; pushl %ebx; pushl %esi; pushl %edi; movl $0,-0x48(%ebp)\n.globl _fk_drv\n_fk_drv: .byte 0x80,0x3D; .long _fk_old; .byte 0,0x74,0x36,0xB8; .long _fk_dname; .byte 0x8D,0x75,0xDC; call _fk_nop; .byte 0x8B,0xD6,0x52,0xC7,0x45,0xB8,3,0,0,0; call _fk_nop; .byte 0x83,0xC4,4,0x8D,0x7D,0xC0; call _fk_nop; .byte 0x8B,0xC8; call _fk_yes;"
    ".byte 0xC6,0x45,0xBF,1,0x84,0xC0,0x75,4,0xC6,0x45,0xBF,0,0xF6,0x45,0xB8,2,0x74,0x0C,0x83,0x65,0xB8,0xFD,0x8D,0x4D,0xC0; call _fk_nop; .byte 0xF6,0x45,0xB8,1,0x74,8,0x8D,0x4D,0xDC; call _fk_nop; .byte 0x80,0x7D,0xBF,0,0x0F,0x84,0,0,0,0; movzbl -0x41(%ebp),%eax; popl %edi; popl %esi; popl %ebx; movl %ebp,%esp; popl %ebp; ret\n.section .rdata,\"dr\"\n_fk_dname: .asciz \"DriverUpdate_VersionToNotShowAgain\"\n.text\n");
static __attribute__((noinline)) int hooks() { // how many places in this program lead into the core right now
    void* at[] = {kTable.f[2], fcNodeTable.f[7], (void*)PeekMessageA, (void*)GetAsyncKeyState, (void*)GetKeyState, (void*)GetKeyboardState, (void*)SetCursor, (void*)ShowCursor}; int n = 0;
    for (void* p : at) { HMODULE h; char f[MAX_PATH] = ""; if (GetModuleHandleExA(6, (LPCSTR)p, &h)) GetModuleFileNameA(h, f, sizeof f); n += strstr(f, "swlpad_") != 0; } return n; }
static int asks(const char* name, bool added) { static char m[0x130]; memset(m, 0, sizeof m); DWORD n = (DWORD)strlen(name); strcpy(m + 0x24, name); *(DWORD*)(m + 0x34) = n; m[0x38] = 15; m[0x4D] = added; return fk_guard(m); }
static DWORD WINAPI holder(void*) { // hold.txt: "<ms> <file>", and that file is held as another program would, nobody else may open it. settings.sh, retry.sh
    for (;; Sleep(5)) { char b[300] = ""; int ms = 0, at = 0; FILE* f = fopen("hold.txt", "rb"); if (!f) continue; fgets(b, sizeof b, f); fclose(f); b[strcspn(b, "\r\n")] = 0; if (sscanf(b, "%d %n", &ms, &at) < 1 || !at) continue;
        HANDLE h = CreateFileA(b + at, GENERIC_READ, 0, 0, OPEN_EXISTING, 0, 0); if (h == INVALID_HANDLE_VALUE) continue; remove("hold.txt"); Sleep(ms); CloseHandle(h); printf("held %d\n", ms); } }
static first::Area* g_otherAt; static DWORD g_other, g_otherBorn; static first::Turn g_otherTurn;
static DWORD WINAPI otherLives(void*) { const DWORD ms = atoi(getenv("FAKE_OTHER")); bool woke = false; for (;; Sleep(100)) { if (!woke && GetFileAttributesA("other.txt") != INVALID_FILE_ATTRIBUTES) woke = true; if (GetTickCount() - g_otherBorn > ms && !woke) continue; const bool mine = g_otherTurn.step(g_otherAt, g_other, GetTickCount(), true, 0, [](uint32_t, uint32_t, uint32_t) { return first::LIVES; }) == first::MINE; static int was = -1; if (mine != was) printf("other game: %s\n", mine ? "first" : "second"); was = mine; } }
static void otherGame() { // as if another game ran from this folder, see src/first.h. FAKE_OTHER: how many ms it lives. Its process stays there (it is one of Wine's); other.txt makes it wake up again
    char d[MAX_PATH + 16], n[64]; GetModuleFileNameA(0, d, MAX_PATH); strcpy(strrchr(d, '\\') + 1, "swlpad.ini"); unsigned h = 2166136261u; for (char* p = d; *p; p++) h = (h ^ (unsigned char)(*p >= 'A' && *p <= 'Z' ? *p + 32 : *p)) * 16777619u; snprintf(n, sizeof n, "Local\\swlpad-first-%08x", h);
    auto& p = g_otherAt; auto& other = g_other; auto& born = g_otherBorn; auto& t = g_otherTurn; born = GetTickCount(); if (HANDLE m = CreateFileMappingA(INVALID_HANDLE_VALUE, 0, PAGE_READWRITE, 0, sizeof(first::Area), n)) p = (first::Area*)MapViewOfFile(m, FILE_MAP_WRITE, 0, 0, sizeof(first::Area)); if (!p) return;
    PROCESSENTRY32 e = {sizeof e}; HANDLE all = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0); for (BOOL is = Process32First(all, &e); is && !other; is = Process32Next(all, &e)) if (e.th32ProcessID != GetCurrentProcessId()) if (HANDLE q = OpenProcess(SYNCHRONIZE, FALSE, e.th32ProcessID)) { other = e.th32ProcessID; CloseHandle(q); } CloseHandle(all); if (!other) return; t.step(p, other, born, true, 0, [](uint32_t, uint32_t, uint32_t) { return first::LIVES; });
    if (getenv("FAKE_NUMBER")) { p->place.v = first::both(other, born - 12000); return; } // the game ended 12 s ago, and a program that has started since has its number
    if (getenv("FAKE_THEIRS")) for (const char* f : {"typed", "chat", "chatall", "marks", "wells"}) { char x[96]; snprintf(x, sizeof x, "Data\\Gui\\Custom\\Flash\\SwlPad\\%s.xml", f); if (FILE* h = fopen(x, "wb")) { fputs("theirs\n", h); fclose(h); } } // its files. Only now: a real first game also holds swlpad.log, and by that our loader sees that it must not take them away at its start. Here it thinks it is alone. The core starts after this
    CreateThread(0, 0, otherLives, 0, 0, 0); }
static LONG WINAPI itsBox(EXCEPTION_POINTERS*) { Sleep(20000); return EXCEPTION_EXECUTE_HANDLER; }
int main(int c, char**) {
    setvbuf(stdout, 0, _IONBF, 0); // tests look while it runs
    if (getenv("FAKE_DX")) for (const char* n : {"d3dcompiler_43.dll", "d3dx11_43.dll", "d3dx9_43.dll"}) printf("%s: %s\n", n, LoadLibraryA(n) ? "there" : "NOT there"); // the client imports them
    if (getenv("FAKE_HOLDER")) CreateThread(0, 0, holder, 0, 0, 0); if (getenv("FAKE_OTHER")) otherGame();
    if (getenv("FAKE_NOSHOW")) { // a client that hides its pointer in a way we do not know
        BYTE* b = (BYTE*)GetModuleHandleA(0); auto d = (IMAGE_IMPORT_DESCRIPTOR*)(b + ((IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew))->OptionalHeader.DataDirectory[1].VirtualAddress);
        for (; d->Name; d++) for (auto n = (IMAGE_THUNK_DATA*)(b + d->OriginalFirstThunk); n->u1.AddressOfData; n++) if (!IMAGE_SNAP_BY_ORDINAL(n->u1.Ordinal)) if (char* s = (char*)((IMAGE_IMPORT_BY_NAME*)(b + n->u1.AddressOfData))->Name; !strcmp(s, "ShowCursor")) { DWORD o; VirtualProtect(s, 1, PAGE_READWRITE, &o); *s = '-'; } }
    if (is("FAKE_DO", "direct") || is("FAKE_DO", "moved")) { directStart(is("FAKE_DO", "moved")); g_onKey = [](int k) { return fk_key(k) != 0; }; }
    if (getenv("FAKE_FOCUS")) focusStart(is("FAKE_FOCUS", "other"));
    if (is("FAKE_DO", "wells") || is("FAKE_DO", "nowells")) { g_wells = true; wellsStart(is("FAKE_DO", "nowells")); } if (is("FAKE_DO", "marks") || is("FAKE_DO", "nomarks")) { g_marks = true; marksStart(is("FAKE_DO", "nomarks")); } if (is("FAKE_DO", "place") || is("FAKE_DO", "noplace")) placeStart(is("FAKE_DO", "noplace")); if (is("FAKE_DO", "follow") || is("FAKE_DO", "nofollow")) followStart(is("FAKE_DO", "nofollow")); if (c > 5) ReportFault(0, 0);
#ifdef FAKE_CLASSIC
    classicStart();
#endif
    WNDCLASSA k = {}; k.lpfnWndProc = wp; k.lpszClassName = "fg"; RegisterClassA(&k);
    if (is("FAKE_DO", "perf")) perfStart(); else perfOther();
    HWND h = CreateWindowA("fg", "swlpad test", WS_OVERLAPPEDWINDOW | WS_VISIBLE, 50, 50, 640, 360, 0, 0, 0, 0);
    SetForegroundWindow(h); SetFocus(h); SetCursorPos(200, 200);
    int W = 640, H = 360; if (getenv("FAKE_SIZE")) sscanf(getenv("FAKE_SIZE"), "%dx%d", &W, &H);
    bool srgb = is("FAKE_FMT", "srgb"), msaa = is("FAKE_FMT", "msaa");
    if (is("FAKE_DRIVER", "other")) { DWORD o; VirtualProtect(fk_drv + 16, 1, PAGE_EXECUTE_READWRITE, &o); fk_drv[16] = 0xD8; VirtualProtect(fk_drv + 16, 1, o, &o); } // a client with other code there
    IDXGIFactory* f; CreateDXGIFactory(__uuidof(IDXGIFactory), (void**)&f);
    ID3D11Device* d; ID3D11DeviceContext* x; HRESULT r = D3D11CreateDevice(0, D3D_DRIVER_TYPE_HARDWARE, 0, 0, 0, 0, D3D11_SDK_VERSION, &d, 0, &x);
    if (FAILED(r)) { printf("no graphics chip (%08lx), drawing in software\n", r); r = D3D11CreateDevice(0, D3D_DRIVER_TYPE_WARP, 0, 0, 0, 0, D3D11_SDK_VERSION, &d, 0, &x); }
    printf("device %08lx\n", r); if (FAILED(r)) return 1;
    DXGI_SWAP_CHAIN_DESC s = {}; s.BufferDesc.Width = W; s.BufferDesc.Height = H; s.BufferDesc.Format = srgb ? DXGI_FORMAT_R8G8B8A8_UNORM_SRGB : DXGI_FORMAT_R8G8B8A8_UNORM;
    s.SampleDesc.Count = msaa ? 4 : 1; s.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT; s.BufferCount = 1; s.OutputWindow = h; s.Windowed = TRUE;
    fk_old = getenv("FAKE_DRIVER") && !is("FAKE_DRIVER", "new"); IDXGISwapChain* sc; r = f->CreateSwapChain(d, &s, &sc); printf("swapchain %08lx\n", r); if (getenv("FAKE_DRIVER")) printf("drivers: %s\n", fk_drivers() ? "ASKED" : "not asked");
    ID3D11Texture2D* bb; ID3D11RenderTargetView* v; auto target = [&] { sc->GetBuffer(0, __uuidof(ID3D11Texture2D), (void**)&bb); d->CreateRenderTargetView(bb, 0, &v); }; target();

    // The game's own drawing: an orange block whose pipeline is set up once and never again, so anything our Present hook leaves behind shows.
    ID3D11VertexShader* vs = 0; ID3D11PixelShader* ps = 0; ID3D11Texture2D* t; ID3D11ShaderResourceView* sr = 0; ID3D11BlendState* bl = 0; ID3D11RasterizerState* rs = 0; ID3D11DepthStencilState* dss = 0;
    { d->CreateVertexShader(ptr::PTR_VS, sizeof ptr::PTR_VS, 0, &vs); d->CreatePixelShader(ptr::PTR_PS, sizeof ptr::PTR_PS, 0, &ps);
        DWORD px = 0xff0080ff; D3D11_TEXTURE2D_DESC o = {1, 1, 1, 1, DXGI_FORMAT_R8G8B8A8_UNORM, {1, 0}, D3D11_USAGE_DEFAULT, D3D11_BIND_SHADER_RESOURCE, 0, 0}; D3D11_SUBRESOURCE_DATA q = {&px, 4, 0};
        d->CreateTexture2D(&o, &q, &t); d->CreateShaderResourceView(t, 0, &sr);
        D3D11_BLEND_DESC b = {}; b.RenderTarget[0] = {TRUE, D3D11_BLEND_BLEND_FACTOR, D3D11_BLEND_ZERO, D3D11_BLEND_OP_ADD, D3D11_BLEND_ONE, D3D11_BLEND_ZERO, D3D11_BLEND_OP_ADD, 15}; d->CreateBlendState(&b, &bl);
        D3D11_RASTERIZER_DESC a = {D3D11_FILL_SOLID, D3D11_CULL_NONE, FALSE, 0, 0, 0, TRUE, TRUE, FALSE, FALSE}; d->CreateRasterizerState(&a, &rs);
        D3D11_DEPTH_STENCIL_DESC z = {}; z.DepthFunc = D3D11_COMPARISON_ALWAYS; d->CreateDepthStencilState(&z, &dss); }
    const float bf[4] = {1, 1, 1, 1}; D3D11_VIEWPORT vp = {20, 300, 40, 30, 0, 1}; D3D11_RECT cut = {25, 300, 60, 330};
    { x->VSSetShader(vs, 0, 0); x->PSSetShader(ps, 0, 0); x->PSSetShaderResources(0, 1, &sr); x->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLESTRIP);
        x->OMSetBlendState(bl, bf, 0xffffff); x->OMSetDepthStencilState(dss, 3); x->RSSetState(rs); x->RSSetViewports(1, &vp); x->RSSetScissorRects(1, &cut); x->OMSetRenderTargets(1, &v, 0); }

    if (is("FAKE_DO", "noshader")) { void** slot = &(*(void***)d)[15]; DWORD o; VirtualProtect(slot, sizeof *slot, PAGE_READWRITE, &o); *slot = (void*)noShader; } // ID3D11Device::CreatePixelShader

    static volatile LONG heard, wrong; static bool slow = is("FAKE_DO", "slow"); if (slow) { // a core is replaced while threads of the game are in its code
        CreateThread(0, 0, [](void*) WINAPI -> DWORD { for (;;) { chat("General", "Say", "Ann", "slow"); InterlockedIncrement(&heard); } }, 0, 0, 0); CreateThread(0, 0, [](void*) WINAPI -> DWORD { for (;;) if (asks("SwlPadOther", true)) InterlockedIncrement(&wrong); }, 0, 0, 0); }
    int async = 0, kbs = 0, ks = 0, frames = 0, step = 0, seen = 0; DWORD ms = getenv("FAKE_MS") ? atoi(getenv("FAKE_MS")) : 5000;
    HCURSOR arrow = g_cur = makeCursor(); bool once = is("FAKE_DO", "once"); if (is("FAKE_DO", "class") || is("FAKE_DO", "aim") || is("FAKE_DO", "leave")) SetClassLongA(h, GCL_HCURSOR, (LONG)LoadCursorA(0, (LPCSTR)IDC_ARROW));
    auto save = [&](const char* name) { // what is on the screen
    D3D11_TEXTURE2D_DESC td; bb->GetDesc(&td); ID3D11Texture2D *st, *one = bb;
    if (msaa) { td.SampleDesc.Count = 1; td.Usage = D3D11_USAGE_DEFAULT; td.BindFlags = D3D11_BIND_RENDER_TARGET; td.MiscFlags = 0; d->CreateTexture2D(&td, 0, &one); x->ResolveSubresource(one, 0, bb, 0, td.Format); }
    td.Usage = D3D11_USAGE_STAGING; td.BindFlags = 0; td.MiscFlags = 0; td.CPUAccessFlags = D3D11_CPU_ACCESS_READ; d->CreateTexture2D(&td, 0, &st);
    x->CopyResource(st, one); D3D11_MAPPED_SUBRESOURCE m; x->Map(st, 0, D3D11_MAP_READ, 0, &m);
    FILE* o = fopen(name, "wb"); fprintf(o, "P6 %d %d 255\n", W, H);
    for (int y = 0; y < H; y++) for (int i = 0; i < W; i++) fwrite((BYTE*)m.pData + y * m.RowPitch + i * 4, 1, 3, o); fclose(o); x->Unmap(st, 0); st->Release(); if (one != bb) one->Release(); };
    auto rawPos = (BOOL (WINAPI*)(int, int))GetProcAddress(GetModuleHandleA("user32.dll"), "SetCursorPos"); // not through the import, so the loader does not see it
    for (DWORD t = GetTickCount(), n; (n = GetTickCount() - t) < ms; frames++) {
        if (g_hid) {} else if (!once || !frames) SetCursor(arrow);
        if (g_follows) { followFrame(h, n); if (fkf_done) break; }
        if (frames % 16 == 0 && GetFileAttributesA("end.txt") != INVALID_FILE_ATTRIBUTES) break; // a test that has seen all it wants
        if (is("FAKE_DO", "class")) { SendMessageA(h, WM_SETCURSOR, (WPARAM)h, MAKELPARAM(HTCLIENT, WM_MOUSEMOVE)); }
        { static int was = -1, now = -1; static DWORD at; if (int h = hooks(); h != now) { now = h; at = n; } if (now != was && n - at > 350) printf("hooks %d\n", was = now); } // once it has settled
        MSG m; static unsigned turn; while (++turn % 3 ? PeekMessageA(&m, 0, 0, 0, PM_REMOVE) : PeekMessageW(&m, 0, 0, 0, PM_REMOVE)) // now and then by another way, like the browser in the real game
        { TranslateMessage(&m); DispatchMessageA(&m); }
        if (is("FAKE_DO", "login")) { static char session[0x1B0]; static int at = -1; if (frames % 5 == 0) if (FILE* q = fopen("login.txt", "rb")) { int v; if (fscanf(q, "%d", &v) == 1 && v != at) { at = v; *(int*)(session + 0x24) = v; fk_session = session; printf("state %d: list %d, logon %d, another %d, the game's %d\n", v, asks("SwlPadLogin", true), asks("SwlPadLogon", true), asks("SwlPadOther", true), asks("SwlPadLogin", false)); } fclose(q); } }
        if (is("FAKE_DO", "keys") && n > 3000 && n % 1000 < 20) keybd_event('W', 0x11, 0, 0); // somebody, or Steam, holds a key
        if (GetAsyncKeyState('W') & 0x8000) async++;
        BYTE kb[256]; GetKeyboardState(kb); if (kb['W'] & 0x80) kbs++; if (GetKeyState('W') & 0x8000) ks++;
        if (is("FAKE_DO", "perf") && (int)n / 5000 > step) { step = (int)n / 5000; Sleep(70); } // a long frame now and then, for the counter "watch"
        if (is("FAKE_DO", "perf") && frames % 4 == 0) { static bool away; bool now = GetFileAttributesA("away.txt") != INVALID_FILE_ATTRIBUTES; if (now != away || (now && GetForegroundWindow() == h)) { SetForegroundWindow((away = now) ? GetDesktopWindow() : h); DWORD p = 0; GetWindowThreadProcessId(GetForegroundWindow(), &p); printf("in front: %s\n", p == GetCurrentProcessId() ? "the game" : "another window"); fflush(stdout); } } // another window is in front for as long as the file is there
        if (is("FAKE_DO", "jump") && n > 3200 && !step) { step++; POINT p; GetCursorPos(&p); rawPos(p.x - 80, p.y); } // the pointer is put elsewhere, once
        if (is("FAKE_DO", "mouse") && n > 3200 && step < 20) { step++; INPUT i = {}; i.type = INPUT_MOUSE; i.mi.dx = -2; i.mi.dwFlags = MOUSEEVENTF_MOVE; SendInput(1, &i, sizeof i); }
        if (is("FAKE_DO", "aim")) { // 1 s: aims. 2 s: a hand moves the mouse. 3.5 s: a pointer. 4 s: the hand again
            static int st, k; static POINT p; auto real = (BOOL (WINAPI*)(LPPOINT))GetProcAddress(GetModuleHandleA("user32.dll"), "GetCursorPos"); auto said = [&](const char* w) { real(&p); POINT q; GetCursorPos(&q); printf("aim %s: turned %d, real %ld,%ld, asked %ld,%ld\n", w, g_turn, p.x, p.y, q.x, q.y); };
            auto hand = [] { INPUT i = {}; i.type = INPUT_MOUSE; i.mi.dx = 3; i.mi.dy = 1; i.mi.dwFlags = MOUSEEVENTF_MOVE; SendInput(1, &i, sizeof i); };
            static int polled; static bool down; auto press = [](bool d) { if (d == down) return; down = d; mouse_event(d ? MOUSEEVENTF_LEFTDOWN : MOUSEEVENTF_LEFTUP, 0, 0, 0, 0); }; // a real button, once while aiming and once with a pointer
            if (st == 0 && n > 1000) { st = 1; g_mid = {300, 150}; SetCapture(h); POINT c = g_mid; ClientToScreen(h, &c); SetCursorPos(c.x, c.y); pointer(false); g_aiming = true; }
            static int right = getenv("FAKE_RIGHT") ? 1 : 0; if (right == 1 && n > 1900) { right = 2; mouse_event(MOUSEEVENTF_RIGHTDOWN, 0, 0, 0, 0); } if (right == 2 && n > 2900) { right = 3; mouse_event(MOUSEEVENTF_RIGHTUP, 0, 0, 0, 0); } // held while the hand moves
            if (st == 1 && n > 2000) { st = 2; said("before the hand"); } if (st == 2) { if (k < 20) { k++; hand(); } else if (n > 2400 && n < 2500) press(true); else if (n > 2600) press(false); if (GetAsyncKeyState(VK_LBUTTON) < 0 && !polled++) printf("aim polled\n"); if (n > 2800) { st = 3; said("after the hand"); } }
            if (st == 3 && n > 3500 && !getenv("FAKE_KEEP")) { st = 4; g_aiming = false; ReleaseCapture(); pointer(true); } if (st == 4 && n > 4000) { st = 5; k = moves; said("with a pointer"); hand(); } if (st == 5 && n > 4400) { st = 6; said("moved with a pointer"); printf("aim heard %d\n", moves > k); press(true); } if (st == 6 && n > 4600) press(false); }
#ifdef FAKE_CLASSIC
        classicFrame(h, n);
#endif
        static bool turns = is("FAKE_DO", "turn"); if (turns) lookFrame(h, n);
        if (is("FAKE_DO", "stay")) { // a pointer all the time. The hand takes the mouse away at 3 s
            static int st, k; static DWORD step; if (!st) { st = 1; SetWindowPos(h, 0, 0, 0, 400, 300, SWP_NOZORDER | SWP_NOMOVE); rawPos(250, 150); } if (n > 3000 && k < 8 && n - step > 12) { step = n; if (++k == 8) printf("mark %lld away\n", now()); INPUT i = {}; i.type = INPUT_MOUSE; i.mi.dx = k < 5 ? 5 : 12; i.mi.dwFlags = MOUSEEVENTF_MOVE; SendInput(1, &i, sizeof i); } }
        if (is("FAKE_DO", "leave")) { // in ms: what happens to the pointer. The window covers only a part of the screen, so there is somewhere to go
            static int st; static DWORD step; auto mark = [&](const char* w) { POINT p; auto real = (BOOL (WINAPI*)(LPPOINT))GetProcAddress(GetModuleHandleA("user32.dll"), "GetCursorPos"); real(&p); ScreenToClient(h, &p); printf("mark %lld %s %ld,%ld\n", now(), w, p.x, p.y); };
            auto hand = [&](int dx, int count) { static int k; if (n - step < 12) return false; step = n; if (k++ < count) { INPUT i = {}; i.type = INPUT_MOUSE; i.mi.dx = dx; i.mi.dwFlags = MOUSEEVENTF_MOVE; SendInput(1, &i, sizeof i); return false; } k = 0; return true; };
            if (st == 0) { st = 1; SetWindowPos(h, 0, 0, 0, 400, 300, SWP_NOZORDER | SWP_NOMOVE); RECT r; GetWindowRect(h, &r); printf("window %ld,%ld to %ld,%ld of %dx%d\n", r.left, r.top, r.right, r.bottom, GetSystemMetrics(SM_CXVIRTUALSCREEN), GetSystemMetrics(SM_CYVIRTUALSCREEN)); }
            if (st == 1 && n > 1000) { st = 2; g_mid = {200, 120}; rawPos(150, 150); SetCapture(h); POINT c = g_mid; ClientToScreen(h, &c); SetCursorPos(c.x, c.y); pointer(false); g_aiming = true; }
            if (st == 2 && n > 2500) { st = 3; mark("aims"); } if (st == 3 && hand(2, 20)) { st = 4; mark("moved"); }
            if (st == 4 && n > 5800) { st = 5; mark("rests"); } if (st == 5 && hand(2, 20)) { st = 6; mark("again"); } if (st == 6 && n > 6500) st = 7; if (st == 7 && hand(12, 4)) { st = 8; mark("away"); }
            if (st == 8 && n > 9600) { st = 9; mark("long away"); g_aiming = false; ReleaseCapture(); pointer(true); } if (st == 9 && n > 10400) { st = 10; mark("shown"); pointer(false); } if (st == 10 && n > 11000) { st = 11; mark("end"); pointer(true); } }
        if (is("FAKE_DO", "focus") && step == (n > 3200) + (n > 3500) - 1) { step++; SetForegroundWindow(step == 1 ? GetDesktopWindow() : h); }
        if (n > 1200 && step == 0 && frames % 100 == 0) { // resize, as the game does when its window changes: fails if anyone still holds the back buffer
            x->OMSetRenderTargets(0, 0, 0); v->Release(); ULONG left = bb->Release(); r = sc->ResizeBuffers(1, W, H, s.BufferDesc.Format, 0); target(); x->OMSetRenderTargets(1, &v, 0);
            if (!seen++) printf("resize %08lx, %lu references left\n", r, left); }
        if (frames % 8 == 5 && DeleteFileA("grab.txt")) { save("grab.new"); MoveFileExA("grab.new", "grab.ppm", MOVEFILE_REPLACE_EXISTING); } // shoot.sh: what is on the screen now
        static const char* frame_ = getenv("FAKE_FRAME"); if (frame_) Sleep(atoi(frame_)); if (getenv("FAKE_FOCUS")) { focusFrame(); if (GetFileAttributesA("end.txt") != INVALID_FILE_ATTRIBUTES) ms = 0; }
        if (g_direct) directFrame(); if (is("FAKE_DO", "chat") || g_direct) { if (!g_direct) { chatFrame(n); linkFrame(); } static int said; static DWORD spoke; if (!g_direct && n > 2500 && n - spoke > 300 && said < 12 && (said < 6 || GetFileAttributesA("go.txt") != INVALID_FILE_ATTRIBUTES)) { spoke = n;  char t[64]; snprintf(t, sizeof t, "line %d of the talk", ++said); chat("General", "Say", "Ann", said == 2 ? "<font color='#fff'>a &lt;b&gt; &amp; c</font><br/>gr\xC3\xBC\xC3\x9F \xE9" : said == 4 ? "line 4 <a style=\"text-decoration:none\" href=\"itemref://7/8/9/20/1/1/1:2:3:4/a:b:c:d/ffffffff:0:0:0\"><font color=#2b6ff>[Old Lamp]</font></a> of the talk <a href=\"http://example.com/\">here</a>" : t); if (said % 3 == 0) chat("Combat", "Combat", "", "You hit Zombie for a rather long 1234 points"); }
            static int keys[64], nk, ki; static DWORD kt; static bool kd; // one key at a time, so our own loop goes on and can see it
            if (ki >= nk) { nk = ki = 0; if (FILE* q = fopen("press.txt", "rb")) { while (nk < 64 && fscanf(q, "%x", &keys[nk]) == 1) nk++; fclose(q); remove("press.txt"); } }
            else if ((keys[ki] & ~0xFF) == 0x5000) { static int gap = getenv("FAKE_GAP") ? atoi(getenv("FAKE_GAP")) : 30; static DWORD fast; if (n - fast > 1000) fast = n - gap; for (; ki < nk && (keys[ki] & ~0xFF) == 0x5000 && n - fast >= (DWORD)gap; fast += gap) { BYTE vk = (BYTE)keys[ki++], at = (BYTE)MapVirtualKeyA(vk, 0); keybd_event(vk, at, 0, 0); keybd_event(vk, at, KEYEVENTF_KEYUP, 0); } kt = n; } // 0x50xx: typed, one every FAKE_GAP ms, several in a long frame
            else if (n - kt > 45 && (keys[ki] == 0x803 || keys[ki] == 0x804)) { kt = n; pointer(keys[ki++] == 0x804); } // it aims, or shows its pointer
            else if (n - kt > 45 && (keys[ki] & ~0x10FF) == 0x2000) { kt = n; BYTE vk = (BYTE)keys[ki]; keybd_event(vk, vk == VK_NUMPAD1 ? 0x4F : (BYTE)MapVirtualKeyA(vk, 0), keys[ki] & 0x1000 ? KEYEVENTF_KEYUP : 0, 0); ki++; } // 0x20xx: goes down and stays there, 0x30xx: goes up. Wine names no scan code for the number pad; a keyboard has one
            else if (n - kt > 45 && (keys[ki] & ~0xFF) == 0x4000) { kt = n; BYTE vk = (BYTE)keys[ki]; if (!kd) keybd_event(VK_MENU, 0, 0, 0); keybd_event(vk, (BYTE)MapVirtualKeyA(vk, 0), kd ? KEYEVENTF_KEYUP : 0, 0); if (kd) { keybd_event(VK_MENU, 0, KEYEVENTF_KEYUP, 0); ki++; } kd = !kd; } // 0x40xx: with Alt
            else if (n - kt > 45 && keys[ki] >= 0x800) { kt = n; int v = keys[ki]; if (v >= 0x1000000) { POINT p = {v >> 12 & 0xFFF, v & 0xFFF}; ClientToScreen(h, &p); SetCursorPos(p.x, p.y); ki++; } // 0x1xxxyyy: the mouse goes there, 801 left button, 802 middle, 805 the fourth, 806 right
                else if (v >= 0x805) { if (v == 0x805) mouse_event(kd ? MOUSEEVENTF_XUP : MOUSEEVENTF_XDOWN, 0, 0, XBUTTON1, 0); else mouse_event(kd ? MOUSEEVENTF_RIGHTUP : MOUSEEVENTF_RIGHTDOWN, 0, 0, 0, 0); if (kd) ki++; kd = !kd; } else { bool mid = v & 2; mouse_event(kd ? mid ? MOUSEEVENTF_MIDDLEUP : MOUSEEVENTF_LEFTUP : mid ? MOUSEEVENTF_MIDDLEDOWN : MOUSEEVENTF_LEFTDOWN, 0, 0, 0, 0); if (kd) ki++; kd = !kd; } }
            else if (n - kt > 45 && keys[ki] & 0x200) { static int held; kt = n; BYTE vk = (BYTE)keys[ki]; keybd_event(vk, (BYTE)MapVirtualKeyA(vk, 0), ++held > 4 ? KEYEVENTF_KEYUP : 0, 0); if (held > 4) { held = 0; ki++; } } // 0x2xx: held, so that it repeats
            else if (n - kt > 45) { kt = n; int vk = keys[ki]; if (vk & 0x400 && !kd) keybd_event(VK_CONTROL, 0, 0, 0); if (vk & 0x100 && !kd) keybd_event(VK_SHIFT, 0, 0, 0); keybd_event((BYTE)vk, (BYTE)MapVirtualKeyA(vk & 0xFF, 0), kd ? KEYEVENTF_KEYUP : 0, 0); if (vk & 0x100 && kd) keybd_event(VK_SHIFT, 0, KEYEVENTF_KEYUP, 0); if (vk & 0x400 && kd) keybd_event(VK_CONTROL, 0, KEYEVENTF_KEYUP, 0); if (kd) ki++; kd = !kd; }
            static int polled; BYTE kk[256]; GetKeyboardState(kk); if (GetAsyncKeyState('H') & 0x8000 || GetKeyState('H') & 0x8000 || kk['H'] & 0x80) if (!polled++) printf("polled H\n"); static int esc; if (GetAsyncKeyState(VK_ESCAPE) & 0x8000 || GetKeyState(VK_ESCAPE) & 0x8000 || kk[VK_ESCAPE] & 0x80) if (!esc++) printf("polled Esc\n"); if (!GetAsyncKeyState(VK_ESCAPE)) esc = 0; }
        float g[4] = {.4f, .4f, .4f, 1}; x->ClearRenderTargetView(v, g); x->Draw(4, 0); if (g_perf) perfShow(sc); else sc->Present(turns ? 0 : 1, 0);
    }
    { // wipe the block and draw it once more after the last Present
        ID3D11DeviceContext1* x1; x->QueryInterface(__uuidof(ID3D11DeviceContext1), (void**)&x1); float k[4] = {0, 0, 0, 1}; D3D11_RECT q = {20, 300, 60, 330}; x1->ClearView(v, k, &q, 1); x->Draw(4, 0);
        ID3D11VertexShader* a; ID3D11PixelShader* b; ID3D11ShaderResourceView* e; ID3D11BlendState* i; ID3D11RasterizerState* j; ID3D11DepthStencilState* l; ID3D11RenderTargetView* o; D3D11_PRIMITIVE_TOPOLOGY tp; D3D11_VIEWPORT w; D3D11_RECT z; UINT n = 1, n2 = 1, mask, ref; float fa[4];
        x->VSGetShader(&a, 0, 0); x->PSGetShader(&b, 0, 0); x->PSGetShaderResources(0, 1, &e); x->OMGetBlendState(&i, fa, &mask); x->RSGetState(&j); x->OMGetDepthStencilState(&l, &ref); x->OMGetRenderTargets(1, &o, 0); x->IAGetPrimitiveTopology(&tp); x->RSGetViewports(&n, &w); x->RSGetScissorRects(&n2, &z);
        printf("state kept %d\n", a == vs && b == ps && e == sr && i == bl && !memcmp(fa, bf, sizeof bf) && mask == 0xffffff && j == rs && l == dss && ref == 3 && o == v && tp == D3D11_PRIMITIVE_TOPOLOGY_TRIANGLESTRIP && n == 1 && !memcmp(&w, &vp, sizeof w) && n2 == 1 && !memcmp(&z, &cut, sizeof z)); }
    save("frame.ppm");
    RECT cr; GetClientRect(h, &cr); printf("client area %ldx%ld\n", cr.right, cr.bottom); CURSORINFO ci = {}; ci.cbSize = sizeof ci; GetCursorInfo(&ci); POINT q; GetCursorPos(&q); ScreenToClient(h, &q); printf("pointer client %ld,%ld real %s counted %d\n", q.x, q.y, ci.hCursor ? "visible" : "blank", (int)(ci.flags & CURSOR_SHOWING));
    POINT p; GetCursorPos(&p);
    printf("chat passed on %d\n", g_passed); chatEnd(); if (slow) printf("slow: heard %ld, wrong answers %ld\n", heard, wrong); printf("frames %d | space downs %d | W downs %d | W async/kbd/key frames %d/%d/%d | mouse moves %d | cursor %ld,%ld | foreground %d\n", frames, spaces, ws, async, kbs, ks, moves, p.x, p.y, GetForegroundWindow() == h);
    if (const char* l = getenv("FAKE_LASTS")) { // it is over, but the process stays for 20 s. plays: it is not over after all. closes: without a window. crash: in the handler for it, with window and all threads, as with a box of Windows
        printf("lasts\n"); if (*l == 'p') { for (DWORD t = GetTickCount(); GetTickCount() - t < 20000; Sleep(10)) { MSG m; while (PeekMessageA(&m, 0, 0, 0, PM_REMOVE)) DispatchMessageA(&m); } } else if (*l == 'c' && l[1] == 'l') { DestroyWindow(h); Sleep(20000); } else { SetUnhandledExceptionFilter(itsBox); *(volatile int*)8 = 1; } }
    if (getenv("FAKE_QUIT")) { PostQuitMessage(0); MSG m; while (PeekMessageA(&m, 0, 0, 0, PM_REMOVE) && m.message != WM_QUIT) {} } // closed by the player, for the report (test/diagnoseplay.sh); otherwise it just ends
}
