// Does src/parked.h find its places in the installed client, does the client really stand still without it, and does it go on with it? The file is mapped, and only the client's functions around its queue of orders run, with memory of ours. usage: findparked.exe <client>
#include <windows.h>
#include <stdio.h>
#include <stdarg.h>
#include <string>
#include "../src/parked.h"
static int bad; static void ck(const char* n, bool ok) { printf("%s %s\n", ok ? "ok  " : "FAIL", n); bad |= !ok; } static char g_said[600]; static void say(const char* f, ...) { va_list a; va_start(a, f); vsnprintf(g_said, sizeof g_said, f, a); va_end(a); printf("     %s\n", g_said); }
enum { N = 100 }; struct Order { void** table; char a[4]; volatile LONG uses; char b[0x44]; DWORD flags; char c[0x40]; int number; }; static_assert(offsetof(Order, flags) == 0x50 && offsetof(Order, uses) == 8);
static Order g_order[N]; static char g_manager[0x300], g_part[0xA0], g_file[0x110]; alignas(128) static char g_rep[0x400]; static int g_got[N * 2]; static volatile LONG g_sent, g_pages; static int g_last; // the order that brings the file
static void* __fastcall page(void*) { g_pages++; return calloc(1, 0x200); } static void __fastcall unpage(void*, void*, void* p) { g_pages--; free(p); } static void* g_queue[3] = {0, (void*)page, (void*)unpage};
static bool __fastcall takes(void*, void*, Order* o) { g_got[g_sent] = o->number; InterlockedIncrement(&g_sent); InterlockedDecrement(&o->uses); if (o->number == g_last) *(LONG*)(g_part + 0x90) = 1; return true; } static void* g_table[16]; static void* g_source = g_table;
extern "C" { void *swlpad_tOrder, *swlpad_tOpen, *swlpad_tManager; } __attribute__((naked)) static void __cdecl order(Order*) { __asm__("pushl %ebx; pushl %esi; pushl %edi; pushl 16(%esp); movl _swlpad_tManager,%esi; call *_swlpad_tOrder; popl %edi; popl %esi; popl %ebx; ret"); }
static volatile LONG g_done; static DWORD WINAPI waits(void*) { bool r = ((bool (__stdcall*)(void*))swlpad_tOpen)(g_file); g_done = r ? 1 : 2; return 0; }
static HANDLE begin(int already, int orders) { // so many orders were sent off in this frame already, then these come, the last one for our file, and somebody waits for it
    memset(g_part, 0, sizeof g_part); memset(g_file, 0, sizeof g_file); *(void**)(g_file + 0xFC) = g_part; *(LONG*)(g_file + 0xF8) = 1; g_sent = g_done = 0; *(LONG*)(g_manager + 0x8C) = already; g_last = orders - 1; for (int i = 0; i < orders; i++) { g_order[i] = {}; g_order[i].table = g_table; g_order[i].uses = 2; g_order[i].number = i; order(&g_order[i]); } return CreateThread(0, 0, waits, 0, 0, 0); }
static bool right(int n) { bool ok = g_sent == n; for (int i = 0; i < n; i++) ok = ok && g_got[i] == i && g_order[i].uses == 1; return ok; } // each once, in their order, and nobody holds one too many or too few
int main(int c, char** v) { setvbuf(stdout, 0, _IONBF, 0);
    char* b = c > 1 ? (char*)LoadLibraryExA(v[1], 0, DONT_RESOLVE_DLL_REFERENCES) : 0; if (!b) { printf("FAIL cannot map it: %lu\n", GetLastError()); return 1; }
    auto nt = (IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew); auto dir = nt->OptionalHeader.DataDirectory; DWORD by = (DWORD)b - 0x400000, o; auto s = IMAGE_FIRST_SECTION(nt);
    for (int i = 0; i < nt->FileHeader.NumberOfSections; i++) VirtualProtect(b + s[i].VirtualAddress, s[i].Misc.VirtualSize, PAGE_EXECUTE_READWRITE, &o);
    for (char *p = b + dir[IMAGE_DIRECTORY_ENTRY_BASERELOC].VirtualAddress, *e = p + dir[IMAGE_DIRECTORY_ENTRY_BASERELOC].Size; p < e;) { auto r = (IMAGE_BASE_RELOCATION*)p; if (!r->SizeOfBlock) break; WORD* w = (WORD*)(r + 1); for (DWORD i = 0; i < (r->SizeOfBlock - 8) / 2; i++) if (w[i] >> 12 == IMAGE_REL_BASED_HIGHLOW) *(DWORD*)(b + r->VirtualAddress + (w[i] & 0xFFF)) += by; p += r->SizeOfBlock; }
    for (auto d = (IMAGE_IMPORT_DESCRIPTOR*)(b + dir[IMAGE_DIRECTORY_ENTRY_IMPORT].VirtualAddress); d->Name; d++) if (!_stricmp(b + d->Name, "kernel32.dll")) for (DWORD *n = (DWORD*)(b + d->OriginalFirstThunk), *t = (DWORD*)(b + d->FirstThunk); *n; n++, t++) if (!(*n >> 31)) *t = (DWORD)GetProcAddress(GetModuleHandleA("kernel32.dll"), b + *n + 2);
    std::string was(b + s[0].VirtualAddress, s[0].Misc.VirtualSize); auto same = [&] { return !memcmp(was.data(), b + s[0].VirtualAddress, was.size()); };
    bool found = parked::find((HMODULE)b); ck("the wait, the round that sends off, and the store of files are found", found); if (!found) return 1; printf("     manager at %lx, the wait's sleep at %lx\n", (DWORD)parked::g_manager - by, (DWORD)parked::g_at - by);
    using patch::U8; U8* park = patch::only((HMODULE)b, "55 8B EC 83 E4 F8 51 8B 45 08 8B 48 50 C1 E9 03 57 F6 C1 01 75 4D 8B 96 8C 00 00 00 83 FA 64"); swlpad_tOpen = b + 0xBC2280 - 0x400000; ck("the client's own function that sends off or parks", park != 0); if (!park) return 1; swlpad_tOrder = park; swlpad_tManager = g_manager;
    *(void**)(g_manager + 0xD0) = g_queue; *(void**)(g_manager + 0xD4) = g_rep; *(int*)(g_rep + 0x100) = 8; g_table[11] = (void*)takes; static void* sources[1] = {&g_source}; *(void**)(g_manager + 0x34) = sources; *(int*)(g_manager + 0x38) = 1; *parked::g_manager = g_manager;

    HANDLE t = begin(0, 3); ck("few orders in a frame: all sent off at once, the file comes", WaitForSingleObject(t, 2000) == WAIT_OBJECT_0 && right(3)); CloseHandle(t);
    t = begin(101, 40); ck("more than 100 before it: the client parks them and stands still, nothing is sent off in 1.5 s", WaitForSingleObject(t, 1500) == WAIT_TIMEOUT && !g_sent && !g_done);
    // on while it already stands: its loop has the old sleep in a register, so this one it cannot see. The queue is emptied by hand
    while (parked::send(g_manager)) {} ck("sent off by the client's two functions, each once and in order, it goes on", WaitForSingleObject(t, 2000) == WAIT_OBJECT_0 && right(40)); CloseHandle(t);

    parked::begin(say, (HMODULE)b); ck("switched on", parked::g_on && !same()); DWORD at = GetTickCount(); t = begin(101, 90); ck("with ours: the same goes on by itself", WaitForSingleObject(t, 3000) == WAIT_OBJECT_0 && right(90)); printf("     90 parked orders, %lu ms\n", GetTickCount() - at); CloseHandle(t); parked::update(); ck("and is said", strstr(g_said, "90 orders") != 0);
    t = begin(0, 5); ck("few orders: as ever", WaitForSingleObject(t, 2000) == WAIT_OBJECT_0 && right(5)); CloseHandle(t);
    { g_last = -1; memset(g_part, 0, sizeof g_part); g_done = 0; t = CreateThread(0, 0, waits, 0, 0, 0); Sleep(100); parked::stop(); bool quiet = patch::quiet(); ck("switched off while somebody waits: the client's code is as before, and nobody is in ours", quiet && same()); Sleep(100); ck("who still waits sleeps on by the client's own sleep", !g_done); *(LONG*)(g_part + 0x90) = 1; ck("and goes on when its file is there", WaitForSingleObject(t, 2000) == WAIT_OBJECT_0); CloseHandle(t); }
    ck("no page of the queue too many", g_pages <= 8); printf(bad ? "FAIL\n" : "PASS\n"); ExitProcess(bad);
}
