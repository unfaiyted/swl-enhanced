// fetch: the call for an address goes where the operand in the client's code says, with a made-up function in the place of Windows'. For test/findperf.cpp
namespace fetchtest {
namespace F = tweak::fetching; static volatile LONG g_asked, g_slow = 60, g_none; static DWORD g_first = 0x0100000A; static DWORD g_from; static volatile LONG g_beside;
__attribute__((force_align_arg_pointer)) static F::Host* WINAPI ask(const char* name) { // as Windows does it: one answer for each thread, good until its next question
    static thread_local F::Host h; static thread_local DWORD at[2]; static thread_local char* list[3]; static thread_local char* none; static thread_local char own[64]; InterlockedIncrement(&g_asked); if (GetCurrentThreadId() != g_from) InterlockedIncrement(&g_beside); Sleep(g_slow); if (g_none || !strncmp(name, "none", 4)) { SetLastError(11001); return 0; }
    at[0] = g_first; at[1] = 0x0200000A; list[0] = (char*)&at[0]; list[1] = (char*)&at[1]; list[2] = 0; none = 0; snprintf(own, sizeof own, "%s", name); h = {own, &none, 2, 4, list}; return &h;
}
static F::Host* call(const char* name) { return ((F::Ask)**(void***)F::g_at)(name); } // what the client's instruction does
static bool good(F::Host* h, DWORD first) { return h && h->name && h->aliases && !h->aliases[0] && h->kind == 2 && h->length == 4 && h->list[0] && *(DWORD*)h->list[0] == first && h->list[1] && *(DWORD*)h->list[1] == 0x0200000A && !h->list[2]; }
static volatile LONG g_in; static DWORD WINAPI late(void*) { InterlockedExchange(&g_in, 1); return good(call("late.test"), g_first); } // somebody who asks while the switch goes off
}
static bool fetchTest(char*) {
    using namespace fetchtest; bool all = true; char o[600]; auto say = [&](const char* w, bool ok) { printf("%s fetch: %s\n", ok ? "ok  " : "FAIL", w); all &= ok; }; if (!F::can(o, sizeof o)) return say("the client's places", false), false;
    void* had = *F::g_was; *F::g_was = (void*)fetchtest::ask; DWORD f = F::FRESH, k = F::KEEP, a = F::AGAIN, t = F::TURN; g_from = GetCurrentThreadId(); g_asked = g_beside = g_none = 0; g_slow = 60; g_first = 0x0100000A; auto took = [](const char* n, F::Host*& h) { double s = F::now(); h = call(n); return F::now() - s; }; F::Host* h;
    say("off: the client's way each time", *F::g_sleep == 100 && good(call("a.test"), g_first) && good(call("a.test"), g_first) && g_asked == 2);
    F::FRESH = 60000; F::KEEP = 120000; F::AGAIN = 200; F::TURN = 20; say("on", F::set(true) && *F::g_sleep == 1); g_asked = 0; double first = took("a.test", h); bool ok = good(h, g_first) && first >= 50; double then = took("A.test", h); say("the first question waits, the second does not", ok && good(h, g_first) && then < 30 && g_asked == 1);
    ok = !call("none.test") && GetLastError() == 11001 && !call("none.test") && g_asked == 3; say("no answer is not kept, and the error stays", ok); std::string big(200, 'x'); ok = call(big.c_str()) && call(big.c_str()) && g_asked == 5; say("a name that is too long goes the client's way", ok);
    F::Host* one = call("a.test"); ok = true; for (int i = 0; i < 10; i++) ok &= good(call("a.test"), g_first); say("an answer holds while others are given", ok && good(one, g_first));
    g_beside = 0; g_first = 0x0300000A; F::FRESH = 100; for (int i = 0; i < 300 && !good(call("a.test"), 0x0300000A); i++) Sleep(10); say("asked anew beside it, and the new address is given", g_beside > 0 && good(call("a.test"), 0x0300000A));
    g_none = 1; Sleep(700); double still = took("a.test", h); say("our own question fails: the last answer stays, at once", good(h, 0x0300000A) && still < 30); F::KEEP = 300; Sleep(500); say("but not when it is too old", !call("a.test")); g_none = 0;
    F::FRESH = 60000; F::KEEP = 120000; ok = true; for (int i = 0; i < 12; i++) { char n[16]; snprintf(n, sizeof n, "n%d.test", i); g_slow = 1; ok &= good(call(n), g_first); Sleep(20); } LONG before = g_asked; ok &= good(call("n11.test"), g_first) && g_asked == before; ok &= good(call("n0.test"), g_first) && g_asked == before + 1; say("more names than there is room for: the oldest goes", ok);
    F::tell(o, sizeof o); printf("     %s\n", o); say("no name in what it says", !strstr(o, ".test"));
    g_slow = 400; g_in = 0; HANDLE th = CreateThread(0, 0, late, 0, 0, 0); while (!g_in) Sleep(1); Sleep(50); double s = F::now(); ok = F::set(false); s = F::now() - s; DWORD r = 0; WaitForSingleObject(th, 5000); GetExitCodeThread(th, &r); CloseHandle(th); say("off while somebody waits for an answer: only after he has it", ok && r == 1 && s > 200 && !F::g_work);
    g_slow = 0; before = g_asked; ok = good(call("n11.test"), g_first) && g_asked == before + 1 && *F::g_sleep == 100 && *F::g_at == (void*)F::g_was && !F::g_thread; say("off: as before", ok); F::FRESH = f; F::KEEP = k; F::AGAIN = a; F::TURN = t; *F::g_was = had; return all;
}
