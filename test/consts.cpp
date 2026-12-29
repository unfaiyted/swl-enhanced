// The switch "consts" on a real Direct3D 11 (DXVK, as the game gets it): the same frames with and without it must give the same picture, and how long both take on this thread. Runs under test/consts.sh.
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <vector>
#include <algorithm>
#include <d3dcompiler.h>
#include "../addons/perf/tweaks.h"
static int g_bad; static void ck(const char* n, bool ok) { printf("%s %s\n", ok ? "ok  " : "FAIL", n); g_bad |= !ok; }
typedef ID3D11Buffer Buf; typedef ID3D11DeviceContext Ctx; static ID3D11Device* d; static Ctx* c; enum { W = 256, H = 256, POOL = 12, OBJ = 1500 };
static const char SRC[] = "cbuffer A : register(b0) { float4 at; float4 a[31]; }; cbuffer B : register(b2) { float4 scale; float4 b[63]; }; struct V { float4 p : SV_Position; float4 c : C; };"
    "V vs(uint i : SV_VertexID) { V o; float2 q = float2(i >> 1, i & 1); o.p = float4((at.xy + q * scale.xy) * 2 - 1, .5, 1); o.c = a[7] + b[60] * .25; return o; }"
    "cbuffer P : register(b1) { float4 tint; float4 t[20]; }; float4 ps(V i) : SV_Target { return i.c * tint + t[19] * .125; }";
struct Pool { Buf* b; int size; }; static Pool g_pool[POOL]; static Buf *g_still, *g_plainOne; static ID3D11Texture2D *g_tex, *g_read; static ID3D11RenderTargetView* g_rt; static ID3D11VertexShader* vs; static ID3D11PixelShader* ps;
static unsigned g_seed; static unsigned rnd() { g_seed = g_seed * 1103515245 + 12345; return g_seed >> 8; } static float f01() { return (rnd() & 0xFFFF) / 65536.f; }
static void renew(Pool& p) { D3D11_BUFFER_DESC b = {(UINT)p.size, D3D11_USAGE_DYNAMIC, D3D11_BIND_CONSTANT_BUFFER, D3D11_CPU_ACCESS_WRITE, 0, 0}; p.b->Release(); d->CreateBuffer(&b, 0, &p.b); }
static void write(Pool& p, const float* v, int n) { D3D11_MAPPED_SUBRESOURCE m; if (c->Map(p.b, 0, D3D11_MAP_WRITE_DISCARD, 0, &m) < 0) { ck("a write", false); return; } memcpy(m.pData, v, n * 4); c->Unmap(p.b, 0); }
static double ms() { LARGE_INTEGER t, f; QueryPerformanceCounter(&t); QueryPerformanceFrequency(&f); return t.QuadPart * 1e3 / f.QuadPart; }
static ID3D11DeviceContext1* c1; static ID3DDeviceContextState* own; static bool g_odd, g_quick, g_busy; static unsigned g_mem[1 << 20], g_sum; // odd: the unusual things too
static void scene(int n) { // like the client: for each thing a free buffer of the pool is written and bound
    g_seed = 77 + n; float v[256]; float black[4] = {0, 0, 0, 1}; c->OMSetRenderTargets(1, &g_rt, 0); D3D11_VIEWPORT vp = {0, 0, W, H, 0, 1}; c->RSSetViewports(1, &vp); c->ClearRenderTargetView(g_rt, black); c->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLESTRIP);
    if (n == 0) { for (auto& x : v) x = .5f; v[0] = v[1] = .05f; write(g_pool[10], v, 256); } c->VSSetConstantBuffers(2, 1, &g_pool[10].b); // written once, bound for ever
    for (auto& x : v) x = f01(); for (int i = 0; i < 10; i++) write(g_pool[i], v, g_pool[i].size / 4); c->VSSetConstantBuffers(0, 1, &g_pool[0].b); c->PSSetConstantBuffers(1, 1, &g_pool[5].b); // nothing left over from the frame before
    if (g_quick) { for (auto& x : v) x = f01(); for (int i = 0; i < OBJ; i++) { v[0] = i / (float)OBJ; Pool &a = g_pool[i % 3], &p = g_pool[5 + i % 2]; write(a, v, 128); c->VSSetConstantBuffers(0, 1, &a.b); write(p, v, 84); c->PSSetConstantBuffers(1, 1, &p.b); c->Draw(4, 0); if (g_busy) for (int k = 0; k < 400; k++) g_sum += g_mem[(i * 400 + k) * 16 % (1 << 20)]++; } return; } // only to measure: two writes for each draw
    for (int i = 0; i < OBJ; i++) {
        Pool& a = g_pool[rnd() % 5]; if (rnd() % 8) { for (int k = 0; k < 128; k++) v[k] = f01(); } write(a, v, 128); c->VSSetConstantBuffers(0, 1, &a.b);
        if (rnd() % 2) { Pool& p = g_pool[5 + rnd() % 5]; for (int k = 0; k < 84; k++) v[k] = f01(); if (rnd() % 2) { write(p, v, 84); c->PSSetConstantBuffers(1, 1, &p.b); } else { c->PSSetConstantBuffers(1, 1, &p.b); write(p, v, 84); } } // before or after it is bound
        if (g_odd) switch (rnd() % 40) {
            case 5: { Pool& p = g_pool[rnd() % 5]; if (&p == &a) break; renew(p); for (auto& x : v) x = f01(); write(p, v, 128); c->VSSetConstantBuffers(0, 1, &p.b); break; } // a new buffer, perhaps at an old address
            case 7: { D3D11_MAPPED_SUBRESOURCE m; if (c->Map(a.b, 0, D3D11_MAP_WRITE_NO_OVERWRITE, 0, &m) >= 0) { ((float*)m.pData)[28] = 1; c->Unmap(a.b, 0); } break; } // adds to what is there
            case 6: c->ClearState(); c->OMSetRenderTargets(1, &g_rt, 0); c->RSSetViewports(1, &vp); c->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLESTRIP); c->VSSetShader(vs, 0, 0); c->PSSetShader(ps, 0, 0); c->VSSetConstantBuffers(0, 1, &a.b); c->VSSetConstantBuffers(2, 1, &g_pool[10].b); break;
            case 0: { Buf* b[3] = {a.b, 0, g_plainOne}; c->VSSetConstantBuffers(0, 3, b); break; }
            case 1: { Buf* b[14] = {}; c->VSGetConstantBuffers(0, 14, b); bool ok = b[0] == a.b; for (auto x : b) if (x) x->Release(); if (!ok) ck("asking names the client's buffer", false); break; }
            case 2: { ID3DDeviceContextState* was = 0; c1->SwapDeviceContextState(own, &was); Buf* none = g_plainOne; c->VSSetConstantBuffers(0, 1, &none); if (rnd() % 2) { for (auto& x : v) x = f01(); write(a, v, 128); } c1->SwapDeviceContextState(was, 0); was->Release(); break; } // somebody else draws in between, as our own pointer does
            case 3: { D3D11_BOX x = {0, 0, 0, 64, 1, 1}; c->CopySubresourceRegion(g_still, 0, 0, 0, 0, a.b, 0, &x); break; }
            case 4: { Buf* b[14]; c->VSGetConstantBuffers(0, 14, b); Buf* p[14]; c->PSGetConstantBuffers(0, 14, p); Buf* no[14] = {}; c->VSSetConstantBuffers(0, 14, no); c->PSSetConstantBuffers(0, 14, no); c->VSSetConstantBuffers(0, 14, b); c->PSSetConstantBuffers(0, 14, p); for (auto x : b) if (x) x->Release(); for (auto x : p) if (x) x->Release(); break; }
        }
        c->Draw(4, 0);
    }
}
static std::vector<unsigned> picture() { c->CopyResource(g_read, g_tex); D3D11_MAPPED_SUBRESOURCE m; std::vector<unsigned> o; if (c->Map(g_read, 0, D3D11_MAP_READ, 0, &m) < 0) return o; for (int y = 0; y < H; y++) o.insert(o.end(), (unsigned*)((char*)m.pData + y * m.RowPitch), (unsigned*)((char*)m.pData + y * m.RowPitch) + W); c->Unmap(g_read, 0); return o; }
int main() {
    setvbuf(stdout, 0, _IONBF, 0); D3D_FEATURE_LEVEL fl = D3D_FEATURE_LEVEL_11_0, got; if (HRESULT r = D3D11CreateDevice(0, D3D_DRIVER_TYPE_HARDWARE, 0, 0, &fl, 1, D3D11_SDK_VERSION, &d, &got, &c); r < 0) { printf("FAIL no device %08lx\n", r); return 1; }
    c->QueryInterface(__uuidof(ID3D11DeviceContext1), (void**)&c1); ID3D11Device1* d1; d->QueryInterface(__uuidof(ID3D11Device1), (void**)&d1); d1->CreateDeviceContextState(0, &fl, 1, D3D11_SDK_VERSION, __uuidof(ID3D11Device1), 0, &own);
    ID3DBlob *vb = 0, *pb = 0, *e = 0; if (D3DCompile(SRC, sizeof SRC - 1, 0, 0, 0, "vs", "vs_5_0", 0, 0, &vb, &e) < 0 || D3DCompile(SRC, sizeof SRC - 1, 0, 0, 0, "ps", "ps_5_0", 0, 0, &pb, &e) < 0) { printf("FAIL shader: %s\n", e ? (char*)e->GetBufferPointer() : "?"); return 1; }
    d->CreateVertexShader(vb->GetBufferPointer(), vb->GetBufferSize(), 0, &vs); d->CreatePixelShader(pb->GetBufferPointer(), pb->GetBufferSize(), 0, &ps); c->VSSetShader(vs, 0, 0); c->PSSetShader(ps, 0, 0);
    D3D11_TEXTURE2D_DESC t = {W, H, 1, 1, DXGI_FORMAT_R8G8B8A8_UNORM, {1, 0}, D3D11_USAGE_DEFAULT, D3D11_BIND_RENDER_TARGET, 0, 0}; d->CreateTexture2D(&t, 0, &g_tex); d->CreateRenderTargetView(g_tex, 0, &g_rt); t.Usage = D3D11_USAGE_STAGING; t.BindFlags = 0; t.CPUAccessFlags = D3D11_CPU_ACCESS_READ; d->CreateTexture2D(&t, 0, &g_read);
    for (int i = 0; i < POOL; i++) { g_pool[i].size = i < 5 ? 512 : i < 10 ? 336 : 1024; D3D11_BUFFER_DESC b = {(UINT)g_pool[i].size, D3D11_USAGE_DYNAMIC, D3D11_BIND_CONSTANT_BUFFER, D3D11_CPU_ACCESS_WRITE, 0, 0}; d->CreateBuffer(&b, 0, &g_pool[i].b); }
    { D3D11_BUFFER_DESC b = {1024, D3D11_USAGE_DEFAULT, D3D11_BIND_CONSTANT_BUFFER, 0, 0, 0}; d->CreateBuffer(&b, 0, &g_still); d->CreateBuffer(&b, 0, &g_plainOne); }
    using namespace tweak; static Ctx* place = c; consts::g_ctx = &place; g_render = GetCurrentThreadId(); auto off = [] { HANDLE h = CreateThread(0, 0, [](void*) WINAPI -> DWORD { return consts::set(false); }, 0, 0, 0); Buf* b = 0; while (WaitForSingleObject(h, 0) == WAIT_TIMEOUT) { c->VSGetConstantBuffers(13, 1, &b); if (b) b->Release(); Sleep(1); } DWORD r = 0; GetExitCodeThread(h, &r); CloseHandle(h); return r != 0; }; // asked for by the addon's thread, done by this one
    void* vt[132]; memcpy(vt, *(void**)c, sizeof vt); auto back = [&] { return !memcmp(vt, *(void**)c, sizeof vt); }; char s[200];
    for (int odd = 0; odd < 2; odd++) { g_odd = odd; std::vector<std::vector<unsigned>> a; for (int n = 0; n < 12; n++) { scene(n); a.push_back(picture()); } unsigned lit = 0; for (unsigned p : a[3]) lit += (p & 0xFFFFFF) != 0;
        int diff = 0; ck("on", consts::set(true)); for (int n = 0; n < 12; n++) { scene(n); if (picture() != a[n]) diff++; } consts::tell(s, sizeof s); printf("     %s; %u of %d points drawn\n", s, lit, W * H); ck(odd ? "the same pictures, with unusual things in between" : "the same pictures", !diff && lit > W * H / 10 && a[2] != a[3]); if (diff) printf("     %d of 12 differ\n", diff);
        ck("off: everything back", off() && back()); diff = 0; for (int n = 1; n < 4; n++) { scene(n); diff += picture() != a[n]; } ck("the same pictures afterwards", !diff);
        // on and off in the middle of frames
        static volatile bool stop; stop = false; static int turns; turns = 0; HANDLE h = CreateThread(0, 0, [](void*) WINAPI -> DWORD { while (!stop) { if (!consts::set(true)) return 1; Sleep(rand() % 30); if (!consts::set(false)) return 2; turns++; } return 0; }, 0, 0, 0); diff = 0; int n = 0; for (; turns < 25 && n < 6000 && WaitForSingleObject(h, 0) == WAIT_TIMEOUT; n++) { int k = 1 + n % 11; scene(k); diff += picture() != a[k]; } stop = true; while (WaitForSingleObject(h, 0) == WAIT_TIMEOUT) { scene(1); c->Flush(); } DWORD r = 9; GetExitCodeThread(h, &r); printf("     %d times on and off in %d frames, %d differ\n", turns, n, diff); ck("on and off in the middle of frames", !r && !diff && turns >= 25 && back()); }
    { ID3D11Device* d2 = 0; Ctx* c2 = 0; D3D11CreateDevice(0, D3D_DRIVER_TYPE_HARDWARE, 0, 0, &fl, 1, D3D11_SDK_VERSION, &d2, &got, &c2); ck("on", consts::set(true)); scene(1); place = c2; Buf* b = 0; c2->VSGetConstantBuffers(0, 1, &b); c2->VSSetConstantBuffers(0, 1, &b); consts::tell(s, sizeof s); printf("     %s\n", s); ck("another device: it lets go", consts::g_state == consts::LOST && !consts::g_ones); ck("off after that", consts::set(false) && back()); place = c; c2->Release(); d2->Release(); }
    ck("nothing is held on to", [&] { for (auto& p : g_pool) { p.b->AddRef(); if (p.b->Release() != 1) return false; } return true; }());
    // time on this thread, in turns
    g_odd = false; g_quick = true; for (int busy = 0; busy < 2; busy++) { g_busy = busy; std::vector<double> t[2]; for (int r = 0; r < 16; r++) { int on = (r + 1) / 2 % 2; if (on && !consts::set(true)) ck("on", false); for (int n = 0; n < 80; n++) { double a = ms(); scene(1 + n % 11); if (n >= 20) t[on].push_back(ms() - a); c->Flush(); Sleep(2); } if (on) off(); }
        for (auto& x : t) std::sort(x.begin(), x.end()); auto mid = [&](int k) { return t[k][t[k].size() / 2]; }; printf("     %s: %d things a frame, two writes each, ms a frame (median): %.3f without, %.3f with, %.0f ns less a write\n", busy ? "other work in between, as in the client" : "nothing else to do", OBJ, mid(0), mid(1), (mid(0) - mid(1)) * 1e6 / (2 * OBJ)); }
    puts(g_bad ? "FAIL consts" : "PASS consts"); return g_bad;
}
