// The typing bar of our chat window. While it is open the keyboard writes here and the game sees none of it; the pad goes on as before.
// The client takes keys from PeekMessage and asks three functions which are down, so those four are wrapped. The text goes to the UI in typed.xml, and the
// UI hands a finished line to the game's own chat input. Nothing typed is logged or kept longer than the session.
#pragma once
#include <windows.h>
#include <stdio.h>
#include <string>
#include <vector>
namespace typing {
enum { MOST = 240, PAST = 30 };
static SRWLOCK g_lock = SRWLOCK_INIT; static std::wstring g_text, g_line; static size_t g_at; static std::vector<std::wstring> g_past; static size_t g_back; // everything here under the lock
static unsigned g_rev = 1, g_tabs, g_sent; static volatile LONG g_on, g_inside; static volatile LONG g_shut; // g_shut: the key that closed the bar, until it is let go
static volatile bool g_ours, g_menu, g_pointer; // the UI has hidden the game's window; one of our screens is open; the game shows its pointer
static bool (*g_holds)(int); static ULONG_PTR g_tag; static char g_file[MAX_PATH + 64];

static void open(const wchar_t* s) { AcquireSRWLockExclusive(&g_lock); g_text = s; g_at = g_text.size(); g_back = g_past.size(); g_rev++; g_on = 1; ReleaseSRWLockExclusive(&g_lock); }
static void close(bool send) {
    AcquireSRWLockExclusive(&g_lock); size_t a = g_text.find_first_not_of(L' '), b = g_text.find_last_not_of(L' ');
    if (send && a != std::wstring::npos) { g_line = g_text.substr(a, b - a + 1); g_sent++; if (g_past.empty() || g_past.back() != g_line) g_past.push_back(g_line); if (g_past.size() > PAST) g_past.erase(g_past.begin()); }
    g_text.clear(); g_at = 0; g_rev++; g_on = 0; ReleaseSRWLockExclusive(&g_lock);
}
static void put(const wchar_t* s, size_t n) { for (size_t i = 0; i < n && g_text.size() < MOST; i++) if (s[i] >= 32 && s[i] != 127) g_text.insert(g_at++, 1, s[i]); }
static void paste() {
    if (!OpenClipboard(0)) return; if (HANDLE h = GetClipboardData(CF_UNICODETEXT)) if (auto p = (const wchar_t*)GlobalLock(h)) { size_t n = 0, most = GlobalSize(h) / 2; while (n < most && p[n]) n++; put(p, n); GlobalUnlock(h); } CloseClipboard();
}
static bool real(int vk) { return (GetKeyState(vk) & 0x8000) && !g_holds(vk); } // held on the keyboard, not by the pad
static bool key(int vk, LPARAM l) { // a key went down. true: the game must not see it
    bool again = l >> 30 & 1; if (vk == g_shut) return true;
    if (!g_on) {
        if (!g_ours || g_menu || again || real(VK_CONTROL) || real(VK_MENU) || real(VK_SHIFT)) return false;
        if (vk == VK_OEM_2 || vk == VK_DIVIDE) open(L"/"); else if (vk == VK_RETURN && !g_pointer) open(L""); else return false; // with a pointer there may be a field of the game that wants Enter
        return true;
    }
    if ((vk >= VK_F1 && vk <= VK_F24) || vk == VK_LWIN || vk == VK_RWIN || vk == VK_SNAPSHOT) return false;
    if (vk == VK_RETURN || vk == VK_ESCAPE) { if (again) return true; g_shut = vk; close(vk == VK_RETURN); return true; }
    AcquireSRWLockExclusive(&g_lock); bool ctrl = real(VK_CONTROL), alt = real(VK_MENU);
    if (vk == VK_BACK) { do { if (!g_at) break; g_text.erase(--g_at, 1); } while (ctrl && g_at && g_text[g_at - 1] != L' '); }
    else if (vk == VK_DELETE) { if (g_at < g_text.size()) g_text.erase(g_at, 1); }
    else if (vk == VK_LEFT) { if (g_at) g_at--; } else if (vk == VK_RIGHT) { if (g_at < g_text.size()) g_at++; } else if (vk == VK_HOME) g_at = 0; else if (vk == VK_END) g_at = g_text.size();
    else if (vk == VK_UP || vk == VK_DOWN) { if (vk == VK_UP ? g_back > 0 : g_back < g_past.size()) { g_back += vk == VK_UP ? -1 : 1; g_text = g_back < g_past.size() ? g_past[g_back] : L""; g_at = g_text.size(); } }
    else if (vk == VK_TAB) g_tabs++; else if (ctrl && !alt && vk == 'V') paste();
    else if (ctrl == alt) { // plain, or AltGr
        BYTE k[256]; wchar_t c[8]; if (GetKeyboardState(k)) { const int mods[] = {VK_CONTROL, VK_LCONTROL, VK_RCONTROL, VK_MENU, VK_LMENU, VK_RMENU, VK_SHIFT, VK_LSHIFT, VK_RSHIFT}; for (int m : mods) if (g_holds(m)) k[m] = 0;
            int n = ToUnicodeEx(vk, l >> 16 & 0xFF, k, c, 8, 0, GetKeyboardLayout(0)); if (n > 0) put(c, n); }
    }
    g_rev++; ReleaseSRWLockExclusive(&g_lock); return true;
}

// ---------- the client's four imports ----------
typedef BOOL (WINAPI *Peek)(LPMSG, HWND, UINT, UINT, UINT); typedef SHORT (WINAPI *Key)(int); typedef BOOL (WINAPI *Board)(PBYTE);
static Peek oPeek; static Key oAsync, oKey; static Board oBoard; struct In { In() { InterlockedIncrement(&g_inside); } ~In() { InterlockedDecrement(&g_inside); } };
static bool deaf(int vk) { return vk > 6 && vk < 256 && (g_on || vk == g_shut) && !g_holds(vk); }
static BOOL WINAPI hPeek(LPMSG m, HWND w, UINT a, UINT b, UINT f) {
    In in; BOOL r = oPeek(m, w, a, b, f); if (!r || !(f & PM_REMOVE)) return r;
    if (m->message == WM_KEYDOWN || m->message == WM_SYSKEYDOWN) { if ((ULONG_PTR)GetMessageExtraInfo() != g_tag && !(m->message == WM_SYSKEYDOWN && !g_on) && !(m->message == WM_SYSKEYDOWN && (m->wParam == VK_F4 || m->wParam == VK_TAB)) && key((int)m->wParam, m->lParam)) m->message = WM_NULL; }
    else if (m->message == WM_KEYUP && (LONG)m->wParam == g_shut) g_shut = 0; // letting go is always passed on, so nothing stays down in the game
    return r;
}
static SHORT WINAPI hAsync(int vk) { In in; return deaf(vk) ? 0 : oAsync(vk); }
static SHORT WINAPI hKey(int vk) { In in; return deaf(vk) ? 0 : oKey(vk); }
static BOOL WINAPI hBoard(PBYTE k) { In in; BOOL r = oBoard(k); if (r && (g_on || g_shut)) for (int i = 0; i < 256; i++) if (deaf(i)) k[i] &= 1; return r; }
static struct Hook { const char* name; void* ours; void** was; void** slot; } HOOKS[] = {{"PeekMessageA", (void*)hPeek, (void**)&oPeek, 0}, {"GetAsyncKeyState", (void*)hAsync, (void**)&oAsync, 0}, {"GetKeyState", (void*)hKey, (void**)&oKey, 0}, {"GetKeyboardState", (void*)hBoard, (void**)&oBoard, 0}};
static bool g_ready;
static void start(const char* file, void** (*slot)(const char*), void (*poke)(void**, void*), bool (*holds)(int), ULONG_PTR tag, void (*log)(const char*, ...)) {
    snprintf(g_file, sizeof g_file, "%s", file); DeleteFileA(g_file); g_holds = holds; g_tag = tag; for (auto& h : HOOKS) if (!(h.slot = slot(h.name))) { log("typing: %s not found, the game's chat line stays in use", h.name); return; }
    for (auto& h : HOOKS) { *h.was = *h.slot; poke(h.slot, h.ours); } g_ready = true;
}
static bool stop(void (*poke)(void**, void*)) { if (g_ready) for (auto& h : HOOKS) poke(h.slot, *h.was); g_ready = false; g_on = 0; Sleep(30); for (int i = 0; i < 100 && g_inside; i++) Sleep(10); return !g_inside; } // no call of ours may be under way when the code goes

// ---------- for the UI ----------
static std::string xml(const std::wstring& s) { std::string o; int n = WideCharToMultiByte(CP_UTF8, 0, s.data(), (int)s.size(), 0, 0, 0, 0); std::string u(n, 0); WideCharToMultiByte(CP_UTF8, 0, s.data(), (int)s.size(), &u[0], n, 0, 0); for (char c : u) o += c == '&' ? "&amp;" : c == '<' ? "&lt;" : c == '"' ? "&quot;" : std::string(1, c); return o; }
static unsigned publish() { // the number the UI is given, once the file is there
    static unsigned told; AcquireSRWLockShared(&g_lock); unsigned r = g_rev; char n[96]; snprintf(n, sizeof n, "<T n=\"%u\" v=\"%d\" c=\"%u\" s=\"%u\" a=\"", r, (int)g_on, g_tabs, g_sent);
    std::string t; if (r != told) t = n + xml(g_text.substr(0, g_at)) + "\" b=\"" + xml(g_text.substr(g_at)) + "\" l=\"" + xml(g_line) + "\"/>\n"; ReleaseSRWLockShared(&g_lock); if (r == told) return told;
    char tmp[MAX_PATH + 72]; snprintf(tmp, sizeof tmp, "%s.new", g_file); if (FILE* f = fopen(tmp, "wb")) { bool ok = fwrite(t.data(), 1, t.size(), f) == t.size(); if (!fclose(f) && ok && MoveFileExA(tmp, g_file, MOVEFILE_REPLACE_EXISTING)) told = r; } return told;
}
}
