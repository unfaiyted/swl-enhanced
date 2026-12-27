// Contract between the permanent loader (faultrep.dll) and the hot-swappable core (swlpad_core.dll).
#pragma once
#include <windows.h>
struct IDXGISwapChain;
enum { SWLPAD_ABI = 1 }; // bump when either struct changes; a mismatched core is refused
struct Host { int abi; const char* dir; void (*log)(const char*, ...); volatile DWORD* lastRecentre; };
struct Core {
    int abi; const char* build; ULONG_PTR tag;   // tag marks our injected events
    void (*present)(IDXGISwapChain*);            // draw, before the real Present
    bool (*holds)(int vk);                       // is the pad holding this key?
    bool (*stop)();                              // release keys, end threads; false = unsafe to unload
};
typedef const Core* (*StartFn)(const Host*);     // exported as "swlpad_start"
