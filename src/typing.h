// The typing bar of our chat window. While it is open the keyboard writes here and the game sees none of it; the pad goes on as before.
// The client takes keys from PeekMessage and asks three functions which are down, so those four are wrapped. A hook on its message queue covers whoever else
// fetches messages for it, such as the browser it has built in. Its hotkeys also act on letting go, so a key taken here stays taken until it is up again. The text goes to the UI in typed.xml, and the
// UI hands a finished line to the game's own chat input. Every line has a number, so that the UI knows where each one goes (ui/SwlPadTo.as) and says what became of it: only then it leaves the file. Nothing typed is logged or kept longer than the session.
#pragma once
#include "mouse.h"
#include "pressed.h"
#include "focus.h"
#include <windows.h>
#include <stdio.h>
#include <string>
#include <vector>
namespace typing {
enum { MOST = 240, PAST = 30, WAITING = 8 };
static SRWLOCK g_lock = SRWLOCK_INIT; static std::wstring g_text; static size_t g_at; static std::vector<std::wstring> g_past; static size_t g_back; // everything here under the lock
static unsigned g_rev = 1, g_tabs, g_sent; static volatile LONG g_on, g_inside; static volatile bool g_eaten[256]; // keys whose press the game did not see, until they are let go
static volatile bool g_ours, g_pointer, g_replies; // the UI has hidden the game's window; the game shows its pointer; R and Ctrl+T are ours
static volatile int g_reply = 'R', g_tell = 'T' | 0x200; // the game's keys for answering and whispering, 0x100 Shift, 0x200 Ctrl. 0: it has none, so nothing is taken from the keyboard
static volatile bool g_hand; // the keyboard or the mouse was used last, not the pad: the UI then names keys instead of buttons
static volatile int g_field = -1; // from the UI: 1 while a text field of the game has the keyboard. -1: an older UI, which does not say
static bool writes() { return g_field == 1 || (!g_ours && focus::now() == focus::CLIENT); } // in any text of the game. With our chat the client's own line only has the keyboard for the moment in which we send a line with it, and then the pad goes on
static volatile bool g_screen, g_leave; // the controller is in our chat window; and a key here has just taken it out of there
static volatile int g_window; static volatile bool g_escape; // something of ours is open: 1 beside the game, 2 with the whole pad; and Escape has been pressed to close it
static std::wstring g_given; static std::string g_what; static unsigned g_gifts; // a link that comes from the game itself (src/share.h): its name in the bar, and for the UI what it stands for
struct Line { unsigned id; char how; std::wstring text; unsigned sent, tabs, enters = 0; }; static Line g_draft; /* left unfinished */ static std::vector<Line> g_out; /* finished, the UI has not said yet what became of them */ static unsigned g_ids, g_id; /* the newest number, and that of the line in the bar */ static char g_how; static int g_pages; static const char* volatile g_why = ""; // r or t: opened to answer or to whisper to the target; Page Up / Down
static volatile LONG g_area[4]; // our window in the game's: left, top, right, bottom in 1/10000
static bool (*g_turn)(int vk, bool down, bool again); /* the keys of our hotbars for mouse and keyboard, see desk.h. 0: there are none */ static volatile DWORD g_when; /* the time of the message that g_turn is asked about */ static bool (*g_clicked)(MSG*); /* and the buttons of the mouse */ static bool (*g_holds)(int); static volatile bool g_veil; static volatile int g_worn; /* the client works on a key that a hotbar has sent: Shift, Ctrl and Alt of the player do not belong to it. g_worn: WORN and those that do, 1 2 4, though no such key is down; 0: another key of ours, with the modifiers we have sent */ static volatile bool g_mods[3]; /* those that we have sent ourselves, as the client gets to know of them */ static volatile bool g_down[256], g_touched[256]; static volatile DWORD g_downAt[256], g_sentAt[256]; static unsigned char g_code[512]; /* the real keys that are down, as their messages say; those that we have sent ourselves meanwhile, so what Windows says of them no longer counts; and which key each place on the keyboard was when it went down */ enum { WORN = 0x80, REPEATS = 1100 }; static ULONG_PTR g_tag; static char g_file[MAX_PATH + 64];

static void open(const wchar_t* s, char how = 0, const char* why = "key") {
    AcquireSRWLockExclusive(&g_lock); if (!*s && !how && !g_draft.text.empty()) { g_text = g_draft.text; g_id = g_draft.id; g_how = g_draft.how; g_draft = {}; } else { g_text = s; g_id = ++g_ids; g_how = how; } g_at = g_text.size(); g_back = g_past.size(); g_why = why; g_rev++; g_on = 1; ReleaseSRWLockExclusive(&g_lock); }
static void begin(const wchar_t* s) { // a command from the UI. What has been typed meanwhile goes behind it
    if (!g_on) { open(s, 0, "command"); return; } AcquireSRWLockExclusive(&g_lock); if (g_text.empty() || g_text[0] != L'/') { g_text = s + g_text; g_at += wcslen(s); } else { g_text = s; g_at = g_text.size(); } g_rev++; ReleaseSRWLockExclusive(&g_lock); }
static bool (*g_own)(const std::wstring& line); // a command that is for us and not for the game: true, then nobody else gets it
static void close(bool send) {
    std::wstring mine; if (send && g_own) { AcquireSRWLockShared(&g_lock); const size_t a = g_text.find_first_not_of(L' '); if (a != std::wstring::npos) mine = g_text.substr(a); ReleaseSRWLockShared(&g_lock); if (!mine.empty() && g_own(mine)) send = false; }
    AcquireSRWLockExclusive(&g_lock); size_t a = g_text.find_first_not_of(L' '), b = g_text.find_last_not_of(L' ');
    if (send && a != std::wstring::npos) { const std::wstring l = g_text.substr(a, b - a + 1); g_out.push_back({g_id, g_how, l, ++g_sent, g_tabs}); if (g_out.size() > WAITING) g_out.erase(g_out.begin()); if (g_past.empty() || g_past.back() != l) g_past.push_back(l); if (g_past.size() > PAST) g_past.erase(g_past.begin()); }
    g_text.clear(); g_at = 0; g_rev++; g_on = 0; ReleaseSRWLockExclusive(&g_lock);
}
static void leave() { if (!g_on) return; AcquireSRWLockExclusive(&g_lock); if (!g_text.empty()) g_draft = {g_id, g_how, g_text}; g_text.clear(); g_at = 0; g_rev++; g_on = 0; ReleaseSRWLockExclusive(&g_lock); } // clicked elsewhere: the line waits for the next time
static bool finished() { // does an Enter asked for by the UI belong to a line that the player has finished? Then it needs no other press, whenever its turn comes: after a question, a trade, or a long time of reading it over. Three for each line, as the first one of a session may need two before its own
    bool is = false; AcquireSRWLockExclusive(&g_lock); for (auto& l : g_out) if (!is && l.enters < 3) { l.enters++; is = true; } ReleaseSRWLockExclusive(&g_lock); return is; }
static void answer(unsigned id, bool again) { // the UI about a finished line. again: it was not sent, so it waits for the next time; if something else is there already, the key Up brings it
    AcquireSRWLockExclusive(&g_lock); for (size_t i = 0; i < g_out.size(); i++) if (g_out[i].id == id) { const Line l = g_out[i]; g_out.erase(g_out.begin() + i); g_rev++; if (!again) break; if (g_on && g_text.empty()) { g_text = l.text; g_id = l.id; g_how = l.how; g_at = g_text.size(); } else if (g_draft.text.empty()) g_draft = {l.id, l.how, l.text}; break; } ReleaseSRWLockExclusive(&g_lock); }
static void put(const wchar_t* s, size_t n) { for (size_t i = 0; i < n && g_text.size() < MOST; i++) if (s[i] >= 32 && s[i] != 127) g_text.insert(g_at++, 1, s[i]); }
static void insert(const wchar_t* s) { // the name of something, from the UI: where the player is writing, or behind the line left unfinished. The rest is up to them
    if (!g_on) open(L"", 0, "a link"); AcquireSRWLockExclusive(&g_lock); size_t n = wcslen(s); if (n && g_text.size() + n + 2 <= MOST) { if (g_at && g_text[g_at - 1] != L' ') put(L" ", 1); put(s, n); put(L" ", 1); } g_rev++; ReleaseSRWLockExclusive(&g_lock); }
static void give(const wchar_t* s, const std::string& what) { AcquireSRWLockExclusive(&g_lock); g_given = s; g_what = what; g_gifts++; ReleaseSRWLockExclusive(&g_lock); insert(s); }
static std::wstring clip() { // asks another program, which may be slow: never while holding the lock
    std::wstring o; if (!OpenClipboard(0)) return o; if (HANDLE h = GetClipboardData(CF_UNICODETEXT)) if (auto p = (const wchar_t*)GlobalLock(h)) { size_t n = 0, most = GlobalSize(h) / 2; while (n < most && n < MOST && p[n]) n++; o.assign(p, n); GlobalUnlock(h); } CloseClipboard(); return o;
}
static bool real(int vk) { if (g_turn && vk >= VK_SHIFT && vk <= VK_MENU) { if (g_down[vk] && g_touched[vk]) return true; if (g_mods[vk - VK_SHIFT] && !g_down[vk]) return false; } return (GetKeyState(vk) & 0x8000) && !g_holds(vk); } // held on the keyboard, not by the pad
static int letter(int vk, LPARAM l, wchar_t* c) { // what the key writes, without the modifiers the pad holds
    BYTE k[256]; if (!GetKeyboardState(k)) return 0; const int mods[] = {VK_CONTROL, VK_LCONTROL, VK_RCONTROL, VK_MENU, VK_LMENU, VK_RMENU, VK_SHIFT, VK_LSHIFT, VK_RSHIFT}; for (int m : mods) if (g_holds(m)) k[m] = 0;
    return ToUnicodeEx(vk, l >> 16 & 0xFF, k, c, 8, 0, GetKeyboardLayout(0));
}
static bool slash(int vk, bool shift) { // the key the game binds, and wherever the player's keyboard has the sign
    if (!shift && (vk == VK_OEM_2 || vk == VK_DIVIDE)) return true; SHORT k = VkKeyScanExW(L'/', GetKeyboardLayout(0)); return k != -1 && (k & 0xFF) == vk && (k >> 8 & 7) == (shift ? 1 : 0);
}
static bool never(int vk) { return vk == VK_F11 || vk == VK_LWIN || vk == VK_RWIN || vk == VK_SNAPSHOT || vk == VK_SHIFT || vk == VK_CONTROL || vk == VK_MENU || vk == VK_CAPITAL || vk == VK_NUMLOCK; } // screenshots, and keys that do nothing alone
static bool closes(int vk) { return vk == VK_ESCAPE && g_window > writes(); } // beside the game, a text field of the game's comes first
static bool key(int vk, LPARAM l) { // a key went down. true: the game must not see it
    bool again = l >> 30 & 1; if (again && g_eaten[vk & 255]) { if (!g_on) return true; } else if (again && g_on) return true; // held since before the bar opened
    if (!g_on) {
        if (closes(vk) && !again) { g_escape = true; return true; }
        if (!g_ours || again || g_field == 1 || real(VK_MENU)) return false; bool shift = real(VK_SHIFT);
        const int k = vk | (shift ? 0x100 : 0) | (real(VK_CONTROL) ? 0x200 : 0); const bool chats = g_replies && !(g_screen && k < 0x200) && (k == g_reply || k == g_tell); // in the chat window a letter is a letter
        if (chats) { if (k == g_tell) open(L"", 't', "whisper key"); else open(L"", 'r', "reply key"); } else if (k & 0x200) return false;
        else if (vk == VK_RETURN && !shift && (g_field == 0 || !g_pointer)) open(L""); // with a pointer there may be a field of the game that wants Enter
        else if (slash(vk, shift)) open(L"/");
        else if (g_screen) { // the controller is in the chat: writing begins with any letter, and no hotkey goes off by surprise
            if (never(vk)) return false; wchar_t c[9]; if (vk == VK_PRIOR || vk == VK_NEXT) { g_pages += vk == VK_PRIOR ? 1 : -1; g_rev++; return true; }
            int n = letter(vk, l, c); if (n <= 0 || c[0] <= 32 || c[0] == 127) return true; c[n < 8 ? n : 8] = 0; open(c);
        } else return false;
        if (g_screen) g_leave = true; return true;
    }
    if (vk == VK_F11 || vk == VK_LWIN || vk == VK_RWIN || vk == VK_SNAPSHOT) return false; if (vk >= VK_F1 && vk <= VK_F24) return true;
    if (vk == VK_RETURN || vk == VK_ESCAPE) { if (again) return true; close(vk == VK_RETURN); return true; }
    if (vk == VK_PRIOR || vk == VK_NEXT) { g_pages += vk == VK_PRIOR ? 1 : -1; g_rev++; return true; }
    bool ctrl = real(VK_CONTROL), alt = real(VK_MENU); std::wstring pasted; if (ctrl && !alt && vk == 'V') pasted = clip(); AcquireSRWLockExclusive(&g_lock);
    if (vk == VK_BACK) { do { if (!g_at) break; g_text.erase(--g_at, 1); } while (ctrl && g_at && g_text[g_at - 1] != L' '); }
    else if (vk == VK_DELETE) { if (g_at < g_text.size()) g_text.erase(g_at, 1); }
    else if (vk == VK_LEFT) { if (g_at) g_at--; } else if (vk == VK_RIGHT) { if (g_at < g_text.size()) g_at++; } else if (vk == VK_HOME) g_at = 0; else if (vk == VK_END) g_at = g_text.size();
    else if (vk == VK_UP || vk == VK_DOWN) { if (vk == VK_UP ? g_back > 0 : g_back < g_past.size()) { g_back += vk == VK_UP ? -1 : 1; g_text = g_back < g_past.size() ? g_past[g_back] : L""; g_at = g_text.size(); } }
    else if (vk == VK_TAB) g_tabs++; else if (ctrl && !alt && vk == 'V') put(pasted.data(), pasted.size());
    else if (ctrl == alt) { // plain, or AltGr
        wchar_t c[8]; int n = letter(vk, l, c); if (n > 0) put(c, n); }
    g_rev++; ReleaseSRWLockExclusive(&g_lock); return true;
}

// ---------- the client's four imports ----------
typedef BOOL (WINAPI *Peek)(LPMSG, HWND, UINT, UINT, UINT); typedef SHORT (WINAPI *Key)(int); typedef BOOL (WINAPI *Board)(PBYTE);
static Peek oPeek; static Key oAsync, oKey; static Board oBoard; struct In { In() { InterlockedIncrement(&g_inside); } ~In() { InterlockedDecrement(&g_inside); } };
static bool aside(int vk) { return g_veil && ((vk >= VK_SHIFT && vk <= VK_MENU) || (vk >= VK_LSHIFT && vk <= VK_RMENU)) && !(g_worn ? g_worn >> (vk <= VK_MENU ? vk - VK_SHIFT : (vk - VK_LSHIFT) / 2) & 1 : g_mods[vk <= VK_MENU ? vk - VK_SHIFT : (vk - VK_LSHIFT) / 2]); }
static bool worn(int vk) { return g_veil && g_worn > WORN && ((vk >= VK_SHIFT && vk <= VK_MENU && g_worn >> (vk - VK_SHIFT) & 1) || (vk >= VK_LSHIFT && vk <= VK_RMENU && !((vk - VK_LSHIFT) & 1) && g_worn >> ((vk - VK_LSHIFT) / 2) & 1)); }
static void sent(int vk) { vk = vk >= VK_LSHIFT && vk <= VK_RMENU ? VK_SHIFT + (vk - VK_LSHIFT) / 2 : vk & 255; g_sentAt[vk] = GetTickCount(); if (g_down[vk]) g_touched[vk] = true; } // we press or let go of a key that the player holds as well
static bool deaf(int vk) { return aside(vk) || (vk > 6 && vk < 256 && (g_on || closes(vk) || g_eaten[vk] || (vk >= VK_LSHIFT && vk <= VK_RMENU && g_eaten[VK_SHIFT + (vk - VK_LSHIFT) / 2])) && !g_holds(vk)); }
static bool over(const MSG* m) { // is this click on our chat window? Without a pointer it is not
    if (g_area[2] <= g_area[0]) return false; if (!cursor::shown()) return false; RECT r; if (!GetClientRect(m->hwnd, &r) || r.right <= 0 || r.bottom <= 0) return false;
    int x = MulDiv((short)LOWORD(m->lParam), 10000, r.right), y = MulDiv((short)HIWORD(m->lParam), 10000, r.bottom); return x >= g_area[0] && x < g_area[2] && y >= g_area[1] && y < g_area[3];
}
static void click(MSG* m, bool taken) { // left and right belong to the UI. The others are hotkeys to the client, which must not go off over our window
    UINT e = m->message; bool x = e == WM_XBUTTONDOWN || e == WM_XBUTTONUP || e == WM_XBUTTONDBLCLK, mid = e == WM_MBUTTONDOWN || e == WM_MBUTTONUP || e == WM_MBUTTONDBLCLK, up = e == WM_XBUTTONUP || e == WM_MBUTTONUP;
    if ((ULONG_PTR)GetMessageExtraInfo() == g_tag) return; if (e == WM_LBUTTONDOWN || e == WM_RBUTTONDOWN || ((x || mid) && !up)) g_hand = true; if (!g_ours) return; int vk = mid ? VK_MBUTTON : HIWORD(m->wParam) == XBUTTON1 ? VK_XBUTTON1 : VK_XBUTTON2;
    if (x || mid) { if (up ? g_eaten[vk] : over(m)) { if (taken) g_eaten[vk] = !up; m->message = WM_NULL; } else if (taken && !up) realpress::g_sprint.down(vk, m->time); return; }
    if (taken && g_on && (e == WM_LBUTTONDOWN || e == WM_RBUTTONDOWN) && !over(m)) leave();
}
static bool same(MSG* m, bool down) { // a real key, while the hotbars have the keys. true: it belongs to a press that the game has not seen, though it comes with another name
    const int vk = (int)m->wParam & 255, at = m->lParam >> 16 & 0x1FF, was = g_code[at]; if (at && was && was != vk && g_down[was] && g_eaten[was] && (!down || m->time - g_downAt[was] < REPEATS)) { if (down) g_downAt[was] = m->time; else { if (g_turn) g_turn(was, false, false); g_down[was] = g_touched[was] = g_eaten[was] = false; g_code[at] = 0; } return true; } // Shift makes 1 of the number pad into End, also while it is held
    if (!down) { g_down[vk] = g_touched[vk] = false; g_code[at] = 0; return false; }
    if (g_down[vk] && g_touched[vk] && m->time - g_downAt[vk] < REPEATS) m->lParam |= 1 << 30; else if (!(m->lParam >> 30 & 1)) g_touched[vk] = false; // what we have sent has made Windows believe that it was up, so its next repeat looks like a press
    if (!g_down[vk] && m->lParam >> 30 & 1 && (g_holds(vk) || GetTickCount() - g_sentAt[vk] < 500)) m->lParam &= ~(1 << 30); // and the other way round: a press, though Windows has the key down already, by us. Slot 3 is held (its 1), and 1 is pressed
    g_down[vk] = true; g_downAt[vk] = m->time; g_code[at] = (unsigned char)vk; return false; }
static bool pressing(UINT e) { return e == WM_KEYDOWN || e == WM_KEYUP || e == WM_SYSKEYDOWN || e == WM_SYSKEYUP || (e >= WM_LBUTTONDOWN && e <= WM_XBUTTONDBLCLK && e != WM_MOUSEWHEEL); }
static void note(const MSG* m) { // a real press, or its end, for pressed.h
    const UINT e = m->message; const bool key = e < WM_MOUSEFIRST, up = key ? e == WM_KEYUP || e == WM_SYSKEYUP : e == WM_LBUTTONUP || e == WM_RBUTTONUP || e == WM_MBUTTONUP || e == WM_XBUTTONUP;
    const int vk = key ? (int)m->wParam & 255 : e <= WM_LBUTTONDBLCLK ? VK_LBUTTON : e <= WM_RBUTTONDBLCLK ? VK_RBUTTON : e <= WM_MBUTTONDBLCLK ? VK_MBUTTON : VK_XBUTTON1; if (up) realpress::g_book.up(vk, GetTickCount()); else if (!key || !(m->lParam >> 30 & 1)) realpress::g_book.down(vk, m->time, GetTickCount()); }
static void sift(MSG* m, bool taken) { // may see the same message twice, once from each hook. taken: it leaves the queue now
    if (taken && pressing(m->message) && (ULONG_PTR)GetMessageExtraInfo() != g_tag) note(m);
    const auto turn = g_turn; const auto clicked = g_clicked; /* the other thread may take them away meanwhile */
    if (taken && clicked && m->message >= WM_LBUTTONDOWN && m->message <= WM_XBUTTONDBLCLK && (ULONG_PTR)GetMessageExtraInfo() != g_tag && clicked(m)) { g_hand = true; m->message = WM_NULL; return; }
    mouse::see(m, taken); if (m->message >= WM_LBUTTONDOWN && m->message <= WM_XBUTTONDBLCLK && m->message != WM_MOUSEWHEEL) { click(m, taken); return; }
    bool down = m->message == WM_KEYDOWN || m->message == WM_SYSKEYDOWN, up = m->message == WM_KEYUP || m->message == WM_SYSKEYUP; if (!down && !up) return;
    int vk = (int)m->wParam & 255; if ((ULONG_PTR)GetMessageExtraInfo() == g_tag) { if (turn && taken) { if (vk >= VK_SHIFT && vk <= VK_MENU) g_mods[vk - VK_SHIFT] = down; g_veil = true; g_worn = m->lParam >> 16 & WORN ? m->lParam >> 16 & (WORN | 7) : 0; if (m->message >= WM_SYSKEYDOWN && vk != VK_MENU && !(g_worn ? g_worn & 4 : g_mods[2])) { m->message -= WM_SYSKEYDOWN - WM_KEYDOWN; m->lParam &= ~(1 << 29); } } return; } // the pad, or a hotbar: that key alone, whatever else the player holds. The client asks for Shift, Ctrl and Alt while it works on the message (0x8d9800)
    if (down) g_hand = true; if (turn && taken && same(m, down)) { m->message = WM_NULL; return; }
    if (up) { if (taken && turn) turn(vk, false, false); if (g_eaten[vk]) { if (taken) g_eaten[vk] = false; m->message = WM_NULL; } return; }
    if (taken) g_when = m->time; if (taken && turn && !g_on && turn(vk, true, m->lParam >> 30 & 1)) { g_eaten[vk] = true; m->message = WM_NULL; return; }
    if (taken && !g_on && !(m->lParam >> 30 & 1) && !writes()) realpress::g_sprint.down(vk, m->time); // the game gets it
    if (m->message == WM_SYSKEYDOWN && (!g_on || vk == VK_F4 || vk == VK_TAB)) return;
    if (!taken) { if (g_on) m->message = WM_NULL; return; } // only a look; it comes again
    if (key(vk, m->lParam)) { g_eaten[vk] = true; m->message = WM_NULL; } else g_eaten[vk] = false;
}
static HHOOK g_hook; static LRESULT CALLBACK onQueue(int c, WPARAM w, LPARAM l) { In in; if (c == HC_ACTION && l) sift((MSG*)l, w == PM_REMOVE); return CallNextHookEx(0, c, w, l); }
static bool g_ready; static void* volatile g_errand; static volatile DWORD g_errandFor;
static bool errand(void (*f)(), HWND w) { DWORD t = w ? GetWindowThreadProcessId(w, 0) : 0; if (!g_ready || !t) return false; g_errandFor = t; InterlockedExchangePointer(&g_errand, (void*)f); for (int i = 0; i < 60 && g_errand; i++) Sleep(4); return !InterlockedExchangePointer(&g_errand, 0); } // runs f once on the thread of that window, where the client takes its keys. false: it did not come by
static void* volatile g_later[4]; static volatile DWORD g_laterFor; static bool comes(HWND w) { DWORD t = w ? GetWindowThreadProcessId(w, 0) : 0; if (!g_ready || !t) return false; g_laterFor = t; return true; } // does the client take its messages by us?
static bool later(void (*f)(), HWND w) { // the same without waiting for it, for two askers (marks.h, wells.h): f says itself when it is done. Called only by the thread of the controller
    if (!comes(w)) return false; for (auto& l : g_later) if (l == (void*)f) return true; for (auto& l : g_later) if (!l) { InterlockedExchangePointer(&l, (void*)f); return true; } return false; }
static volatile LONG g_mine; static LONG g_seen; static void (*volatile g_due)(LONG); // keys and buttons we have sent, and those of them that the client has taken: what goes to it without a key keeps its place between them (order.h)
static void between(LONG out, bool got, bool all, const MSG* m) { // after each look into the queue. out: g_mine from before it. got: a message was taken. all: the whole queue was looked at. If it is empty, all of ours are through, also those that went to another window
    const auto due = g_due; if (!due || GetCurrentThreadId() != g_laterFor) return; if (!got) { if (all) { g_seen = out; due(out); } return; } const LPARAM e = GetMessageExtraInfo(); if ((ULONG_PTR)e != g_tag || !pressing(m->message)) return;
    const bool veil = g_veil; const int worn = g_worn; g_veil = false; due(g_seen); g_seen++; g_veil = veil; g_worn = worn; SetMessageExtraInfo(e); } // what came before this key goes before it
static BOOL WINAPI hPeek(LPMSG m, HWND w, UINT a, UINT b, UINT f) {
    In in; g_veil = false; if (g_errand && GetCurrentThreadId() == g_errandFor) if (void* e = InterlockedExchangePointer(&g_errand, 0)) ((void (*)())e)(); for (auto& l : g_later) if (l && GetCurrentThreadId() == g_laterFor) if (void* e = InterlockedExchangePointer(&l, 0)) ((void (*)())e)(); const LONG out = g_mine; BOOL r = oPeek(m, w, a, b, f); if (!r || f & PM_REMOVE) between(out, r, !w && !a && !b, m); if (r) sift(m, f & PM_REMOVE); return r;
}
static SHORT WINAPI hAsync(int vk) { In in; if (worn(vk)) return (SHORT)0x8000; return deaf(vk) || mouse::deaf(vk, g_holds) ? 0 : oAsync(vk); }
static SHORT WINAPI hKey(int vk) { In in; if (worn(vk)) return (SHORT)0x8000; return deaf(vk) || mouse::deaf(vk, g_holds) ? 0 : oKey(vk); }
static BOOL WINAPI hBoard(PBYTE k) { In in; BOOL r = oBoard(k); if (r) for (int i = 0; i < 256; i++) if (worn(i)) k[i] |= 0x80; else if (deaf(i) || mouse::deaf(i, g_holds)) k[i] &= 1; return r; }
static struct Hook { const char* name; void* ours; void** was; void** slot; } HOOKS[] = {{"PeekMessageA", (void*)hPeek, (void**)&oPeek, 0}, {"GetAsyncKeyState", (void*)hAsync, (void**)&oAsync, 0}, {"GetKeyState", (void*)hKey, (void**)&oKey, 0}, {"GetKeyboardState", (void*)hBoard, (void**)&oBoard, 0}};
static int state() { return g_on | (g_ours ? 2 : 0) | (g_hand ? 4 : 0); } // w in state.xml
static void start(const char* file, void** (*slot)(const char*), void (*poke)(void**, void*), bool (*holds)(int), ULONG_PTR tag, void (*log)(const char*, ...)) {
    snprintf(g_file, sizeof g_file, "%s", file); g_ids = GetTickCount() / 100; /* after a new core the numbers go on above the old ones */ g_holds = holds; g_tag = tag; for (auto& h : HOOKS) if (!(h.slot = slot(h.name))) { log("typing: %s not found, the game's chat line stays in use", h.name); return; }
    for (auto& h : HOOKS) { *h.was = *h.slot; poke(h.slot, h.ours); } g_ready = true;
}
static void watch(HWND w, void (*log)(const char*, ...)) { // from the thread that also ends it
    static bool tried; if (g_hook || tried || !g_ready || !w) return; tried = true; g_hook = SetWindowsHookExA(WH_GETMESSAGE, onQueue, 0, GetWindowThreadProcessId(w, 0)); log(g_hook ? "typing: ready" : "typing: no hook on the message queue (%lu)", GetLastError());
}
static bool stop(void (*poke)(void**, void*)) { if (g_hook) UnhookWindowsHookEx(g_hook); g_hook = 0; if (g_ready) for (auto& h : HOOKS) poke(h.slot, *h.was); g_ready = false; g_on = 0; Sleep(30); for (int i = 0; i < 100 && g_inside; i++) Sleep(10); return !g_inside; } // no call of ours may be under way when the code goes

// ---------- for the UI ----------
static std::string xml(const std::wstring& s) { std::string o; int n = WideCharToMultiByte(CP_UTF8, 0, s.data(), (int)s.size(), 0, 0, 0, 0); std::string u(n, 0); WideCharToMultiByte(CP_UTF8, 0, s.data(), (int)s.size(), &u[0], n, 0, 0); for (char c : u) o += c == '&' ? "&amp;" : c == '<' ? "&lt;" : c == '"' ? "&quot;" : std::string(1, c); return o; }
static unsigned publish() { // the number the UI is given, once the file is there
    static unsigned told; AcquireSRWLockShared(&g_lock); const unsigned r = g_rev; if (r == told) { ReleaseSRWLockShared(&g_lock); return told; } const bool draft = !g_draft.text.empty(); auto n = [](unsigned v) { return std::to_string(v); };
    std::string t = "<T n=\"" + n(r) + "\" v=\"" + n((unsigned)g_on) + "\" c=\"" + n(g_tabs) + "\" s=\"" + n(g_sent) + "\" a=\"" + xml(g_text.substr(0, g_at)) + "\" b=\"" + xml(g_text.substr(g_at)) + "\" i=\"" + n(g_id) + (draft ? "\" d=\"" + n(g_draft.id) : "") + (g_gifts && (g_on || draft || !g_out.empty()) ? "\" m=\"" + xml(g_given) + "\" k=\"" + n(g_gifts) + ";" + g_what : "") + "\" o=\"" + (g_how ? g_how : '-') + "\" r=\"" + std::to_string(g_pages) + "\">\n";
    for (auto& l : g_out) t += "<S n=\"" + n(l.sent) + "\" i=\"" + n(l.id) + "\" h=\"" + (l.how ? l.how : '-') + "\" e=\"" + n(l.tabs) + "\" l=\"" + xml(l.text) + "\"/>\n"; t += "</T>\n"; ReleaseSRWLockShared(&g_lock);
    char tmp[MAX_PATH + 72]; snprintf(tmp, sizeof tmp, "%s.new", g_file); if (FILE* f = fopen(tmp, "wb")) { bool ok = fwrite(t.data(), 1, t.size(), f) == t.size(); if (!fclose(f) && ok && MoveFileExA(tmp, g_file, MOVEFILE_REPLACE_EXISTING)) told = r; } return told;
}
}
