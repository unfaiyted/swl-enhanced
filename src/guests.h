// Which programs of others have put a DLL into this one: overlays, recorders, virus scanners. They are the cause of many crashes and of slow drawing, and nobody knows that they are there (SWL-601).
// Looked at by the thread that writes our log, lowest priority, 10 s and 5 minutes after the first picture, and again only then: never in a frame of play, and without the lock of Windows' loader, as the list is read from outside (ReadProcessMemory inside of K32EnumProcessModules). The names of those we know are written, others are only counted: a DLL can be called like a person.
#pragma once
#include <windows.h>
#include <stdio.h>
#include <string.h>
namespace guests {
static const char* const KNOWN[] = {"RTSSHooks.dll", "DiscordHook.dll", "graphics-hook32.dll", "nvspcap.dll", "nvcamera32.dll", "ReShade32.dll", "SpecialK32.dll", "GeDoSaTo.dll", "fraps32.dll", "bdcam32.dll", "bdcap32.dll", "dxtory32.dll", "XSplitGameSource32.dll", "Action_x86.dll", "PlayClaw.dll", "owclient.dll", "OWExplorer.dll", "ltc_game32.dll", "ltc_help32.dll", "igo32.dll", "uplay_overlay.dll", "EOSOVH-Win32-Shipping.dll", "ts3overlay_hook_win32.dll", "mumble_ol.dll", "NahimicOSD.dll", "Nahimic2OSD.dll", "AudioDevProps2.dll", "SS2OSD.dll", "AsusGameVisual.dll", "MSIOSD.dll", "RazerGameOverlay.dll", "GalaxyOverlay.dll", "aswhook.dll", "snxhk.dll", "bdhkm32.dll", "atcuf32.dll", "SbieDll.dll", "vorpX.dll", "LosslessScaling.dll", "gameoverlayrenderer.dll"}; // the last one is Steam's own overlay: with Steam it is always there
typedef BOOL (WINAPI *EnumFn)(HANDLE, HMODULE*, DWORD, DWORD*); typedef DWORD (WINAPI *NameFn)(HANDLE, HMODULE, LPSTR, DWORD);
struct Seen { char names[400] = ""; int others = 0, known = 0, steam = 0; };
inline bool look(const char* game, Seen& o) { // game: its folder, with a stroke at the end
    HMODULE k = GetModuleHandleA("kernel32.dll"); auto all = (EnumFn)(void*)GetProcAddress(k, "K32EnumProcessModules"); auto name = (NameFn)(void*)GetProcAddress(k, "K32GetModuleFileNameExA"); if (!all || !name) return false;
    HANDLE me = OpenProcess(PROCESS_QUERY_INFORMATION | PROCESS_VM_READ, FALSE, GetCurrentProcessId()); if (!me) return false; static HMODULE m[600]; DWORD n = 0; char win[MAX_PATH] = "", p[MAX_PATH]; GetWindowsDirectoryA(win, MAX_PATH); const size_t w = strlen(win), g = strlen(game); const bool ok = all(me, m, sizeof m, &n); n /= sizeof *m; if (n > 600) n = 600;
    for (DWORD i = 0; ok && i < n; i++) { const DWORD len = name(me, m[i], p, sizeof p); if (!len || len >= sizeof p) continue; p[sizeof p - 1] = 0; const char* file = strrchr(p, '\\'); file = file ? file + 1 : p; const char* is = 0; for (const char* q : KNOWN) if (!_stricmp(q, file)) is = q;
        if (is) { o.known++; o.steam += is == KNOWN[sizeof KNOWN / sizeof *KNOWN - 1]; const size_t at = strlen(o.names); if (at + strlen(is) + 3 < sizeof o.names) snprintf(o.names + at, sizeof o.names - at, "%s%s", at ? ", " : "", is); } else if ((!w || _strnicmp(p, win, w)) && (!g || _strnicmp(p, game, g))) o.others++; }
    CloseHandle(me); return ok; }
inline int watch(const char* game, DWORD since, void (*log)(const char*, ...)) { // from that thread, every time round: two comparisons. since: ms since the first picture, 0: none yet. Returns how many we know, without Steam's own; -1: nothing new
    static int done; static char was[400]; if (done > 1 || since < (done ? 300000u : 10000u)) return -1; done++; Seen s; if (!look(game, s)) { log("programs inside of this one: not known"); return -1; } if (done > 1 && !strcmp(was, s.names)) return -1; strcpy(was, s.names);
    log("programs inside of this one: %s; %d other DLLs from elsewhere", *s.names ? s.names : "none that we know", s.others); return s.known - s.steam; }
}
