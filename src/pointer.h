// Our mouse pointer: the image (the game's cursor, or an arrow of our own) and one alpha blended quad.
#pragma once
#include <windows.h>
#include <d3d11_1.h>
#include <math.h>
#include <string.h>
#include <vector>
namespace ptr {

// ---------- image ----------
struct Image { int w = 0, h = 0, hx = 0, hy = 0; std::vector<BYTE> px; }; // RGBA, alpha not multiplied in; hx,hy = hotspot
static bool bits(HBITMAP b, int w, int h, std::vector<BYTE>& out) {
    BITMAPINFO i = {}; i.bmiHeader.biSize = sizeof i.bmiHeader; i.bmiHeader.biWidth = w; i.bmiHeader.biHeight = -h; i.bmiHeader.biPlanes = 1; i.bmiHeader.biBitCount = 32;
    out.assign(w * h * 4, 0); HDC dc = GetDC(0); int n = GetDIBits(dc, b, 0, h, out.data(), &i, DIB_RGB_COLORS); ReleaseDC(0, dc); return n == h;
}
static bool readCursor(HCURSOR c, Image& o) {
    ICONINFO ii = {}; if (!c || !GetIconInfo(c, &ii)) return false;
    BITMAP bm = {}; bool colour = ii.hbmColor != 0, ok = GetObjectA(colour ? ii.hbmColor : ii.hbmMask, sizeof bm, &bm) != 0;
    int w = bm.bmWidth, h = colour ? bm.bmHeight : bm.bmHeight / 2; std::vector<BYTE> col, mask; // without colour the mask holds two pictures: AND above XOR
    ok = ok && w > 0 && h > 0 && w <= 256 && h <= 256 && (!colour || bits(ii.hbmColor, w, h, col)); bool alpha = false;
    if (ok) for (size_t i = 3; i < col.size(); i += 4) alpha |= col[i] != 0;
    if (ok && !alpha) ok = bits(ii.hbmMask, w, colour ? h : h * 2, mask);
    if (ii.hbmColor) DeleteObject(ii.hbmColor); if (ii.hbmMask) DeleteObject(ii.hbmMask);
    if (!ok) return false;
    o.w = w; o.h = h; o.hx = (int)ii.xHotspot; o.hy = (int)ii.yHotspot; o.px.assign(w * h * 4, 0); std::vector<char> inv(w * h); bool seen = false;
    const BYTE* xr = colour ? col.data() : mask.data() + w * h * 4;
    for (int i = 0; i < w * h; i++) { BYTE* p = &o.px[i * 4]; const BYTE* s = alpha ? &col[i * 4] : xr + i * 4; p[0] = s[2]; p[1] = s[1]; p[2] = s[0];
        if (alpha) p[3] = s[3]; else { bool clear = mask[i * 4] != 0, ink = s[0] | s[1] | s[2]; p[3] = clear && !ink ? 0 : 255; inv[i] = clear && ink; }
        seen |= p[3] != 0; }
    // "invert the screen" pixels cannot be blended: white with a dark edge shows on anything too
    for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) { BYTE* p = &o.px[(y * w + x) * 4]; if (inv[y * w + x]) { p[0] = p[1] = p[2] = 255; continue; } if (p[3]) continue;
        for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++) { int X = x + dx, Y = y + dy; if (X >= 0 && Y >= 0 && X < w && Y < h && inv[Y * w + X]) p[3] = 200; } }
    return seen;
}
// Resized here, once, so that the GPU copies texels one to one and the result is as sharp as it can be (Catmull-Rom, one clear pixel around).
static void scale(Image& m, float k) {
    if (k == 1) return;
    int pad = (int)ceilf(k), W = (int)ceilf(m.w * k) + 2 * pad, H = (int)ceilf(m.h * k) + 2 * pad; Image o; o.w = W; o.h = H; o.px.assign(W * H * 4, 0);
    o.hx = pad + (int)((m.hx + .5f) * k); o.hy = pad + (int)((m.hy + .5f) * k);
    auto cubic = [](float t) { t = fabsf(t); return t < 1 ? (1.5f * t - 2.5f) * t * t + 1 : t < 2 ? ((-.5f * t + 2.5f) * t - 4) * t + 2 : 0; };
    std::vector<float> row(W * m.h * 4); // colour is multiplied by alpha while filtering, or clear pixels would bleed in
    for (int y = 0; y < m.h; y++) for (int x = 0; x < W; x++) { float s = (x - pad + .5f) / k - .5f; int b = (int)floorf(s) - 1; float* q = &row[(y * W + x) * 4];
        for (int i = b; i < b + 4; i++) if (i >= 0 && i < m.w) { const BYTE* p = &m.px[(y * m.w + i) * 4]; float g = cubic(s - i); for (int c = 0; c < 3; c++) q[c] += g * p[c] * p[3] / 255.f; q[3] += g * p[3]; } }
    for (int y = 0; y < H; y++) { float s = (y - pad + .5f) / k - .5f; int b = (int)floorf(s) - 1;
        for (int x = 0; x < W; x++) { float v[4] = {}; for (int i = b; i < b + 4; i++) if (i >= 0 && i < m.h) { float g = cubic(s - i); for (int c = 0; c < 4; c++) v[c] += g * row[(i * W + x) * 4 + c]; }
            float a = v[3] > 255 ? 255 : v[3]; if (a < .5f) continue; BYTE* p = &o.px[(y * W + x) * 4]; p[3] = (BYTE)(a + .5f);
            for (int c = 0; c < 3; c++) { float u = v[c] * 255 / a; p[c] = (BYTE)(u < 0 ? 0 : u > 255 ? 255 : u + .5f); } } }
    m = std::move(o);
}
// White arrow, dark edge, soft shadow; from the distance to the outline, so it is smooth at any size.
static void arrow(Image& o, float k) {
    static const float P[][2] = {{0,0},{0,17.2f},{4,13.5f},{6.9f,20},{9.7f,18.8f},{6.8f,12.4f},{12.2f,12.2f}}; const int N = sizeof P / sizeof *P; k *= 1.15f;
    const float edge = 1.25f; o.w = (int)ceilf(17 * k); o.h = (int)ceilf(25 * k); o.hx = o.hy = 0; o.px.assign(o.w * o.h * 4, 0);
    auto dist = [&](float x, float y) { float d = 1e9f, s = 1; for (int i = 0, j = N - 1; i < N; j = i++) { float ex = P[j][0] - P[i][0], ey = P[j][1] - P[i][1], wx = x - P[i][0], wy = y - P[i][1];
        float t = (wx * ex + wy * ey) / (ex * ex + ey * ey); t = t < 0 ? 0 : t > 1 ? 1 : t; float bx = wx - ex * t, by = wy - ey * t; d = fminf(d, bx * bx + by * by);
        bool a = y >= P[i][1], b = y < P[j][1], c = ex * wy > ey * wx; if ((a && b && c) || (!a && !b && !c)) s = -s; } return s * sqrtf(d); };
    auto sat = [](float v) { return v < 0 ? 0.f : v > 1 ? 1.f : v; };
    for (int y = 0; y < o.h; y++) for (int x = 0; x < o.w; x++) { float u = (x + .5f) / k - edge * .8f, v = (y + .5f) / k - edge * .8f, d = dist(u, v) * k;
        float in = sat(.5f - d), all = sat(.5f - d + edge * k), sh = .35f * sat(1 - dist(u - .8f, v - 1.4f) / 3), a = all + (1 - all) * sh; BYTE* p = &o.px[(y * o.w + x) * 4];
        for (int c = 0; c < 3; c++) p[c] = a > 0 ? (BYTE)((in * 250 + (all - in) * 16) / a + .5f) : 0; p[3] = (BYTE)(a * 255 + .5f); }
}

// ---------- drawing ----------
/* Compiled with d3dcompiler_43 (vs_4_0 / ps_4_0, stripped), so that no compiler is needed at run time. The viewport is the pointer's rectangle.
   Texture2D t : register(t0);
   void vs(uint i : SV_VertexID, out float4 p : SV_Position, out float2 uv : UV) { uv = float2(i & 1, i >> 1); p = float4(uv.x * 2 - 1, 1 - uv.y * 2, 0, 1); }
   float4 ps(float4 p : SV_Position, float2 uv : UV) : SV_Target { float w, h; t.GetDimensions(w, h); return t.Load(int3(uv * float2(w, h), 0)); } */
static const DWORD PTR_VS[] = {
    0x43425844,0x38d6962d,0x58d807c8,0x9a928a4c,0xa3b9a378,0x1,0x1d8,0x3,0x2c,0x60,0xb0,0x4e475349,0x2c,0x1,0x8,0x20,
    0x0,0x6,0x1,0x0,0x101,0x565f5653,0x65747265,0x444978,0x4e47534f,0x48,0x2,0x8,0x38,0x0,0x1,0x3,
    0x0,0xf,0x44,0x0,0x0,0x3,0x1,0xc03,0x505f5653,0x7469736f,0x6e6f69,0xab005655,0x52444853,0x120,0x10040,0x48,
    0x4000060,0x101012,0x0,0x6,0x4000067,0x1020f2,0x0,0x1,0x3000065,0x102032,0x1,0x2000068,0x1,0x7000001,0x100012,0x0,
    0x10100a,0x0,0x4001,0x1,0x5000056,0x100012,0x0,0x10000a,0x0,0x9000032,0x102012,0x0,0x10000a,0x0,0x4001,0x40000000,
    0x4001,0xbf800000,0x7000055,0x100042,0x0,0x10100a,0x0,0x4001,0x1,0x5000056,0x100022,0x0,0x10002a,0x0,0xa000032,0x102022,
    0x0,0x8010001a,0x41,0x0,0x4001,0x40000000,0x4001,0x3f800000,0x5000036,0x102032,0x1,0x100046,0x0,0x8000036,0x1020c2,0x0,
    0x4002,0x0,0x0,0x0,0x3f800000,0x100003e};
static const DWORD PTR_PS[] = {
    0x43425844,0xb43fd46e,0x3519b2b2,0xfc6af7f2,0xd5caf505,0x1,0x17c,0x3,0x2c,0x7c,0xb0,0x4e475349,0x48,0x2,0x8,0x38,
    0x0,0x1,0x3,0x0,0xf,0x44,0x0,0x0,0x3,0x1,0x303,0x505f5653,0x7469736f,0x6e6f69,0xab005655,0x4e47534f,
    0x2c,0x1,0x8,0x20,0x0,0x0,0x3,0x0,0xf,0x545f5653,0x65677261,0xabab0074,0x52444853,0xc4,0x40,0x31,
    0x4001858,0x107000,0x0,0x5555,0x3001062,0x101032,0x1,0x3000065,0x1020f2,0x0,0x2000068,0x1,0x700003d,0x1000f2,0x0,0x4001,
    0x0,0x107e46,0x0,0x7000038,0x100032,0x0,0x100046,0x0,0x101046,0x1,0x500001b,0x100032,0x0,0x100046,0x0,0x8000036,
    0x1000c2,0x0,0x4002,0x0,0x0,0x0,0x0,0x700002d,0x1020f2,0x0,0x100e46,0x0,0x107e46,0x0,0x100003e};

template <class T> static void drop(T*& p) { if (p) p->Release(); p = 0; }
inline bool isLinear(DXGI_FORMAT f) { return f == DXGI_FORMAT_R8G8B8A8_UNORM_SRGB || f == DXGI_FORMAT_B8G8R8A8_UNORM_SRGB || f == DXGI_FORMAT_B8G8R8X8_UNORM_SRGB || f == DXGI_FORMAT_R16G16B16A16_FLOAT; }
inline float unit(UINT height) { float k = height / 900.f; return k < 1 ? 1 : k > 4 ? 4 : k; } // cursors are drawn for screens of about this height
inline HRESULT texture(ID3D11Device* dev, const Image& img, bool linear, ID3D11ShaderResourceView** out) {
    // on an sRGB (or float) target the GPU blends linear light, so there the texture is marked sRGB and comes out right as well
    D3D11_TEXTURE2D_DESC d = {}; d.Width = img.w; d.Height = img.h; d.MipLevels = d.ArraySize = d.SampleDesc.Count = 1; d.Format = linear ? DXGI_FORMAT_R8G8B8A8_UNORM_SRGB : DXGI_FORMAT_R8G8B8A8_UNORM;
    d.Usage = D3D11_USAGE_IMMUTABLE; d.BindFlags = D3D11_BIND_SHADER_RESOURCE; D3D11_SUBRESOURCE_DATA s = {img.px.data(), (UINT)img.w * 4, 0};
    ID3D11Texture2D* t = 0; HRESULT r = dev->CreateTexture2D(&d, &s, &t); if (SUCCEEDED(r)) { r = dev->CreateShaderResourceView(t, 0, out); t->Release(); } return r;
}
struct Painter {
    ID3D11Device* dev = 0; // only compared; the objects below keep it alive
    ID3D11VertexShader* vs = 0; ID3D11PixelShader* ps = 0; ID3D11BlendState* blend = 0; ID3DDeviceContextState* state = 0; ID3D11ShaderResourceView* tex = 0;
    HRESULT err = S_OK; HCURSOR cur = 0; float k = 0; bool linear = false, own = false; Image img;

    void release() { drop(vs); drop(ps); drop(blend); drop(state); drop(tex); dev = 0; }
    HRESULT open(ID3D11Device* d) {
        release(); dev = d; ID3D11Device1* d1 = 0; HRESULT r = d->QueryInterface(__uuidof(ID3D11Device1), (void**)&d1); if (FAILED(r)) return r;
        D3D_FEATURE_LEVEL fl = d->GetFeatureLevel(); UINT f = d->GetCreationFlags() & D3D11_CREATE_DEVICE_SINGLETHREADED ? D3D11_1_CREATE_DEVICE_CONTEXT_STATE_SINGLETHREADED : 0;
        r = d1->CreateDeviceContextState(f, &fl, 1, D3D11_SDK_VERSION, __uuidof(ID3D11Device1), 0, &state); d1->Release();
        if (SUCCEEDED(r)) r = d->CreateVertexShader(PTR_VS, sizeof PTR_VS, 0, &vs);
        if (SUCCEEDED(r)) r = d->CreatePixelShader(PTR_PS, sizeof PTR_PS, 0, &ps);
        D3D11_BLEND_DESC b = {}; auto& t = b.RenderTarget[0]; t.BlendEnable = TRUE; t.SrcBlend = D3D11_BLEND_SRC_ALPHA; t.DestBlend = D3D11_BLEND_INV_SRC_ALPHA; t.BlendOp = t.BlendOpAlpha = D3D11_BLEND_OP_ADD;
        t.SrcBlendAlpha = D3D11_BLEND_ZERO; t.DestBlendAlpha = D3D11_BLEND_ONE; t.RenderTargetWriteMask = 7; // the frame's own alpha stays
        if (SUCCEEDED(r)) r = d->CreateBlendState(&b, &blend); return r;
    }
    bool ready(ID3D11Device* d) { if (d != dev) { err = open(d); cur = 0; k = 0; } return SUCCEEDED(err); }
    HRESULT upload() {
        drop(tex); own = !readCursor(cur, img); if (own) arrow(img, k); else scale(img, k);
        return texture(dev, img, linear, &tex);
    }
    // Draws with a whole pipeline of our own swapped in, so nothing the game has set is touched. False = use the simple arrow.
    bool draw(ID3D11Device* d, ID3D11DeviceContext1* c, ID3D11RenderTargetView* rtv, DXGI_FORMAT fmt, HCURSOR want, float scale, int x, int y) {
        if (!ready(d)) return false; bool lin = isLinear(fmt);
        if (!want) want = cur; // between two cursors: keep the last picture
        if (!tex || want != cur || scale != k || lin != linear) { cur = want; k = scale; linear = lin; if (FAILED(err = upload())) return false; }
        return quad(c, rtv, tex, (float)(x - img.hx), (float)(y - img.hy), (float)img.w, (float)img.h);
    }
    bool quad(ID3D11DeviceContext1* c, ID3D11RenderTargetView* rtv, ID3D11ShaderResourceView* what, float x, float y, float w, float h) {
        ID3DDeviceContextState* game = 0; c->SwapDeviceContextState(state, &game); if (!game) return false;
        D3D11_VIEWPORT v = {x, y, w, h, 0, 1};
        c->VSSetShader(vs, 0, 0); c->PSSetShader(ps, 0, 0); c->PSSetShaderResources(0, 1, &what); c->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLESTRIP);
        c->OMSetBlendState(blend, 0, ~0u); c->RSSetViewports(1, &v); c->OMSetRenderTargets(1, &rtv, 0); c->Draw(4, 0);
        c->OMSetRenderTargets(0, 0, 0); // or our state would keep the back buffer alive and the game could not resize it
        c->SwapDeviceContextState(game, 0); game->Release(); return true;
    }
};
}
