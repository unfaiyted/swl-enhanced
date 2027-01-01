#include <windows.h>
#include <xinput.h>
#include <string.h>
#include <stdio.h>
#include <stdlib.h>
// scripted pad: left stick up + right stick right throughout, one button step every 150 ms
extern "C" DWORD WINAPI XInputGetState(DWORD i, XINPUT_STATE* s) {
    static const DWORD pads = [] { char n[8]; return GetEnvironmentVariableA("FAKE_PADS", n, sizeof n) ? (DWORD)atoi(n) : 1; }(); if (i >= pads) return ERROR_DEVICE_NOT_CONNECTED; // FAKE_PADS: so many of them, all pressed alike
    static DWORD t0 = GetTickCount(), last = t0; DWORD now = GetTickCount(); static bool plain = !GetEnvironmentVariableA("FAKE_PAD", 0, 0) && !GetEnvironmentVariableA("FAKE_DO", 0, 0);
    if (plain) { DWORD who = 0; GetWindowThreadProcessId(GetForegroundWindow(), &who); static bool front; if (!front) { front = who == GetCurrentProcessId(); t0 = now; } else if (now - last > 50) t0 += now - last - 50; } // headless.sh: starts with the game in front, and waits when nobody asked for a while, so a busy computer cannot swallow a press
    last = now; DWORD n = (now - t0) / 150;
    static const WORD step[] = {0,0,0,0,0,0, XINPUT_GAMEPAD_A,0, XINPUT_GAMEPAD_B,0, XINPUT_GAMEPAD_X,0, XINPUT_GAMEPAD_Y,0, XINPUT_GAMEPAD_DPAD_UP,0,
        XINPUT_GAMEPAD_BACK, XINPUT_GAMEPAD_BACK|XINPUT_GAMEPAD_A, 0, XINPUT_GAMEPAD_START,0,0, XINPUT_GAMEPAD_START,XINPUT_GAMEPAD_START,XINPUT_GAMEPAD_START,XINPUT_GAMEPAD_START,0};
    char mode[8]; if (GetEnvironmentVariableA("FAKE_PAD", mode, sizeof mode)) { // open the menu, press down, wait for test/menu.sh, close it, press A, hold R2
        if (*mode == 'f') { // front.sh drives it: buttons, left and right stick sideways in percent, place.sh also R2, look.sh also how long to hang, tilt.sh the right stick up
            static char was[64]; if (HANDLE h = CreateFileA("pad.txt", GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); h != INVALID_HANDLE_VALUE) { char b[64]; DWORD got = 0; if (ReadFile(h, b, 63, &got, 0) && got) { b[got] = 0; strcpy(was, b); } CloseHandle(h); }
            int k = 0, l = 0, r = 0, rt = 0, hang = 0, up = 0; sscanf(was, "%x %d %d %d %d %d", &k, &l, &r, &rt, &hang, &up); if (static bool hung; hang && !hung) { hung = true; Sleep(hang); } // look.sh: the thread that asks us hangs, once
            if (static int shown = 0; k != shown) { shown = k; if (GetEnvironmentVariableA("FAKE_FEEL", 0, 0)) if (FILE* f = fopen("presses.txt", "ab")) { fprintf(f, "%lu %x\n", GetTickCount(), k); fclose(f); } } // clicks.sh: when the core could first see it
            ZeroMemory(s, sizeof *s); s->Gamepad.wButtons = (WORD)k; s->Gamepad.sThumbLX = (SHORT)(l * 327); s->Gamepad.sThumbRX = (SHORT)(r * 327); s->Gamepad.sThumbRY = (SHORT)(up * 327); s->Gamepad.bRightTrigger = rt ? 255 : 0; return 0; }
        if (*mode == 'n' || *mode == '0') return ERROR_DEVICE_NOT_CONNECTED; // desk.sh, launchersheet.sh: nobody has a controller
        if (!strcmp(mode, "unplug") && n >= 20) return ERROR_DEVICE_NOT_CONNECTED;
        if (*mode == 'p' || *mode == 'u') { ZeroMemory(s, sizeof *s); if (n >= 12 && n < 14) s->Gamepad.sThumbLX = 32767; return 0; } // pointer.sh: a short push to the right
        if (*mode == 'l') { ZeroMemory(s, sizeof *s); s->Gamepad.sThumbLY = 32767; const WORD A = XINPUT_GAMEPAD_A, B = XINPUT_GAMEPAD_B; s->Gamepad.bRightTrigger = n >= 22 && n < 25 ? 255 : 0; s->Gamepad.wButtons = n == 20 ? A : n == 23 ? XINPUT_GAMEPAD_X : n == 27 ? B : n == 29 ? A : n == 31 ? B : 0; return 0; } // light.sh: walks all the time
        if (*mode == 'w') { ZeroMemory(s, sizeof *s); s->Gamepad.sThumbLY = 32767; const WORD A = XINPUT_GAMEPAD_A; s->Gamepad.bRightTrigger = n >= 28 && n < 32 ? 255 : 0; s->Gamepad.wButtons = n == 20 ? A : n == 23 ? XINPUT_GAMEPAD_DPAD_DOWN : n == 25 ? A : n == 30 ? XINPUT_GAMEPAD_X : n == 34 ? A : 0; return 0; } // light.sh: the menu for a person, walking all the time
        const WORD BK = XINPUT_GAMEPAD_BACK, ST = XINPUT_GAMEPAD_START; ZeroMemory(s, sizeof *s);
        s->Gamepad.wButtons = n < 6 ? 0 : n < 7 ? BK : n < 8 ? BK | ST : n < 9 ? BK : n < 10 ? 0 : n < 11 ? XINPUT_GAMEPAD_DPAD_DOWN : n < 24 ? 0 : n < 25 ? XINPUT_GAMEPAD_B : n < 27 ? 0 : n < 28 ? XINPUT_GAMEPAD_A : 0;
        if (n >= 30) s->Gamepad.bRightTrigger = 255; return 0;
    }
    ZeroMemory(s, sizeof *s); s->Gamepad.wButtons = n < ARRAYSIZE(step) ? step[n] : 0;
    s->Gamepad.sThumbLY = 32767; s->Gamepad.sThumbRX = 32767;
    if (n >= 28 && n < 33 && !GetEnvironmentVariableA("FAKE_DO", 0, 0)) { s->Gamepad.wButtons = XINPUT_GAMEPAD_LEFT_SHOULDER; if (n > 28) { s->Gamepad.sThumbRX = 0; s->Gamepad.sThumbRY = -32767; } } // L1, then the right stick down: zoom out
    return 0;
}
// rumble.sh: what the motors were told, and when
extern "C" DWORD WINAPI XInputSetState(DWORD i, XINPUT_VIBRATION* v) {
    if (i) return ERROR_DEVICE_NOT_CONNECTED; if (FILE* f = fopen("rumble.txt", "ab")) { fprintf(f, "%lu %d %d\n", GetTickCount(), v->wLeftMotorSpeed / 257, v->wRightMotorSpeed / 257); fclose(f); } return 0;
}
