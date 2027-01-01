// /padreport in the game, and the numbers of this session that only the core knows (session.h). The report itself is made by swlpad_update.exe in the background (report.h), so nothing of it runs in the game; a line in the chat says where it lies. docs/report.md
#pragma once
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string>
#include "addons.h"
#include "session.h"
#include "typing.h"
#include "updater.h"
namespace padreport {
enum { COMMAND = 99 /* as in SwlPadChat.as and SwlPadSmall.as */, PATIENCE = 60000 }; static char g_dir[MAX_PATH + 2]; static volatile LONG g_busy;
static void say(const char* t) { addons::addLine(t, 0); }
static void answer(HANDLE p) { // waits for the program, and then says what it says
    const DWORD w = WaitForSingleObject(p, PATIENCE); DWORD code = 1; if (w == WAIT_OBJECT_0) GetExitCodeProcess(p, &code); char f[MAX_PATH + 48], t[2000] = ""; snprintf(f, sizeof f, "%sswlpad\\reports\\made.txt", g_dir); if (FILE* h = code ? 0 : fopen(f, "rb")) { t[fread(t, 1, sizeof t - 1, h)] = 0; fclose(h); } t[strcspn(t, "\r\n")] = 0;
    const char* n = strrchr(t, '\\'); if (!n) { say(w == WAIT_TIMEOUT ? "The report takes very long. When it is ready it is in the game's folder under swlpad/reports, or on your desktop." : code == updater::BUSY ? "A report is open already, in a window of its own." : "The report could not be made. In the launcher there is a button for it, too."); return; }
    char l[400]; snprintf(l, sizeof l, "Your report is ready: %s, %s. Nothing was sent. /padreport show opens a window with it.", n + 1, strstr(t, "\\swlpad\\reports\\") ? "in the game's folder under swlpad/reports" : "on your desktop"); say(l); }
static DWORD WINAPI work(void* q) { // on a thread of its own: starting a program can take a while, and the game waits for nothing here
    std::string* s = (std::string*)q; const char* words = s->c_str(); while (*words == ' ') words++; const bool show = !_stricmp(words, "show"); wchar_t dir[MAX_PATH] = L""; const DWORD n = GetModuleFileNameW(0, dir, MAX_PATH); if (wchar_t* e = n && n < MAX_PATH ? wcsrchr(dir, L'\\') : 0) *e = 0;
    if (!show && *words) { char f[MAX_PATH + 48]; snprintf(f, sizeof f, "%sswlpad\\reports", g_dir); CreateDirectoryA(f, 0); strcat(f, "\\said.txt"); if (FILE* h = fopen(f, "ab")) { SYSTEMTIME t; GetLocalTime(&t); fprintf(h, "%02d:%02d in the game: %.900s\n", t.wHour, t.wMinute, words); fclose(h); } }
    delete s; DWORD why = 0; HANDLE p = updater::start(dir, &why, show ? L"report show" : L"report game"); addons::say("report: %s", !p ? "swlpad_update.exe did not start" : show ? "its window opens" : "it is made in the background"); if (!p) say("The report could not be made: swlpad/swlpad_update.exe did not start."); else { if (!show) { say("Making a report. It is a file on your computer, and nothing is sent."); answer(p); } CloseHandle(p); }
    InterlockedExchange(&g_busy, 0); HMODULE me = 0; GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, (LPCSTR)work, &me); FreeLibraryAndExitThread(me, 0); }
static void go(const char* words) { // UTF-8; may be empty
    if (InterlockedExchange(&g_busy, 1)) { say("A report is being made already."); return; } HMODULE me = 0; GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, (LPCSTR)work, &me); /* this DLL stays while the thread runs, also if a newer one takes over */ auto* s = new std::string(words); if (HANDLE t = CreateThread(0, 0, work, s, 0, 0)) CloseHandle(t); else { delete s; FreeLibrary(me); g_busy = 0; } }
static bool line(const std::wstring& s) { // a line of our typing bar: a chat command of the game brings nine words at most, here it is all of it, and the game never hears of it
    static const wchar_t C[] = L"/padreport"; const size_t n = wcslen(C); if (_wcsnicmp(s.c_str(), C, n) || (s.size() > n && s[n] != L' ')) return false; char b[1200]; const int k = WideCharToMultiByte(CP_UTF8, 0, s.c_str() + n, -1, b, sizeof b, 0, 0); if (k <= 0) return false; go(b); return true; }
static void start(const char* dir) { snprintf(g_dir, sizeof g_dir, "%s", dir); addons::g_report = go; typing::g_own = line; }
static void update(bool world) { // twice a second
    session::Box* b = session::find(); if (!b) return; 
#ifdef SWLPAD_VERSION
    lstrcpynA(b->version, SWLPAD_VERSION, sizeof b->version);
#endif
    if (!world) return; b->steps |= 1u << session::WORLD; char z[16] = ""; addons::hData(0, "zoneid", z, sizeof z); const DWORD zone = strtoul(z, 0, 10); static bool in; if (!in || (*z && zone != b->zone)) session::mark(b, steps::WORLD, zone); in = true; if (*z) b->zone = zone; }
}
