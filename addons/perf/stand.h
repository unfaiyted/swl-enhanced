// While a thread of ours has stopped another one, the game may not begin to end: ending kills all other threads first, ours too, and then nobody lets the stopped one go on. If that is the very one that ends the game, the game never closes.
// Windows and Wine take the loader's lock before they kill anybody. So whoever stops a thread takes that lock first and gives it back once the thread runs again. Does not wait for it: if somebody has it, ok is false. Tried out in test/findexit.cpp: without this, 21 of 40 made-up processes did not end, with it none.
#pragma once
#include <windows.h>
namespace stand {
struct Safe {
    bool ok = false; ULONG_PTR key = 0; typedef LONG (WINAPI *Take)(ULONG, ULONG*, ULONG_PTR*); typedef LONG (WINAPI *Give)(ULONG, ULONG_PTR);
    static Take take() { static Take f = (Take)(void*)GetProcAddress(GetModuleHandleA("ntdll.dll"), "LdrLockLoaderLock"); return f; } static Give give() { static Give f = (Give)(void*)GetProcAddress(GetModuleHandleA("ntdll.dll"), "LdrUnlockLoaderLock"); return f; } // found before anything stands
    Safe(int tries = 1) { for (;;) { ULONG got = 0; ok = take() && give() && take()(2, &got, &key) >= 0 && got == 1; if (ok || --tries < 1) return; Sleep(50); } } // 2: only if it is free
    void over() { if (ok) give()(0, key); ok = false; } ~Safe() { over(); } Safe(const Safe&) = delete;
};
}
