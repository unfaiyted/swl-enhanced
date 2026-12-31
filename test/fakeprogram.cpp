// Stands in for ClientPatcher.exe and the game's program in test/update.sh; which one it is, its name says. The launcher: the first time it starts the update as our panel does, waits for "ready" and closes. The second time (opened again) it notes that and stays a moment, or not (FAKE_OPEN=gone), or 15 seconds (stays).
// FAKE_LAUNCHER: "game" starts the game when it closes, "slow" closes three seconds late, "holds" leaves something behind that keeps swlpad_core.dll open
#include "../src/updater.h"
static void note(const char* s) { if (FILE* f = fopen("said.txt", "a")) { fprintf(f, "%s\n", s); fclose(f); } }
static void run(const wchar_t* c) { wchar_t t[200]; wcscpy(t, c); STARTUPINFOW s = {}; s.cb = sizeof s; PROCESS_INFORMATION p; if (CreateProcessW(0, t, 0, 0, FALSE, 0, 0, 0, &s, &p)) { CloseHandle(p.hThread); CloseHandle(p.hProcess); } else note("could not start"); }
int WINAPI wWinMain(HINSTANCE me, HINSTANCE, LPWSTR args, int) {
    wchar_t n[MAX_PATH], d[MAX_PATH]; GetModuleFileNameW(0, n, MAX_PATH); wcscpy(d, n); *wcsrchr(d, L'\\') = 0; SetCurrentDirectoryW(d); if (wcsstr(n, L"SecretWorldLegends")) { note("game"); Sleep(4000); return 0; }
    if (!wcscmp(args, L"hold")) { HANDLE h = CreateFileW(L"swlpad_core.dll", GENERIC_READ, FILE_SHARE_READ, 0, OPEN_EXISTING, 0, 0); note(h == INVALID_HANDLE_VALUE ? "not held" : "held"); Sleep(5000); return 0; }
    char how[16] = "", open[16] = ""; GetEnvironmentVariableA("FAKE_LAUNCHER", how, 16); GetEnvironmentVariableA("FAKE_OPEN", open, 16);
    if (GetEnvironmentVariableA("FAKE_SECOND", 0, 0)) { note("opened"); if (!strcmp(open, "gone")) return 0; HWND w = CreateWindowW(L"STATIC", L"launcher", WS_OVERLAPPEDWINDOW | WS_VISIBLE, 0, 0, 200, 100, 0, 0, me, 0); (void)w; Sleep(!strcmp(open, "stays") ? 15000 : 5000); return 0; }
    SetEnvironmentVariableA("FAKE_SECOND", "1"); HANDLE began = CreateEventA(0, TRUE, FALSE, "Local\\swlpad-update-began"), ready = CreateEventA(0, TRUE, FALSE, "Local\\swlpad-update-ready"); DWORD why = 0; HANDLE p = updater::start(d, &why); if (!p) { note("no start"); return 1; }
    HANDLE h[] = {ready, p}; if (WaitForSingleObject(began, 20000)) note("did not begin"); if (WaitForMultipleObjects(2, h, FALSE, 60000) != WAIT_OBJECT_0) { note("unready"); return 0; } note("ready"); if (!strcmp(how, "slow")) Sleep(3000); if (!strcmp(how, "game")) run(L"SecretWorldLegendsDX11.exe"); if (!strcmp(how, "holds")) { SetEnvironmentVariableA("FAKE_SECOND", 0); run(L"ClientPatcher2.exe hold"); Sleep(700); } note("closed"); return 0;
}
