#include <windows.h>
#include <d3d11.h>
#include <dxgi.h>
#include <stdio.h>
#include <stdlib.h>
extern "C" __declspec(dllimport) DWORD WINAPI ReportFault(void*, DWORD);
static int spaces, ws, moves;
static LRESULT CALLBACK wp(HWND h, UINT m, WPARAM w, LPARAM l) {
    if (m == WM_KEYDOWN && w == 'W') ws++; if (m == WM_KEYUP && w == 'W') printf("UP W\n"); if (m == WM_MOUSEMOVE) moves++;
    if (m == WM_KEYDOWN && w != 'W') printf("key %02X ext%d\n", (unsigned)w, (int)(l >> 24 & 1));
    if (m == WM_XBUTTONDOWN) printf("xbutton %d\n", HIWORD(w)); if (m == WM_MOUSEWHEEL) printf("wheel %d\n", (short)HIWORD(w));
    return DefWindowProcA(h, m, w, l); }
int main(int c, char**) {
    if (c > 5) ReportFault(0, 0);
    WNDCLASSA k = {}; k.lpfnWndProc = wp; k.lpszClassName = "fg"; RegisterClassA(&k);
    HWND h = CreateWindowA("fg", "swlpad test", WS_OVERLAPPEDWINDOW | WS_VISIBLE, 50, 50, 640, 360, 0, 0, 0, 0);
    SetForegroundWindow(h); SetFocus(h); SetCursorPos(200, 200);
    IDXGIFactory* f; CreateDXGIFactory(__uuidof(IDXGIFactory), (void**)&f);
    ID3D11Device* d; ID3D11DeviceContext* x; HRESULT r = D3D11CreateDevice(0, D3D_DRIVER_TYPE_HARDWARE, 0, 0, 0, 0, D3D11_SDK_VERSION, &d, 0, &x);
    printf("device %08lx\n", r); if (FAILED(r)) return 1;
    DXGI_SWAP_CHAIN_DESC s = {}; s.BufferDesc.Width = 640; s.BufferDesc.Height = 360; s.BufferDesc.Format = DXGI_FORMAT_R8G8B8A8_UNORM;
    s.SampleDesc.Count = 1; s.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT; s.BufferCount = 1; s.OutputWindow = h; s.Windowed = TRUE;
    IDXGISwapChain* sc; r = f->CreateSwapChain(d, &s, &sc); printf("swapchain %08lx\n", r);
    ID3D11Texture2D *bb, *st; sc->GetBuffer(0, __uuidof(ID3D11Texture2D), (void**)&bb); D3D11_TEXTURE2D_DESC td; bb->GetDesc(&td);
    td.Usage = D3D11_USAGE_STAGING; td.BindFlags = 0; td.MiscFlags = 0; td.CPUAccessFlags = D3D11_CPU_ACCESS_READ; d->CreateTexture2D(&td, 0, &st);
    ID3D11RenderTargetView* v; d->CreateRenderTargetView(bb, 0, &v); int async = 0, kbs = 0, ks = 0, frames = 0;
    HCURSOR arrow = LoadCursorA(0, (LPCSTR)IDC_ARROW);
    for (DWORD t = GetTickCount(); GetTickCount() - t < (DWORD)(getenv("FAKE_MS") ? atoi(getenv("FAKE_MS")) : 5000); frames++) {
        SetCursor(arrow); MSG m; while (PeekMessageA(&m, 0, 0, 0, PM_REMOVE)) { TranslateMessage(&m); DispatchMessageA(&m); }
        if (GetAsyncKeyState('W') & 0x8000) async++;
        BYTE kb[256]; GetKeyboardState(kb); if (kb['W'] & 0x80) kbs++; if (GetKeyState('W') & 0x8000) ks++;
        float g[4] = {.4f, .4f, .4f, 1}; x->ClearRenderTargetView(v, g); sc->Present(1, 0);
    }
    x->CopyResource(st, bb); D3D11_MAPPED_SUBRESOURCE m; x->Map(st, 0, D3D11_MAP_READ, 0, &m);
    FILE* o = fopen("frame.ppm", "wb"); fprintf(o, "P6 640 360 255\n");
    for (int y = 0; y < 360; y++) for (int i = 0; i < 640; i++) fwrite((BYTE*)m.pData + y * m.RowPitch + i * 4, 1, 3, o); fclose(o);
    CURSORINFO ci = {}; ci.cbSize = sizeof ci; GetCursorInfo(&ci); POINT q; GetCursorPos(&q); ScreenToClient(h, &q); printf("pointer client %ld,%ld real %s counted %d\n", q.x, q.y, ci.hCursor ? "visible" : "blank", (int)(ci.flags & CURSOR_SHOWING));
    POINT p; GetCursorPos(&p);
    printf("frames %d | space downs %d | W downs %d | W async/kbd/key frames %d/%d/%d | mouse moves %d | cursor %ld,%ld | foreground %d\n", frames, spaces, ws, async, kbs, ks, moves, p.x, p.y, GetForegroundWindow() == h);
}
