// Stage, a tool for developers: opens our screens, moves the marks in them and takes pictures for the README. Commands come from tools/stage through files in this folder. docs/stage.md
// do.txt   "<number> <command>", put there by renaming; a number that was there when we started is old
// done.txt the answer: "<number> ok|no", then one "key=value" a line
// The director, tools/shoot, uses the same two files and card.txt, and what the camera hands over: film.h, card.h, docs/showcase.md. While it is not there none of that runs.
// tools/dev runs our own chat commands through the same two files ("dev ...", docs/stage.md), and takes pictures of the game as it is, if the player has switched that on: Commands in the settings of this addon. What it may do is in the core, src/dev.h.
// The core decides what is allowed and ends it when the player touches anything. This file only takes pictures: of the game's own picture, so nothing else of the desktop can be in them.
#include <windows.h>
#define COBJMACROS
#include <d3d11.h>
#include <dxgi.h>
#include <stdio.h>
#include <string.h>
#include <algorithm>
#include <string>
#include <vector>
#include "addon.h"
#include "film.h"
#include "card.h"
#include "photo.h"
#include "../../src/due.h"
static const AddonHost* H; static const AddonStage* S; static HANDLE g_thread, g_end; static volatile LONG g_w, g_h, g_fps, g_fpsAt; static bool g_dev; // g_dev: Commands is on

// ---------- a picture: asked for by our thread, copied by the game's drawing thread, fetched some frames later so that the game never waits ----------
enum { IDLE, ASKED, COPIED, HERE, READ, FAILED }; static volatile LONG g_shot; static volatile bool g_asIs; static D3D11_MAPPED_SUBRESOURCE g_map; /* HERE: our thread may read g_map; READ: it has. g_asIs: for tools/dev, while somebody plays */ static std::vector<BYTE> g_rgb; static UINT g_pw, g_ph; static char g_why[96];
static ID3D11Texture2D* g_copy; static ID3D11DeviceContext* g_ctx; static DXGI_FORMAT g_fmt;
static void drop() { g_map.pData = 0; if (g_copy) g_copy->Release(); if (g_ctx) g_ctx->Release(); g_copy = 0; g_ctx = 0; }
static void failed(const char* s, HRESULT r = 0) { snprintf(g_why, sizeof g_why, r ? "%s (%08lx)" : "%s", s, r); drop(); g_shot = FAILED; }
static bool ready() { AddonStageState s; s.size = sizeof s; S->state(H, &s); return s.live && s.ready && s.front; }
static bool plays() { AddonStageState s; s.size = sizeof s; S->state(H, &s); return s.front; }
static void let() { if (g_map.pData) g_ctx->Unmap(g_copy, 0); drop(); } // the game's drawing thread only
static int bytes(DXGI_FORMAT f) { // 1 red first, 2 blue first, 3 ten bits a colour
    switch (f) { case DXGI_FORMAT_R8G8B8A8_UNORM: case DXGI_FORMAT_R8G8B8A8_UNORM_SRGB: case DXGI_FORMAT_R8G8B8A8_TYPELESS: return 1; case DXGI_FORMAT_B8G8R8A8_UNORM: case DXGI_FORMAT_B8G8R8A8_UNORM_SRGB: case DXGI_FORMAT_B8G8R8A8_TYPELESS: case DXGI_FORMAT_B8G8R8X8_UNORM: case DXGI_FORMAT_B8G8R8X8_UNORM_SRGB: return 2; case DXGI_FORMAT_R10G10B10A2_UNORM: return 3; default: return 0; }
}
static void copy(IDXGISwapChain* sc) {
    let(); if (!(g_asIs ? plays() : ready())) return failed(g_asIs ? "the game is not in front" : "the stage is off, or names are not hidden yet"); ID3D11Texture2D *bb = 0, *flat = 0; ID3D11Device* dev = 0; HRESULT r;
    if (FAILED(r = sc->GetBuffer(0, __uuidof(ID3D11Texture2D), (void**)&bb)) || FAILED(r = sc->GetDevice(__uuidof(ID3D11Device), (void**)&dev))) { if (bb) bb->Release(); return failed("no picture", r); }
    D3D11_TEXTURE2D_DESC d; bb->GetDesc(&d); g_pw = d.Width; g_ph = d.Height; g_fmt = d.Format; dev->GetImmediateContext(&g_ctx); D3D11_TEXTURE2D_DESC t = d; t.SampleDesc = {1, 0}; t.MipLevels = t.ArraySize = 1; t.MiscFlags = 0; t.CPUAccessFlags = 0; t.Usage = D3D11_USAGE_DEFAULT; t.BindFlags = D3D11_BIND_RENDER_TARGET;
    if (!bytes(d.Format)) { bb->Release(); dev->Release(); snprintf(g_why, sizeof g_why, "unknown kind of picture, %d", d.Format); drop(); g_shot = FAILED; return; }
    if (d.SampleDesc.Count > 1 && SUCCEEDED(r = dev->CreateTexture2D(&t, 0, &flat))) g_ctx->ResolveSubresource(flat, 0, bb, 0, d.Format);
    t.Usage = D3D11_USAGE_STAGING; t.BindFlags = 0; t.CPUAccessFlags = D3D11_CPU_ACCESS_READ; if (d.SampleDesc.Count == 1 || flat) r = dev->CreateTexture2D(&t, 0, &g_copy);
    if (g_copy) g_ctx->CopyResource(g_copy, flat ? flat : bb); if (flat) flat->Release(); bb->Release(); dev->Release(); if (!g_copy) return failed("no memory for the picture", r); g_shot = COPIED;
}
static void fetch() { HRESULT r = g_ctx->Map(g_copy, 0, D3D11_MAP_READ, D3D11_MAP_FLAG_DO_NOT_WAIT, &g_map); if (r == DXGI_ERROR_WAS_STILL_DRAWING) return; if (FAILED(r)) { g_map.pData = 0; return failed("cannot read the picture", r); } g_shot = HERE; }
static void turn() { // on our thread: millions of dots, which would be a hitch on the game's
    int kind = bytes(g_fmt); g_rgb.resize((size_t)g_pw * g_ph * 3); BYTE* o = g_rgb.data(); // blue, green, red, as a BMP wants them
    for (UINT y = 0; y < g_ph; y++) { const BYTE* p = (const BYTE*)g_map.pData + y * g_map.RowPitch; for (UINT x = 0; x < g_pw; x++, p += 4, o += 3) { if (kind == 3) { UINT v = *(const UINT*)p; o[0] = v >> 22; o[1] = v >> 12; o[2] = v >> 2; } else { o[0] = p[kind == 1 ? 2 : 0]; o[1] = p[1]; o[2] = p[kind == 1 ? 0 : 2]; } } }
    g_shot = READ;
}
// ---------- commands of tools/dev ----------
static SRWLOCK g_signLock = SRWLOCK_INIT; static char g_sign[160]; static volatile LONG g_signed, g_typed; static char g_reply[32768]; // g_sign: what the player sees while one runs. g_typed: /dev was typed, 1 stop, 2 go; our thread does it
static void devTyped(const char* w) { bool stop = !_stricmp(w, "stop"), go = !_stricmp(w, "go"); if (stop || go) g_typed = stop ? 1 : 2; H->print(H, stop ? "The assistant's commands are stopped, and what a sequence changed is put back. /dev go allows them again." : go ? "The assistant may send commands again." : "/dev stop ends the assistant's commands, /dev go allows them again. Main menu > Addons > Stage switches them off for good."); }
static void devSign(const AddonCanvas* c) { char s[160]; AcquireSRWLockShared(&g_signLock); lstrcpynA(s, g_sign, sizeof s); ReleaseSRWLockShared(&g_signLock); if (!*s) return; float w = c->textWidth(c, 14, s) + 24; c->panel(c, (c->width - w) / 2, 6, w, 24); c->box(c, 0, 0, w, 24, 5, 0xc0101318); c->text(c, w / 2, 4, 14, 0xffd9b45a, s, 1); }
static bool dev(const char* words) { g_reply[0] = 0; return S->dev(H, words, g_reply, sizeof g_reply); }
static void devRound(DWORD t) { // what is not asked by the tool: the player's /dev, and the sign, for some minutes after the last command
    static DWORD next; if (LONG v = InterlockedExchange(&g_typed, 0)) dev(v == 1 ? "block" : "allow"); if (!g_signed || !due::at(t, next)) return; next = t + 500; dev("sign"); bool any = !strncmp(g_reply, "sign=", 5); if (char* e = strchr(g_reply, '\n')) *e = 0;
    AcquireSRWLockExclusive(&g_signLock); snprintf(g_sign, sizeof g_sign, "%.110s%s", any ? g_reply + 5 : "", any ? "     /dev stop" : ""); ReleaseSRWLockExclusive(&g_signLock); if (!any) g_signed = 0;
}
// ---------- the director ----------
static volatile LONG g_shoot; static DWORD g_heard; static card::Card g_card; static SRWLOCK g_cardLock = SRWLOCK_INIT; // g_shoot: it is there. g_heard: when it last asked for something
static SRWLOCK g_wordLock = SRWLOCK_INIT; static char g_word[80]; static unsigned g_words; // the last chat command of its own, and how many there were
template <int N> static void typed(const char* words) {
    static const char* const NAME[] = {"take", "done", "again", "skip", "cut", "scenes"}; if (!g_shoot) { H->print(H, "Nobody is filming. tools/shoot in a terminal begins: docs/showcase.md"); return; }
    AcquireSRWLockExclusive(&g_wordLock); int n = snprintf(g_word, sizeof g_word, "%s ", NAME[N]); for (; *words && n < (int)sizeof g_word - 1; words++) if (isalnum((BYTE)*words) || *words == ' ' || *words == '-') g_word[n++] = *words; g_word[n] = 0; g_words++; ReleaseSRWLockExclusive(&g_wordLock);
}
static void commands() { H->command(H, "take", "filming: begins the scene on the card", typed<0>); H->command(H, "done", "filming: this scene is done", typed<1>); H->command(H, "again", "filming: once more", typed<2>); H->command(H, "skip", "filming: the next scene", typed<3>); H->command(H, "cut", "filming: stops everything", typed<4>); H->command(H, "scenes", "filming: all scenes; with a number: go to that one", typed<5>); }
static bool readCard() {
    char p[MAX_PATH + 32], b[2048]; snprintf(p, sizeof p, "%scard.txt", H->dir); FILE* f = fopen(p, "rb"); if (!f) return false; size_t n = fread(b, 1, sizeof b, f); fclose(f); auto w = card::read(std::string(b, n)); AcquireSRWLockExclusive(&g_cardLock); g_card.w = w; g_card.on = *w.state != 0; ReleaseSRWLockExclusive(&g_cardLock); return true;
}
static void shootOver(const char* why) { if (!g_shoot) return; char a[128]; g_shoot = 0; S->run(H, "shoot off", a, sizeof a); film::end(g_end); AcquireSRWLockExclusive(&g_cardLock); g_card = card::Card(); ReleaseSRWLockExclusive(&g_cardLock); H->log(H, "the director has gone%s", why); }

static UINT pointer(HWND w) { // where the game's pointer is in its picture, for films with mouse and keyboard: x and y in 32768ths, x in the upper half, and the lowest bit set; 0 if there is none. Windows draws it, so the picture has none
    char b[8] = ""; POINT p; RECT r; if (H->data(H, "pointer", b, sizeof b) <= 0 || *b != '1' || !GetCursorPos(&p) || !ScreenToClient(w, &p) || !GetClientRect(w, &r) || p.x < 0 || p.y < 0 || p.x >= r.right || p.y >= r.bottom) return 0;
    return (UINT)((ULONGLONG)p.x * 32768 / r.right) << 17 | (UINT)((ULONGLONG)p.y * 32768 / r.bottom) << 1 | 1;
}
static void frame(const AddonCanvas* c) {
    if (c->frame % 30 == 0) { static DWORD was; DWORD t = GetTickCount(); if (t != was) g_fps = 30000 / (t - was); g_fpsAt = was = t; }
    auto sc = (IDXGISwapChain*)c->swapChain; DXGI_SWAP_CHAIN_DESC d = {}; if ((c->frame % 60 == 0 || film::g_state == film::ON) && SUCCEEDED(sc->GetDesc(&d))) { g_w = d.BufferDesc.Width; g_h = d.BufferDesc.Height; }
    if (g_shot == ASKED) copy(sc); else if (g_shot == COPIED) fetch(); else if (g_shot == READ) { let(); InterlockedCompareExchange(&g_shot, IDLE, READ); }
    if (film::g_state) film::frame(sc, film::g_state == film::ON && ready(), film::g_state == film::ON ? pointer(d.OutputWindow) : 0, bytes); if (g_shoot) { AcquireSRWLockExclusive(&g_cardLock); if (g_card.on) card::draw(c, g_card, GetTickCount()); ReleaseSRWLockExclusive(&g_cardLock); } // the card last: everything was copied before it
    if (g_signed && !g_shoot) { AddonStageState s; s.size = sizeof s; S->state(H, &s); if (!s.live) devSign(c); }
}
static bool take(bool asIs, char* why, int cap) { // into g_rgb
    auto no = [&](const char* s) { snprintf(why, cap, "%s", s); return false; }; g_asIs = asIs; InterlockedExchange(&g_shot, ASKED); for (int i = 0; i < 300 && g_shot != HERE && g_shot != FAILED; i++) if (WaitForSingleObject(g_end, 10) == WAIT_OBJECT_0) return no("switched off");
    if (g_shot == FAILED) { g_shot = IDLE; return no(g_why); } if (g_shot != HERE) { if (InterlockedCompareExchange(&g_shot, IDLE, ASKED) != ASKED) for (int i = 0; i < 100 && g_shot == COPIED; i++) Sleep(20); if (g_shot != HERE) { g_shot = IDLE; return no("the game draws nothing"); } }
    turn(); return true;
}
static bool save(const char* name, char* why, int cap) { // and lets go of g_rgb, which is large for a program of 32 bits
    auto no = [&](const char* s) { std::vector<BYTE>().swap(g_rgb); snprintf(why, cap, "%s", s); return false; };
    char dir[MAX_PATH + 32], f[MAX_PATH + 96]; snprintf(dir, sizeof dir, "%sshots", H->dir); CreateDirectoryA(dir, 0); snprintf(f, sizeof f, "%s\\%s.bmp", dir, name); FILE* h = fopen(f, "wb"); if (!h) return no("cannot write the picture");
    UINT row = (g_pw * 3 + 3) & ~3u; BITMAPFILEHEADER b = {}; BITMAPINFOHEADER i = {}; b.bfType = 0x4D42; b.bfOffBits = sizeof b + sizeof i; b.bfSize = b.bfOffBits + row * g_ph; i.biSize = sizeof i; i.biWidth = g_pw; i.biHeight = g_ph; i.biPlanes = 1; i.biBitCount = 24;
    static const BYTE pad[4] = {}; bool ok = fwrite(&b, sizeof b, 1, h) == 1 && fwrite(&i, sizeof i, 1, h) == 1; for (UINT y = g_ph; ok && y-- > 0;) { ok = fwrite(&g_rgb[(size_t)y * g_pw * 3], 1, g_pw * 3, h) == g_pw * 3; if (ok && row > g_pw * 3) ok = fwrite(pad, 1, row - g_pw * 3, h) == row - g_pw * 3; }
    ok = !fclose(h) && ok; if (!ok) { DeleteFileA(f); return no("cannot write the picture"); } no((std::string(name) + ".bmp").c_str()); return true;
}
static bool shoot(const char* name, char* why, int cap) {
    const char* bad = photo::named(name); if (!bad && !ready()) bad = "the stage is off, or names are not hidden yet"; if (bad) { snprintf(why, cap, "%s", bad); return false; } return take(false, why, cap) && save(name, why, cap);
}
static bool look(const char* words, std::string* more, char* why, int cap) { // tools/dev shot: the game as it is, nothing opened, nothing hidden. Asked again afterwards: nobody may have been in the world any more when it was taken
    auto no = [&](const char* s) { std::vector<BYTE>().swap(g_rgb); snprintf(why, cap, "%.*s", (int)strcspn(s, "\n"), s); return false; }; auto may = [](const char* w) { return dev(w) ? 0 : !strncmp(g_reply, "text=", 5) ? g_reply + 5 : "not now"; }; photo::Ask a; if (const char* bad = photo::parse(words, &a)) return no(bad);
    if (const char* bad = may("look")) return no(bad); g_signed = 1; if (!take(true, why, cap)) return false; if (const char* bad = may("looked")) return no(bad);
    photo::cut(g_rgb, &g_pw, &g_ph, a); if (!save(a.name.c_str(), why, cap)) return false; *more = "file=" + a.name + ".bmp\npicture=" + std::to_string(g_pw) + "x" + std::to_string(g_ph) + "\n"; return true;
}

// ---------- commands ----------
static bool read(unsigned* n, char* words, int cap) {
    char p[MAX_PATH + 32], b[400] = ""; snprintf(p, sizeof p, "%sdo.txt", H->dir); FILE* f = fopen(p, "rb"); if (!f) return false; size_t k = fread(b, 1, sizeof b - 1, f); fclose(f); b[k] = 0; char* e = strpbrk(b, "\r\n"); if (!e) return false; *e = 0; // without its end it is only half written, or too long
    char* q; *n = strtoul(b, &q, 10); if (q == b || *q != ' ') return false; snprintf(words, cap, "%s", q + 1); return true;
}
static void answer(unsigned n, bool ok, const char* text, const char* more = "") { // more: further lines, as they are
    AddonStageState s; s.size = sizeof s; S->state(H, &s); char p[MAX_PATH + 32], t[MAX_PATH + 40]; snprintf(p, sizeof p, "%sdone.txt", H->dir); snprintf(t, sizeof t, "%s.new", p); FILE* f = fopen(t, "wb"); if (!f) return;
    fprintf(f, "%u %s\ntext=%s\nstage=%s\nscreen=%s\nready=%d\nfront=%d\nsize=%ldx%ld\nwhy=%s\n", n, ok ? "ok" : "no", text, !s.live ? "off" : s.live == 3 ? "play" : s.live == 2 ? "clean" : s.live == 4 ? "list" : "names", s.screen ? s.name : "none", s.ready, s.front, g_w, g_h, s.live ? "" : s.why);
    if (g_shoot) { AcquireSRWLockShared(&g_wordLock); fprintf(f, "door=%d\nmode=%d\ngo=%d\nagain=%d\nwriting=%d\nflags=%u\nhanded=%u\nwords=%u\nword=%s\nfilm=%s\nfilmwhy=%s\n", s.door, s.mode, s.go, s.again, s.writing, s.flags, s.handed, g_words, g_word, film::g_state == film::ON ? "on" : "off", film::g_why); ReleaseSRWLockShared(&g_wordLock); }
    fprintf(f, "shoot=%d\n%s", (int)g_shoot, more); fclose(f); MoveFileExA(t, p, MOVEFILE_REPLACE_EXISTING);
}
static DWORD WINAPI run(void*) {
    unsigned last = 0, n; char w[380], a[128]; read(&last, w, sizeof w); bool busy = false; answer(last, true, "here"); DWORD asked = GetTickCount();
    while (WaitForSingleObject(g_end, g_shoot || GetTickCount() - asked < 10000 ? 30 : 200) == WAIT_TIMEOUT) { // when nobody has asked for a while, five looks a second will do
        if (g_dev) devRound(GetTickCount());

        if (g_shoot && GetTickCount() - g_heard > 6000) shootOver(": no word for six seconds"); // killed, perhaps: nothing of it stays
        if (!read(&n, w, sizeof w) || n == last) continue; last = n; asked = GetTickCount(); if (strncmp(w, "dev ", 4)) g_heard = asked; a[0] = 0; bool ok; int ms; char e;
        if (!strncmp(w, "dev shot ", 9) && g_dev) { std::string more; ok = look(w + 9, &more, a, sizeof a); if (!ok && !busy) H->log(H, "dev, no picture: %s", a); busy = !ok; answer(n, ok, ok ? "" : a, more.c_str()); continue; }
        if (!strncmp(w, "dev ", 4)) { // its answers have keys of their own, "text" is the reason for a no
            static const char OFF[] = "text=the commands are switched off: main menu > Addons > Stage > Commands\n"; ok = g_dev && dev(w + 4); if (ok) g_signed = 1; const char* r = g_dev ? g_reply : OFF; if (!ok && !busy) H->log(H, "dev, refused: %.*s", (int)strcspn(r, "\n"), r); busy = !ok;
            char fps[32] = ""; if (ok && !strcmp(w, "dev state")) snprintf(fps, sizeof fps, "fps=%ld\n", GetTickCount() - (DWORD)g_fpsAt < 3000 ? (long)g_fps : 0); std::string m = std::string(r) + fps; char* t = ok ? 0 : strstr(&m[0], "text="); if (t) { snprintf(a, sizeof a, "%s", t + 5); a[strcspn(a, "\n")] = 0; } answer(n, ok, a, ok ? m.c_str() : ""); continue; }
        if (!strcmp(w, "state")) ok = true; else if (!strncmp(w, "shot ", 5)) ok = shoot(w + 5, a, sizeof a);
        else if (!strcmp(w, "shoot on")) { ok = S->run(H, w, a, sizeof a); g_shoot = ok; } else if (!strcmp(w, "shoot off")) { ok = true; shootOver(""); }
        else if (!strcmp(w, "card")) { ok = g_shoot && readCard(); if (!ok) strcpy(a, "no card"); } else if (!strncmp(w, "say ", 4)) { ok = g_shoot != 0; if (ok) H->print(H, w + 4); }
        else if (sscanf(w, "buzz %d%c", &ms, &e) == 1) { ok = g_shoot != 0; static const AddonRumble once[] = {{0, 160, 90}}, twice[] = {{0, 160, 70}, {0, 0, 90}, {0, 160, 70}}; if (ok) H->rumble(H, ms == 2 ? twice : once, ms == 2 ? 3 : 1); }
        else if (unsigned id; sscanf(w, "roll %d %u%c", &ms, &id, &e) == 2) { const char* why = ""; ok = g_shoot && ready() && film::begin(ms, id, g_w, g_h, &why); if (!ok) snprintf(a, sizeof a, "%s", *why ? why : "the stage is off, or names are not hidden yet"); }
        else if (!strcmp(w, "still")) { snprintf(a, sizeof a, "%s", film::g_why); ok = film::end(g_end); if (!ok) strcpy(a, "the game draws nothing"); }
        else if (sscanf(w, "wait %d%c", &ms, &e) == 1) { ok = ms >= 0 && ms <= 10000; if (!ok) strcpy(a, "0 to 10000 milliseconds"); else WaitForSingleObject(g_end, ms); }
        else ok = S->run(H, w, a, sizeof a);
        if (!ok && !busy) H->log(H, "refused: %s", a); busy = !ok; answer(n, ok, a); // only the first of several
    }
    if (g_dev) dev("leave"); return 0;
}
static bool stop() { SetEvent(g_end); bool ok = WaitForSingleObject(g_thread, 2500) == WAIT_OBJECT_0; if (ok) { film::leave(); CloseHandle(g_thread); CloseHandle(g_end); drop(); char p[MAX_PATH + 32]; snprintf(p, sizeof p, "%sdone.txt", H->dir); DeleteFileA(p); } return ok; }
static const Addon g_addon = {ADDON_ABI, "Stage, for developers", frame, stop};
SWLPAD_ADDON {
    H = host; if (host->abi != ADDON_ABI || !(S = host->stage(host, 2))) return 0; char v[8]; host->setting(host, "Commands", "0", v, sizeof v); g_dev = atoi(v) == 1; if (g_dev) host->command(host, "dev", "the commands of the assistant: stop, go", devTyped); g_end = CreateEventA(0, TRUE, FALSE, 0); commands(); g_thread = CreateThread(0, 0, run, 0, 0, 0); return g_thread ? &g_addon : 0;
}
