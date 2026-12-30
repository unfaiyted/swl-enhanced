// XInput, whichever version is there. Shared by the core and the part for the launcher.
#pragma once
#include <windows.h>
#include <xinput.h>
struct XPad {
    typedef DWORD (WINAPI *GetFn)(DWORD, XINPUT_STATE*); typedef DWORD (WINAPI *SetFn)(DWORD, XINPUT_VIBRATION*); GetFn get = 0; SetFn set = 0;
    void load(void (*log)(const char*, ...)) {
        const char* names[] = {"xinput1_4.dll","xinput1_3.dll","xinput9_1_0.dll"};
        for (auto n : names) if (HMODULE m = LoadLibraryA(n)) if ((get = (GetFn)GetProcAddress(m, "XInputGetState"))) { set = (SetFn)GetProcAddress(m, "XInputSetState"); log("using %s", n); break; }
        if (!get) log("no XInput available");
    }
};
