// Stage, a tool for developers: opens our screens, moves the marks in them and takes pictures for the README. Commands come from tools/stage through files in this folder. docs/stage.md
// do.txt   "<number> <command>", put there by renaming; a number that was there when we started is old
// done.txt the answer: "<number> ok|no", then one "key=value" a line
// The core decides what is allowed and ends it when the player touches anything. This file only takes pictures: of the game's own picture, so nothing else of the desktop can be in them.
#include <windows.h>
#define COBJMACROS
#include <d3d11.h>
#include <dxgi.h>
#include <stdio.h>
#include <string.h>
#include <vector>
#include "addon.h"
static const AddonHost* H; static const AddonStage* S; static HANDLE g_thread, g_end; static volatile LONG g_w, g_h;

// ---------- a picture: asked for by our thread, copied by the game's drawing thread, fetched some frames later so that the game never waits ----------
enum { IDLE, ASKED, COPIED, HERE, FAILED }; static volatile LONG g_shot; static std::vector<BYTE> g_rgb; static UINT g_pw, g_ph; static char g_why[96];
static ID3D11Texture2D* g_copy; static ID3D11DeviceContext* g_ctx; static DXGI_FORMAT g_fmt;
static void drop() { if (g_copy) g_copy->Release(); if (g_ctx) g_ctx->Release(); g_copy = 0; g_ctx = 0; }
static void failed(const char* s, HRESULT r = 0) { snprintf(g_why, sizeof g_why, r ? "%s (%08lx)" : "%s", s, r); drop(); g_shot = FAILED; }
static bool ready() { AddonStageState s; s.size = sizeof s; S->state(H, &s); return s.live && s.ready && s.front; }
static int bytes(DXGI_FORMAT f) { // 1 red first, 2 blue first, 3 ten bits a colour
    switch (f) { case DXGI_FORMAT_R8G8B8A8_UNORM: case DXGI_FORMAT_R8G8B8A8_UNORM_SRGB: case DXGI_FORMAT_R8G8B8A8_TYPELESS: return 1; case DXGI_FORMAT_B8G8R8A8_UNORM: case DXGI_FORMAT_B8G8R8A8_UNORM_SRGB: case DXGI_FORMAT_B8G8R8A8_TYPELESS: case DXGI_FORMAT_B8G8R8X8_UNORM: case DXGI_FORMAT_B8G8R8X8_UNORM_SRGB: return 2; case DXGI_FORMAT_R10G10B10A2_UNORM: return 3; default: return 0; }
}
static void copy(IDXGISwapChain* sc) {
    if (!ready()) return failed("the stage is off, or names are not hidden yet"); ID3D11Texture2D *bb = 0, *flat = 0; ID3D11Device* dev = 0; HRESULT r;
    if (FAILED(r = sc->GetBuffer(0, __uuidof(ID3D11Texture2D), (void**)&bb)) || FAILED(r = sc->GetDevice(__uuidof(ID3D11Device), (void**)&dev))) { if (bb) bb->Release(); return failed("no picture", r); }
    D3D11_TEXTURE2D_DESC d; bb->GetDesc(&d); g_pw = d.Width; g_ph = d.Height; g_fmt = d.Format; dev->GetImmediateContext(&g_ctx); D3D11_TEXTURE2D_DESC t = d; t.SampleDesc = {1, 0}; t.MipLevels = t.ArraySize = 1; t.MiscFlags = 0; t.CPUAccessFlags = 0; t.Usage = D3D11_USAGE_DEFAULT; t.BindFlags = D3D11_BIND_RENDER_TARGET;
    if (!bytes(d.Format)) { bb->Release(); dev->Release(); snprintf(g_why, sizeof g_why, "unknown kind of picture, %d", d.Format); drop(); g_shot = FAILED; return; }
    if (d.SampleDesc.Count > 1 && SUCCEEDED(r = dev->CreateTexture2D(&t, 0, &flat))) g_ctx->ResolveSubresource(flat, 0, bb, 0, d.Format);
    t.Usage = D3D11_USAGE_STAGING; t.BindFlags = 0; t.CPUAccessFlags = D3D11_CPU_ACCESS_READ; if (d.SampleDesc.Count == 1 || flat) r = dev->CreateTexture2D(&t, 0, &g_copy);
    if (g_copy) g_ctx->CopyResource(g_copy, flat ? flat : bb); if (flat) flat->Release(); bb->Release(); dev->Release(); if (!g_copy) return failed("no memory for the picture", r); g_shot = COPIED;
}
static void fetch() {
    D3D11_MAPPED_SUBRESOURCE m; HRESULT r = g_ctx->Map(g_copy, 0, D3D11_MAP_READ, D3D11_MAP_FLAG_DO_NOT_WAIT, &m); if (r == DXGI_ERROR_WAS_STILL_DRAWING) return; if (FAILED(r)) return failed("cannot read the picture", r);
    int kind = bytes(g_fmt); g_rgb.resize((size_t)g_pw * g_ph * 3); BYTE* o = g_rgb.data(); // blue, green, red, as a BMP wants them
    for (UINT y = 0; y < g_ph; y++) { const BYTE* p = (const BYTE*)m.pData + y * m.RowPitch; for (UINT x = 0; x < g_pw; x++, p += 4, o += 3) { if (kind == 3) { UINT v = *(const UINT*)p; o[0] = v >> 22; o[1] = v >> 12; o[2] = v >> 2; } else { o[0] = p[kind == 1 ? 2 : 0]; o[1] = p[1]; o[2] = p[kind == 1 ? 0 : 2]; } } }
    g_ctx->Unmap(g_copy, 0); drop(); g_shot = HERE;
}
static void frame(const AddonCanvas* c) {
    auto sc = (IDXGISwapChain*)c->swapChain; DXGI_SWAP_CHAIN_DESC d; if (c->frame % 60 == 0 && SUCCEEDED(sc->GetDesc(&d))) { g_w = d.BufferDesc.Width; g_h = d.BufferDesc.Height; }
    if (g_shot == ASKED) copy(sc); else if (g_shot == COPIED) fetch();
}
static bool shoot(const char* name, char* why, int cap) {
    auto no = [&](const char* s) { snprintf(why, cap, "%s", s); return false; }; int n = 0; for (; name[n]; n++) if (!((name[n] >= 'a' && name[n] <= 'z') || (name[n] >= '0' && name[n] <= '9') || (name[n] == '-' && n))) return no("a name of small letters, digits and -"); if (!n || n > 48) return no("a name of small letters, digits and -");
    if (!ready()) return no("the stage is off, or names are not hidden yet"); InterlockedExchange(&g_shot, ASKED); for (int i = 0; i < 300 && g_shot != HERE && g_shot != FAILED; i++) if (WaitForSingleObject(g_end, 10) == WAIT_OBJECT_0) return no("switched off");
    if (g_shot == FAILED) { g_shot = IDLE; return no(g_why); } if (g_shot != HERE) { if (InterlockedCompareExchange(&g_shot, IDLE, ASKED) != ASKED) for (int i = 0; i < 100 && g_shot == COPIED; i++) Sleep(20); if (g_shot != HERE) { g_shot = IDLE; return no("the game draws nothing"); } }
    char dir[MAX_PATH + 32], f[MAX_PATH + 96]; snprintf(dir, sizeof dir, "%sshots", H->dir); CreateDirectoryA(dir, 0); snprintf(f, sizeof f, "%s\\%s.bmp", dir, name); FILE* h = fopen(f, "wb"); if (!h) { g_shot = IDLE; return no("cannot write the picture"); }
    UINT row = (g_pw * 3 + 3) & ~3u; BITMAPFILEHEADER b = {}; BITMAPINFOHEADER i = {}; b.bfType = 0x4D42; b.bfOffBits = sizeof b + sizeof i; b.bfSize = b.bfOffBits + row * g_ph; i.biSize = sizeof i; i.biWidth = g_pw; i.biHeight = g_ph; i.biPlanes = 1; i.biBitCount = 24;
    static const BYTE pad[4] = {}; bool ok = fwrite(&b, sizeof b, 1, h) == 1 && fwrite(&i, sizeof i, 1, h) == 1; for (UINT y = g_ph; ok && y-- > 0;) { ok = fwrite(&g_rgb[(size_t)y * g_pw * 3], 1, g_pw * 3, h) == g_pw * 3; if (ok && row > g_pw * 3) ok = fwrite(pad, 1, row - g_pw * 3, h) == row - g_pw * 3; }
    ok = !fclose(h) && ok; g_shot = IDLE; if (!ok) { DeleteFileA(f); return no("cannot write the picture"); } snprintf(why, cap, "%s.bmp", name); return true;
}

// ---------- commands ----------
static bool read(unsigned* n, char* words, int cap) {
    char p[MAX_PATH + 32], b[160] = ""; snprintf(p, sizeof p, "%sdo.txt", H->dir); FILE* f = fopen(p, "rb"); if (!f) return false; size_t k = fread(b, 1, sizeof b - 1, f); fclose(f); b[k] = 0; if (char* e = strpbrk(b, "\r\n")) *e = 0;
    char* q; *n = strtoul(b, &q, 10); if (q == b || *q != ' ') return false; snprintf(words, cap, "%s", q + 1); return true;
}
static void answer(unsigned n, bool ok, const char* text) {
    AddonStageState s; s.size = sizeof s; S->state(H, &s); char p[MAX_PATH + 32], t[MAX_PATH + 40]; snprintf(p, sizeof p, "%sdone.txt", H->dir); snprintf(t, sizeof t, "%s.new", p); FILE* f = fopen(t, "wb"); if (!f) return;
    fprintf(f, "%u %s\ntext=%s\nstage=%s\nscreen=%s\nready=%d\nfront=%d\nsize=%ldx%ld\nwhy=%s\n", n, ok ? "ok" : "no", text, !s.live ? "off" : s.live == 2 ? "clean" : "names", s.screen ? s.name : "none", s.ready, s.front, g_w, g_h, s.live ? "" : s.why); fclose(f); MoveFileExA(t, p, MOVEFILE_REPLACE_EXISTING);
}
static DWORD WINAPI run(void*) {
    unsigned last = 0, n; char w[128], a[128]; read(&last, w, sizeof w); bool busy = false; answer(last, true, "here");
    while (WaitForSingleObject(g_end, 30) == WAIT_TIMEOUT) {
        if (!read(&n, w, sizeof w) || n == last) continue; last = n; a[0] = 0; bool ok; int ms; char e;
        if (!strcmp(w, "state")) ok = true; else if (!strncmp(w, "shot ", 5)) ok = shoot(w + 5, a, sizeof a);
        else if (sscanf(w, "wait %d%c", &ms, &e) == 1) { ok = ms >= 0 && ms <= 10000; if (!ok) strcpy(a, "0 to 10000 milliseconds"); else WaitForSingleObject(g_end, ms); }
        else ok = S->run(H, w, a, sizeof a);
        if (!ok && !busy) H->log(H, "refused: %s", a); busy = !ok; answer(n, ok, a); // only the first of several
    }
    return 0;
}
static bool stop() { SetEvent(g_end); bool ok = WaitForSingleObject(g_thread, 2500) == WAIT_OBJECT_0; if (ok) { CloseHandle(g_thread); CloseHandle(g_end); drop(); char p[MAX_PATH + 32]; snprintf(p, sizeof p, "%sdone.txt", H->dir); DeleteFileA(p); } return ok; }
static const Addon g_addon = {ADDON_ABI, "Stage, for developers", frame, stop};
SWLPAD_ADDON {
    H = host; if (host->abi != ADDON_ABI || !(S = host->stage(host, 1))) return 0; g_end = CreateEventA(0, TRUE, FALSE, 0); g_thread = CreateThread(0, 0, run, 0, 0, 0); return g_thread ? &g_addon : 0;
}
