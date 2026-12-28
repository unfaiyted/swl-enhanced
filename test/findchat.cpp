// Does src/chat.h find the chat handler in the installed client? The file is mapped, none of its code runs. usage: findchat.exe <client>
#include "../src/chat.h"
#include "../src/veil.h"
#include "../src/zoom.h"
#include "../src/loot.h"
#include "../src/keep.h"
#include "../src/legacy.h"
#include "../src/early.h"
#include <stdarg.h>
static void tell(const char* f, ...) { va_list a; va_start(a, f); vprintf(f, a); va_end(a); puts(""); }
static void say(const char*, ...) {}
static int limit() { // the table and camera made up here, laid out as the client has them
    static double node[2][9], head[9]; static char table[0x80], *tp = table; static float cam[3] = {5, 0, 12}; auto N = [](double* n) { return (char*)n; }; auto link = [](char* n, int at, void* to) { *(void**)(n + at) = to; };
    char *h = N(head), *a = N(node[0]), *b = N(node[1]); h[zoom::NIL] = 1; link(h, 4, a); link(a, 0, h); link(a, 8, b); link(b, 0, h); link(b, 8, h); *(unsigned*)(b + 16) = zoom::hash(zoom::NAME); *(unsigned*)(a + 16) = *(unsigned*)(b + 16) - 1; *(double*)(b + zoom::VALUE) = 12; *(char**)(table + zoom::MAP + 4) = h;
    zoom::g_log = say; zoom::g_table = &tp; zoom::g_max = cam + 2; double& v = *(double*)(b + zoom::VALUE); int bad = 0; auto ok = [&](const char* w, bool g) { if (!g) { bad = 1; printf("FAIL %s (%g, %g, %g)\n", w, v, cam[2], cam[0]); } };
    zoom::update(200); ok("raised", v == 24 && cam[2] == 24 && cam[0] == 5); zoom::update(200); ok("not twice", v == 24); cam[0] = 20; zoom::update(150); ok("lowered, camera comes along", v == 18 && cam[2] == 18 && cam[0] == 18);
    cam[2] = 0; zoom::update(200); ok("a forced view is left alone", v == 24 && cam[2] == 0); v = 10; cam[2] = 10; zoom::update(200); ok("loaded again", v == 20 && cam[2] == 20); cam[0] = 5; ok("zoom out", zoom::nudge(1) && cam[0] == 6); for (int i = 0; i < 40; i++) zoom::nudge(1); ok("not past the limit", cam[0] == 20); for (int i = 0; i < 60; i++) zoom::nudge(-1); ok("nor too close", cam[0] == 1); cam[2] = 3; ok("not in a forced view", !zoom::nudge(1) && cam[0] == 1); cam[2] = 20; zoom::stop(); ok("put back", v == 10 && cam[2] == 10); if (!bad) puts("ok   limit raised, followed and put back"); return bad;
}
// The sites themselves, with a made-up character: calls go in with the client's register conventions, through our code, and on to the client's own small functions.
#define THISCALL __attribute__((thiscall))
static int g_sets; static keep::Ref* g_set; static bool THISCALL setTarget(void* h, void* dynel, keep::Ref* r, int, int, int, int) { g_sets++; g_set = r; *(keep::Ref**)((char*)h + 0x1C) = r; r->count--; return true; }
static bool THISCALL yes(void*) { return true; } static bool THISCALL no(void*) { return false; } static bool THISCALL yes2(void*, int what, int) { return what == 0x69; }
static void site(void* thunk, void* holder, keep::Ref* r) { int c = (int)holder, d; r->count++; __asm__ volatile("pushl %[r]; pushl %[y]; pushl $0; pushl $0; xorl %%eax,%%eax; call *%[t]" : "+c"(c), "=d"(d) : [r] "S"(r), [y] "D"(r->dynel), [t] "b"(thunk) : "eax", "memory", "cc"); } // esp ends where it was only if the thunk clears four values
static int kept() {
    int bad = 0; auto ok = [&](const char* w, bool g) { if (!g) { bad = 1; printf("FAIL %s\n", w); } }; static void* vt[12]; for (auto& v : vt) v = (void*)no; vt[8] = (void*)setTarget; static char holder[0x40]; *(void***)holder = vt; char d1, d2;
    keep::Ref a = {0xC350, 1, &d1, 5}, b = {0xC350, 2, &d2, 5}, none = {0, 0, 0, 5}; keep::Ref*& now = *(keep::Ref**)(holder + 0x1C); now = &none; keep::g_log = say; keep::g_on = true; auto other = [&](keep::Ref* r) { site((void*)keep::onOther, holder, r); }; auto lost = [&](keep::Ref* r) { site((void*)keep::onLost, holder, r); };
    other(&a); ok("nothing chosen: the reticle picks", now == &a); swlpad_chose(&a); other(&b); ok("chosen: kept from the reticle", now == &a && b.count == 5); lost(&a); ok("chosen: kept when the reticle leaves", now == &a && a.count == 5 && g_sets == 1);
    swlpad_chose(&b); now = &b; other(&a); ok("another choice counts", now == &b); now = &a; other(&b); ok("changed by the game: the reticle again", now == &b); other(&a); ok("and from then on", now == &a && a.count == 5 && b.count == 5);
    swlpad_chose(&a); swlpad_chose(&none); other(&b); ok("let go: the reticle picks", now == &b); keep::g_on = false; swlpad_chose(&a); now = &a; other(&b); ok("off: the reticle picks", now == &b); if (!bad) puts("ok   the chosen enemy is kept"); return bad;
}
static char *g_body, *g_ctl; static void* g_modeObj[1]; static void* THISCALL modeOf(int) { return g_modeObj; }
__attribute__((naked)) static void fakeSetRot() { __asm__("movaps (%edi),%xmm0; movups %xmm0,0xA0(%eax); xorl %ecx,%ecx; xorl %edx,%edx; ret $4"); }
__attribute__((naked)) static void fakeMode() { __asm__("movl %eax,%ecx; jmp *_g_modeFn"); } extern "C" { void* g_modeFn = (void*)modeOf; }
static void* camXform() { return (void*)0x1234; }
static int freeMove() {
    using namespace legacy; int bad = 0; auto near_ = [](float a, float b) { return fabsf(steer::wrap(a - b)) < .01f; }; static char body[0x200], who[0x500], ctl[0x80], holder[0x40], foeBody[0x200], foe[0x40], stat[8]; static void *vtNo[32], *vtStat[16]; for (auto& v : vtNo) v = (void*)no; vtStat[11] = (void*)yes2; static void* vtMode[8]; vtMode[7] = (void*)yes; g_modeObj[0] = vtMode;
    static int one = 1; *(void***)who = vtNo; *(char**)(who + 0x20) = body; *(void***)stat = vtStat; *(void**)(who + 0x420) = stat; *(void**)(who + 0x438) = holder; *(int**)(body + 0x110) = &one; *(int**)(body + 0x124) = &one; *(int*)(ctl + 0x18) = 5; g_ctl = ctl; g_ctrl = &g_ctl;
    keep::Ref r = {0xC350, 7, foe, 5}; *(char**)(foe + 0x20) = foeBody; *(float*)(foeBody + 0x38) = 10; g_mode = (void*)fakeMode; g_setRot = (void*)fakeSetRot; swlpad_moveWas = (void*)camXform; memset(g_cam, 0, 0x100); g_log = say; g_on = true; static int glue; g_glue = &glue;
    float &pan = *(float*)(g_cam + 0x5C), *q = (float*)(body + 0xA0); auto put = [&](float yaw, float p) { steer::quatOf(yaw, q); pan = p; }; auto yaw = [&] { return steer::yawOf(q); };
    struct Out { void* ret; bool flag; bool xmm; }; auto run = [&](bool keys) { Out o; static char frame[0x90]; frame[0x23] = 1; *(float*)(frame + 0x50) = 0; *(float*)(frame + 0x58) = keys; int bp[3] = {0, 0, (int)who}; static float x7[4]; x7[0] = 42; Sleep(16); void* ret; // as at the site: ebp is the client's frame, esp its variables
        __asm__ volatile("movups %[x],%%xmm7; pushl %%ebp; movl %%esp,%%esi; movl %[bp],%%ebp; subl $0x90,%%esp; movl %%esp,%%edi; movl $36,%%ecx; pushl %%esi; leal %[f],%%esi; popl %%edx; rep movsl; movl %%edx,%%esi; call *%%ebx; movb 0x23(%%esp),%%cl; movl %%esi,%%esp; popl %%ebp; movups %%xmm7,%[x]" : "=a"(ret), "=c"(keys), [x] "+m"(x7) : "b"((void*)onMove), [bp] "a"(bp), [f] "m"(frame) : "edx", "esi", "edi", "memory", "cc", "xmm7");
        o.ret = ret; o.flag = (char)(int)keys; o.xmm = x7[0] == 42; return o; };
    auto ok = [&](const char* w, bool g) { if (!g) { bad = 1; printf("FAIL %s (heading %d, camera offset %d)\n", w, deg(yaw()), deg(pan)); } };
    float P = steer::PI; bool k[4]; put(.5f, 1); Out o = run(false); ok("standing: nobody turns", near_(yaw(), .5f) && near_(pan, 1) && !o.flag && o.ret == (void*)0x1234 && o.xmm && *(int*)(g_cam + 0x64) == 1);
    k[0] = false; ok("back: W", walk(0, -1, true, k) && k[0] && !k[1]); for (int i = 0; i < 40; i++) run(true); ok("back: turns to the screen, the camera stays", near_(yaw(), 1.5f + P) && near_(yaw() + pan, 1.5f));
    walk(1, 0, true, k); run(true); ok("turns in steps", !near_(yaw(), 1.5f + P / 2)); for (int i = 0; i < 40; i++) run(true); ok("right", near_(yaw(), 1.5f + P / 2)); pan += .3f; for (int i = 0; i < 9; i++) run(true); ok("follows the camera's way while walking", near_(yaw(), 1.8f + P / 2));
    walk(0, 0, false, k); run(false); float was = yaw(); pan -= 1; run(false); ok("standing: the camera goes round", near_(yaw(), was)); *(int*)(ctl + 0x18) = 4; o = run(true); ok("not aiming: left alone", o.flag); *(int*)(ctl + 0x18) = 5;
    glue = 1; run(false); ok("no last turn to the camera", glue == 3); put(0, 1); g_attacked = true; g_attackAt = GetTickCount(); run(false); ok("attack without a target: the middle of the screen", near_(yaw(), 1) && near_(pan, 0)); *(keep::Ref**)(holder + 0x1C) = &r; run(false); ok("attack with a target elsewhere: still the middle, never the enemy", near_(yaw(), 1) && near_(pan, 0));
    walk(0, -1, true, k); ok("walks on in the stick's way", !k[0] && k[1] && !k[2] && !k[3]); vtStat[11] = (void*)(bool (THISCALL*)(void*, int, int))[](void*, int, int) THISCALL { return false; }; g_attacked = false; walk(0, -1, true, k); run(true); ok("stunned: does not turn", near_(yaw(), 1));
    g_on = false; o = run(true); ok("off: as the game does it", o.flag); if (!bad) puts("ok   free camera"); return bad;
}
// A bag opens: with the controller and while aiming, the call must vanish without a trace; otherwise it must arrive untouched
static int g_left; static bool THISCALL leaveAim(void* c, int to) { g_left++; *(int*)((char*)c + loot::MODE) = to; return true; }
static int lootAim() {
    static char ctrl[0x60]; using loot::swlpad_lootWas; void* was = swlpad_lootWas; swlpad_lootWas = (void*)leaveAim; loot::g_log = say; int bad = 0; auto ok = [&](const char* w, bool g) { if (!g) { bad = 1; printf("FAIL loot: %s\n", w); } };
    auto open = [&](int mode) { *(int*)(ctrl + loot::MODE) = mode; ctrl[loot::OPEN] = 1; g_left = 0; int c = (int)ctrl, d, a, before, after; __asm__ volatile("movl %%esp,%[p]; pushl $0; call *%[t]; movl %%esp,%[q]" : "+c"(c), "=d"(d), "=a"(a), [p] "=&S"(before), [q] "=&D"(after) : [t] "b"((void*)loot::onOpen) : "memory", "cc"); ok("stack", before == after); };
    loot::g_on = true; loot::g_usedAt = GetTickCount(); open(5); ok("aiming goes on", !g_left && !ctrl[loot::OPEN] && ctrl[loot::MODE] == 5); open(0); ok("with a pointer: the game's way", g_left == 1 && ctrl[loot::OPEN] == 1);
    loot::g_usedAt = GetTickCount() - 9000; open(5); ok("with the keyboard: the game's way", g_left == 1 && ctrl[loot::OPEN] == 1 && !ctrl[loot::MODE]); loot::g_on = false; loot::g_usedAt = GetTickCount(); open(5); ok("off", g_left == 1); swlpad_lootWas = was; if (!bad) puts("ok   loot leaves the aim alone"); return bad;
}

// The check of added clips: only our login clip gets the other answer, and no register is touched that the client still needs
static int g_real; extern "C" { __attribute__((used)) void swlpad_realMode() { g_real++; } } __attribute__((naked)) static void realMode() { __asm__("pushl %ecx; call _swlpad_realMode; popl %ecx; movl $4,%eax; xorl %edx,%edx; ret"); }
static int guarded() {
    int bad = 0; auto ok = [&](const char* w, bool g) { if (!g) { bad = 1; printf("FAIL login clip: %s\n", w); } }; void* was = early::swlpad_guardWas; early::swlpad_guardWas = (void*)realMode; static char m[0x130];
    auto ask = [&](const char* name) { memset(m, 0, sizeof m); strcpy(m + 0x24, name); *(int*)(m + 0x34) = (int)strlen(name); int a, d, b = 77, s = (int)m, D = 88; __asm__ volatile("call *%%eax" : "=a"(a), "=d"(d), "+b"(b), "+S"(s), "+D"(D) : "0"((void*)early::onGuard) : "ecx", "memory", "cc"); ok("registers", b == 77 && s == (int)m && D == 88 && !d); return a; };
    ok("let in", ask("SwlPadLogin") == 0 && !g_real); ok("others refused", ask("SwlPadLogix") == 4 && ask("SwlPadLog") == 4 && ask("SwlPadLoginX") == 4 && ask("Other") == 4 && ask("") == 4 && g_real == 5); early::swlpad_guardWas = was; if (!bad) puts("ok   only our login clip is let in"); return bad;
}
// The game's chat window goes undrawn, with the client's own functions behind the places: they are called for something of another class, which is hidden the client's way, and for the chat window, which is not.
static float drawn(void* fn, void* view, float depth) { float o; int c = (int)view, a, d; int di; __asm__ volatile("movl %%esp,%%esi; pushl $0; pushl $0; pushl %[z]; call *%[f]; subl %%esp,%%esi" : "=t"(o), "+c"(c), "=a"(a), "=d"(d), "=S"(di) : [z] "D"(*(int*)&depth), [f] "b"(fn) : "memory", "cc"); return di ? -1 : o; }
static bool asked(void* fn, void* view) { int c = (int)view, a, d, di; __asm__ volatile("movl %%esp,%%esi; pushl $0; pushl $0; pushl $0; call *%[f]; subl %%esp,%%esi" : "+c"(c), "=a"(a), "=d"(d), "=S"(di) : [f] "b"(fn) : "memory", "cc", "xmm0"); return !di; }
static int unseen(char* b) {
    int bad = 0; auto ok = [&](const char* w, bool g) { if (!g) { bad = 1; printf("FAIL %s\n", w); } }; if (!veil::find((HMODULE)b)) { puts("CHAT WINDOW NOT FOUND"); return 1; } for (auto& c : veil::g_calls) printf("found: chat window site %08lx\n", (unsigned long)((char*)c.at - b));
    patch::U8 was[veil::SITES][5]; for (int i = 0; i < veil::SITES; i++) memcpy(was[i], veil::g_calls[i].at, 5); static char view[0x600]; static void* other[1]; *(void**)view = other; *(int*)(view + 0xB8) = 1; *(float*)(view + 0x31C) = 0; *(float*)(view + 0x320) = 1; // hidden by the client, and out of reach of the mouse
    veil::g_log = say; veil::g_tried = veil::g_found = true; veil::set(true); for (auto& c : veil::g_calls) ok("led through", patch::target(c.at) == 0 && c.at + 5 + *(int*)(c.at + 1) == c.to);
    LONG n = veil::swlpad_veiled; ok("another part: the client's own function", drawn((void*)veil::onDraw, view, 2.5f) == 2.5f && asked((void*)veil::onHit, view) && veil::swlpad_veiled == n);
    *(void**)view = veil::swlpad_chatWindow; *(int*)(view + 0xB8) = 0; ok("the chat window: not drawn", drawn((void*)veil::onDraw, view, 7.f) == 7.f && veil::swlpad_veiled == n + 1); ok("the chat window: not hit", asked((void*)veil::onHit, view));
    veil::update(true, 1000); for (DWORD t = 1000; t < 4900; t += 100) { veil::swlpad_veiled++; veil::update(true, t); } ok("unseen while it is needed", veil::g_on); for (DWORD t = 4900; t < 6000; t += 100) { veil::swlpad_veiled++; veil::update(true, t); } ok("shown if it stays", !veil::g_on); veil::told(); veil::update(true, 7000); ok("and unseen again for the next line", veil::g_on);
    for (DWORD t = 7000; t < 20000; t += 100) { if (t % 3000 < 1300) veil::swlpad_veiled++; veil::update(true, t); } ok("opened now and then", veil::g_on); veil::stop(); for (int i = 0; i < veil::SITES; i++) ok("put back", !memcmp(was[i], veil::g_calls[i].at, 5)); void** t = chat::findNote((HMODULE)b); if (t) printf("found: answers table %08lx\n", (unsigned long)((char*)t - b)); ok("answers", t); if (!bad) puts("ok   the chat window is unseen"); return bad;
}
int main(int c, char** v) {
    char* b = c > 1 ? (char*)LoadLibraryExA(v[1], 0, DONT_RESOLVE_DLL_REFERENCES) : 0; if (!b) { printf("cannot map it: %lu\n", GetLastError()); return 1; }
    auto nt = (IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew); auto& d = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_BASERELOC]; DWORD by = (DWORD)b - 0x400000, o; // mapped this way its addresses are left as built, so adjust them here
    VirtualProtect(b, nt->OptionalHeader.SizeOfImage, PAGE_EXECUTE_READWRITE, &o); auto s = IMAGE_FIRST_SECTION(nt); for (int i = 0; i < nt->FileHeader.NumberOfSections; i++) VirtualProtect(b + s[i].VirtualAddress, s[i].Misc.VirtualSize, PAGE_EXECUTE_READWRITE, &o);
    for (char *p = b + d.VirtualAddress, *e = p + d.Size; p < e;) { auto r = (IMAGE_BASE_RELOCATION*)p; if (!r->SizeOfBlock) break; WORD* w = (WORD*)(r + 1); for (DWORD i = 0; i < (r->SizeOfBlock - 8) / 2; i++) if (w[i] >> 12 == IMAGE_REL_BASED_HIGHLOW) *(DWORD*)(b + r->VirtualAddress + (w[i] & 0xFFF)) += by; p += r->SizeOfBlock; }
    void** t = chat::find((HMODULE)b); printf(t ? "found: table %08lx, handler %08lx\n" : "NOT FOUND\n", t ? (unsigned long)((char*)(t - 2) - b) : 0, t ? (unsigned long)((char*)*t - b) : 0); bool z = zoom::find((HMODULE)b); printf(z ? "found: zoom table %08lx, limit %08lx\n" : "ZOOM NOT FOUND\n", z ? (unsigned long)((char*)zoom::g_table - b) : 0, z ? (unsigned long)((char*)zoom::g_max - b) : 0); 
    keep::g_log = legacy::g_log = tell; bool k = keep::find((HMODULE)b); if (k) for (auto& c : keep::g_calls) printf("found: keep site %08lx\n", (unsigned long)((char*)c.at - b)); else puts("KEEP NOT FOUND");
    bool y = legacy::find((HMODULE)b); if (y) printf("found: move site %08lx, camera %08lx, position %08lx\n", (unsigned long)((char*)legacy::g_call.at - b), (unsigned long)(legacy::g_cam - b), legacy::g_pos ? (unsigned long)((char*)legacy::g_pos - b) : 0); else puts("MOVE NOT FOUND");
    if (k && y) { patch::Call* all[] = {keep::g_calls, keep::g_calls + 1, keep::g_calls + 2, &legacy::g_call}; for (auto c : all) { patch::U8 was[5]; memcpy(was, c->at, 5); if (!patch::lead(*c) || c->at + 5 + *(int*)(c->at + 1) != c->to) { puts("FAIL led through"); k = false; } patch::undo(*c); if (memcmp(was, c->at, 5)) { puts("FAIL put back"); k = false; } } } // only in this mapped copy
    loot::g_log = tell; bool l = loot::find((HMODULE)b); if (l) printf("found: loot site %08lx\n", (unsigned long)((char*)loot::g_call.at - b)); else puts("LOOT NOT FOUND");
    early::g_log = tell; bool e1 = early::findGuard((HMODULE)b), e2 = early::findState((HMODULE)b), e3 = early::findSteam((HMODULE)b); auto rel = [&](const void* p) { return (unsigned long)((char*)p - b); }; if (e1) printf("found: check of added clips %08lx\n", rel(early::g_call.at)); else puts("CHECK OF ADDED CLIPS NOT FOUND"); if (e2) printf("found: login state %08lx\n", rel(early::g_session)); else puts("LOGIN STATE NOT FOUND"); if (e3) printf("found: Steam flag %08lx\n", rel(early::g_steam)); else puts("STEAM FLAG NOT FOUND");
    if (e1) { patch::U8 was[5]; memcpy(was, early::g_call.at, 5); if (!patch::lead(early::g_call) || early::g_call.at + 5 + *(int*)(early::g_call.at + 1) != early::g_call.to) { puts("FAIL led through"); e1 = false; } patch::undo(early::g_call); if (memcmp(was, early::g_call.at, 5)) { puts("FAIL put back"); e1 = false; } }
    int bad = unseen(b) | !e1 | !e2 | !e3 | guarded() | !l | lootAim() | limit() | !t | !z | !k | !y | !legacy::g_pos; if (k && y) bad |= kept() | freeMove(); puts(bad ? "FAIL findchat" : "PASS findchat"); return bad;
}
