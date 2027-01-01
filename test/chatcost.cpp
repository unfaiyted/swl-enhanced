// What the chat costs the client's thread and the one that reads the controller, in a raid's fight: 150 lines a second for 20 seconds, the files really written. Not part of the tests, as it measures times:
// Built by hand: toolchain/bin/i686-w64-mingw32-clang++ -O2 -static -o build/chatcost.exe test/chatcost.cpp -lwinmm -luser32, then run with Wine. Numbers in docs/performance.md.
#include <windows.h>
#include <stdio.h>
#include <algorithm>
#include <vector>
#include "../src/chat.h"
#ifndef NATIVE
#define NATIVE , false
#endif
static double us() { static LARGE_INTEGER f; if (!f.QuadPart) QueryPerformanceFrequency(&f); LARGE_INTEGER c; QueryPerformanceCounter(&c); return c.QuadPart * 1e6 / f.QuadPart; }
static volatile bool over; static std::vector<double> pads; static void nolog(const char*, ...) {}
static DWORD WINAPI pad(void*) { while (!over) { double a = us(); chat::publish(GetTickCount() NATIVE); pads.push_back(us() - a); Sleep(4); } return 0; }
static void tell(const char* what, std::vector<double>& v) { std::sort(v.begin(), v.end()); double sum = 0; for (double x : v) sum += x; printf("%-34s %6u times, %8.1f us a second, middle %6.1f, 99%% %6.1f, 99.9%% %6.1f, longest %7.1f us\n", what, (unsigned)v.size(), sum / 20, v[v.size() / 2], v[v.size() * 99 / 100], v[v.size() * 999 / 1000], v.back()); }
int main() {
    timeBeginPeriod(1); pads.reserve(20000); static std::vector<double> adds; adds.reserve(4000); DeleteFileA("cost_all.xml"); chat::start("cost.xml", "cost_all.xml", nolog);
#ifndef OLD
    if (!chat::g_thread) { chat::g_wake = CreateEventA(0, FALSE, FALSE, 0); chat::g_thread = CreateThread(0, 0, chat::writer, 0, 0, 0); SetThreadPriority(chat::g_thread, THREAD_PRIORITY_BELOW_NORMAL); } // there is no client here whose chat could be found
#endif
    for (int i = 0; i < 900; i++) chat::add(i % 3 ? "Combat" : "General", i % 3 ? "ChatGroupIncoming" : "ChatGroupVicinity", "Somebody", "a line of some length, as they are in a fight, with a name and 1234 points", "");
    HANDLE t = CreateThread(0, 0, pad, 0, 0, 0); const double begin = us(); for (int i = 0; i < 3000; i++) { while (us() - begin < i * 1e6 / 150) Sleep(1); double a = us(); chat::add(i % 9 ? "Combat" : "Group", i % 9 ? "ChatGroupIncoming" : "ChatgroupTeam", "Somebody", "a line of some length, as they are in a fight, with a name and 1234 points", ""); adds.push_back(us() - a); }
    over = true; WaitForSingleObject(t, INFINITE); tell("the client's thread, each line", adds); tell("the controller's thread, each look", pads); return 0;
}
