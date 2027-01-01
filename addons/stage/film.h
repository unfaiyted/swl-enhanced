// The director's camera, docs/showcase.md: hands copies of the game's own picture to tools/shoot, many times a second. The picture is taken before our card, the pointer and other addons are drawn, so none of them can be in a film, nor anything else of the desktop.
// The game's drawing thread only asks for a copy on the graphics card and never waits; a thread of ours carries it into a file in memory (/dev/shm), of which one place is mapped at a time, as the game is short of addresses. Nothing exists while no film is made.
// The file is made by tools/shoot: 64 KB with the numbers below, then the places. We write `head`, tools/shoot writes `tail`; if it cannot keep up, pictures are left out and counted.
#pragma once
#include <windows.h>
#include <d3d11.h>
namespace film {
enum { PLACES = 6, COPIES = 4, FIRST = 65536, OFF = 0, ON = 1, ENDS = 2 }; 
struct Head { UINT magic, width, height, kind, place; volatile UINT head, tail, lost; struct { UINT ms, no; } of[PLACES]; UINT at[PLACES]; }; // kind: see bytes() in addon.cpp. ms: since the film began. at: the pointer, see pointer() in addon.cpp; tools/shoot draws it in
enum { FREE, COPIED, MAPPED, CARRIED }; struct Copy { ID3D11Texture2D* t = 0; volatile LONG state = FREE; const BYTE* p = 0; UINT pitch = 0, ms = 0, at = 0; };
static Copy g_c[COPIES]; static UINT g_put, g_map, g_free, g_done; // each counts up: copies asked for, mapped, given back; carried away by our thread
static ID3D11Texture2D* g_flat; static ID3D11DeviceContext* g_x; static D3D11_TEXTURE2D_DESC g_d; static volatile LONG g_state; static LONGLONG g_from, g_next, g_hz; static int g_fps; static const char* volatile g_why = "";
static HANDLE g_file = INVALID_HANDLE_VALUE, g_section, g_wake, g_worker; static Head* g_head; static volatile LONG g_leave;
static UINT placeSize(UINT w, UINT h) { return (w * h * 4 + 65535) & ~65535u; } // where a view may begin
static DWORD WINAPI carry(void*) {
    while (WaitForSingleObject(g_wake, INFINITE) == WAIT_OBJECT_0 && !g_leave) while (g_c[g_done % COPIES].state == MAPPED) {
        Copy& c = g_c[g_done % COPIES]; Head& h = *g_head; UINT n = h.head;
        if (n - h.tail >= PLACES) h.lost = h.lost + 1;
        else if (BYTE* o = (BYTE*)MapViewOfFile(g_section, FILE_MAP_WRITE, 0, FIRST + (n % PLACES) * h.place, h.place)) {
            for (UINT y = 0; y < h.height; y++) memcpy(o + y * h.width * 4, c.p + y * c.pitch, h.width * 4); UnmapViewOfFile(o); h.of[n % PLACES].ms = c.ms; h.of[n % PLACES].no = n; h.at[n % PLACES] = c.at; MemoryBarrier(); h.head = n + 1;
        } else h.lost = h.lost + 1;
        g_done++; MemoryBarrier(); c.state = CARRIED;
    }
    return 0;
}
static void fail(const char* s) { g_why = s; InterlockedCompareExchange(&g_state, ENDS, ON); }
static void close();
// ---- on our thread ----
static bool begin(int fps, unsigned id, UINT w, UINT h, const char** why) { // tools/shoot has made the file for a picture of this size, with its own number in the name
    auto no = [&](const char* s) { *why = s; if (g_head) UnmapViewOfFile(g_head); if (g_section) CloseHandle(g_section); if (g_file != INVALID_HANDLE_VALUE) CloseHandle(g_file); g_head = 0; g_section = 0; g_file = INVALID_HANDLE_VALUE; return false; };
    if (g_state != OFF) { *why = "a film is being made already"; return false; } if (g_worker) close(); if (fps < 10 || fps > 60) return no("10 to 60 pictures a second"); if (!w || !h) return no("the size of the picture is not known yet");
    char f[64]; snprintf(f, sizeof f, "Z:\\dev\\shm\\swlpad-film-%u", id); g_file = CreateFileA(f, GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ | FILE_SHARE_WRITE, 0, OPEN_EXISTING, 0, 0); if (g_file == INVALID_HANDLE_VALUE) return no("tools/shoot has made no place for the film"); LARGE_INTEGER size; UINT place = placeSize(w, h);
    if (!GetFileSizeEx(g_file, &size) || size.QuadPart < FIRST + (LONGLONG)PLACES * place) return no("the place for the film is too small"); if (!(g_section = CreateFileMappingA(g_file, 0, PAGE_READWRITE, 0, 0, 0)) || !(g_head = (Head*)MapViewOfFile(g_section, FILE_MAP_WRITE, 0, 0, sizeof(Head)))) return no("the place for the film cannot be used");
    memset((void*)g_head, 0, sizeof *g_head); g_head->width = w; g_head->height = h; g_head->place = place; g_put = g_map = g_free = g_done = 0; g_why = ""; g_leave = 0; g_fps = fps; LARGE_INTEGER hz, t; QueryPerformanceFrequency(&hz); QueryPerformanceCounter(&t); g_hz = hz.QuadPart; g_from = g_next = t.QuadPart;
    g_wake = CreateEventA(0, FALSE, FALSE, 0); g_worker = CreateThread(0, 0, carry, 0, 0, 0); if (!g_worker) { CloseHandle(g_wake); return no("no thread"); } g_head->magic = 0x4D4C4653; InterlockedExchange(&g_state, ON); return true;
}
static void close() { // the drawing thread has let go of everything
    if (!g_worker) return; g_leave = 1; SetEvent(g_wake); WaitForSingleObject(g_worker, INFINITE); CloseHandle(g_worker); CloseHandle(g_wake); g_worker = 0; UnmapViewOfFile(g_head); CloseHandle(g_section); CloseHandle(g_file); g_head = 0; g_section = 0; g_file = INVALID_HANDLE_VALUE;
}
static void release() { for (auto& c : g_c) { if (c.t && c.p && g_x) g_x->Unmap(c.t, 0); if (c.t) c.t->Release(); c = Copy(); } if (g_flat) g_flat->Release(); if (g_x) g_x->Release(); g_flat = 0; g_x = 0; }
static bool end(HANDLE quit) { // false: the game draws nothing, so nothing could be given back yet
    if (!g_worker) return true; InterlockedCompareExchange(&g_state, ENDS, ON); for (int i = 0; i < 200 && g_state != OFF; i++) if (WaitForSingleObject(quit, 10) == WAIT_OBJECT_0) break; if (g_state != OFF) return false; close(); return true;
}
static void leave() { if (!g_worker) return; bool drawn = g_state == OFF; close(); if (!drawn) release(); g_state = OFF; } // the addon goes away, nobody draws any more
// ---- on the game's drawing thread ----
static void frame(IDXGISwapChain* sc, bool ready, UINT at, int (*kindOf)(DXGI_FORMAT)) {
    LONG s = g_state; if (s == OFF) return;
    while (g_free != g_map && g_c[g_free % COPIES].state == CARRIED) { Copy& c = g_c[g_free % COPIES]; g_x->Unmap(c.t, 0); c.p = 0; c.state = FREE; g_free++; }
    while (g_map != g_put) { Copy& c = g_c[g_map % COPIES]; D3D11_MAPPED_SUBRESOURCE m; HRESULT r = g_x->Map(c.t, 0, D3D11_MAP_READ, D3D11_MAP_FLAG_DO_NOT_WAIT, &m); if (r == DXGI_ERROR_WAS_STILL_DRAWING) break; if (FAILED(r)) { fail("cannot read the picture"); g_put = g_map; break; } c.p = (const BYTE*)m.pData; c.pitch = m.RowPitch; MemoryBarrier(); c.state = MAPPED; g_map++; SetEvent(g_wake); }
    if (s == ENDS) { if (g_free == g_put) { release(); g_state = OFF; } return; }
    LARGE_INTEGER t; QueryPerformanceCounter(&t); if (!ready || t.QuadPart < g_next) return; const LONGLONG step = g_hz / g_fps; g_next += step; if (g_next < t.QuadPart) g_next = t.QuadPart - (t.QuadPart - g_from) % step + step; if (g_put - g_free >= COPIES) { g_head->lost = g_head->lost + 1; return; }
    ID3D11Texture2D* bb = 0; if (FAILED(sc->GetBuffer(0, __uuidof(ID3D11Texture2D), (void**)&bb))) return fail("no picture"); D3D11_TEXTURE2D_DESC d; bb->GetDesc(&d);
    if (!g_x) { ID3D11Device* dev = 0; bb->GetDevice(&dev); dev->GetImmediateContext(&g_x); g_d = d; bool ok = kindOf(d.Format) && d.Width == g_head->width && d.Height == g_head->height; g_head->kind = kindOf(d.Format); D3D11_TEXTURE2D_DESC q = d; q.SampleDesc = {1, 0}; q.MipLevels = q.ArraySize = 1; q.MiscFlags = 0; q.CPUAccessFlags = 0; q.Usage = D3D11_USAGE_DEFAULT; q.BindFlags = D3D11_BIND_RENDER_TARGET;
        if (ok && d.SampleDesc.Count > 1) ok = SUCCEEDED(dev->CreateTexture2D(&q, 0, &g_flat)); q.Usage = D3D11_USAGE_STAGING; q.BindFlags = 0; q.CPUAccessFlags = D3D11_CPU_ACCESS_READ; for (auto& c : g_c) ok = ok && SUCCEEDED(dev->CreateTexture2D(&q, 0, &c.t)); dev->Release(); if (!ok) { bb->Release(); return fail("no film of this kind of picture"); } }
    if (d.Width != g_d.Width || d.Height != g_d.Height || d.Format != g_d.Format) { bb->Release(); return fail("the game's picture has another size now"); }
    Copy& c = g_c[g_put % COPIES]; if (g_flat) g_x->ResolveSubresource(g_flat, 0, bb, 0, d.Format); g_x->CopyResource(c.t, g_flat ? g_flat : bb); bb->Release(); c.ms = (UINT)((t.QuadPart - g_from) * 1000 / g_hz); c.at = at; c.state = COPIED; g_put++;
}
}
