// texts: the client keeps every text of the game twice, 395,025 of them in English: as it is in the file, and cut into pieces for display (words, marks, what is to be filled in). It cuts each one while loading, though hardly any is ever shown. This cuts a text only when it is first asked for.
//  - Loading: the one call of the cutter in the client's function that takes in a text (0x567F4F). Here the text gets a mark instead, in two bytes of its entry that the client leaves unused (+0x7A). If it was cut before, or anything about it is not as expected, the client's cutter does its work at once.
//  - Asking: all 15 places that want a text go through one function (0x568980), which at its end makes ready what was encrypted (0x568EAF), so "only when wanted" is the client's own idea. We come right after that: a text with the mark is cut there, by the client's cutter with the client's own three values, and then handed out as always.
//  - Several threads: one lock, held only while one text is cut (some microseconds). The mark goes last, so whoever does not see it finds a finished text; that takes no lock.
//  - What is left out needs the second place until the game ends. So both small pieces of code live in memory of their own, which is never given back: Perf may be switched off or replaced meanwhile. The next copy finds it again (Room::magic).
//  - Only from the start: cut texts cannot be told from needed ones. If the client has its texts already, nothing is changed.
//  - Not covered: a tool of the makers, a server that sends texts anew ([+0x14C]), hands them out by another way. It is not there in the game as it is sold.
// Outside the game: test/findtexts.h, with all texts of the installed game
#pragma once
extern "C" { extern char swlpad_textsFrom[], swlpad_textsAsk[], swlpad_textsTake[], swlpad_textsTo[]; }
namespace tweak { namespace texts {
using patch::U8; typedef unsigned U; enum : U { MAGIC = 0x31545854 }; enum { CODE = 0x1000, THREADS = 8 };
struct Room { U magic; void *made, *cut, *enter, *leave; U held, letters, done, doneLetters; unsigned long long ticks; U most, unused; struct { U id, n; } who[THREADS]; CRITICAL_SECTION lock; }; // made: the client's function for encrypted ones. held: with a mark so far; ticks: of the processor, for all cuts and the longest. The last of who: all other threads
static_assert(offsetof(Room, held) == 20 && offsetof(Room, ticks) == 40 && offsetof(Room, most) == 48 && offsetof(Room, who) == 56 && offsetof(Room, lock) == 120, "the code below counts on it");
#define TEXTS_ROOM(r) "call 1f; 1: popl " r "; andl $0xFFFF0000," r "; "
__attribute__((naked, used)) static void code() { __asm__(
    ".globl _swlpad_textsFrom, _swlpad_textsAsk, _swlpad_textsTake, _swlpad_textsTo; _swlpad_textsFrom: "
    "_swlpad_textsAsk: pushl %ecx; " TEXTS_ROOM("%edx") "call *4(%edx); popl %ecx; cmpw $0x5AC7,0x7A(%ecx); jne 9f; " // the entry in ecx, a key in eax. The client's own changes eax, ecx and edx as well
    "pushl %ebx; pushl %esi; pushl %edi; movl %ecx,%esi; " TEXTS_ROOM("%ebx") "leal 120(%ebx),%eax; pushl %eax; call *12(%ebx); "
    "cmpw $0x5AC7,0x7A(%esi); jne 8f; cmpb $0,0x78(%esi); jne 8f; cmpl $0,0x24(%esi); jne 7f; " // somebody else was faster; still encrypted; cut already
    "rdtsc; movl %eax,%edi; movl (%esi),%edx; xorl %eax,%eax; 2: cmpb $0,(%edx,%eax); je 3f; incl %eax; jmp 2b; 3: incl 28(%ebx); addl %eax,32(%ebx); pushl %eax; pushl 0x74(%esi); pushl %edx; movl %esp,%eax; pushl %eax; leal 8(%esi),%eax; pushl %eax; call *8(%ebx); addl $12,%esp; " // text, size, length
    "rdtsc; subl %edi,%eax; addl %eax,40(%ebx); adcl $0,44(%ebx); cmpl %eax,48(%ebx); jae 4f; movl %eax,48(%ebx); "
    "4: movl %fs:0x24,%eax; leal 56(%ebx),%edx; movl $7,%ecx; 5: cmpl %eax,(%edx); je 6f; cmpl $0,(%edx); jne 1f; movl %eax,(%edx); jmp 6f; 1: addl $8,%edx; decl %ecx; jnz 5b; 6: incl 4(%edx); "
    "7: movw $0,0x7A(%esi); 8: leal 120(%ebx),%eax; pushl %eax; call *16(%ebx); popl %edi; popl %esi; popl %ebx; 9: ret; "
    "_swlpad_textsTake: movl 4(%esp),%eax; movl 8(%esp),%edx; cmpl $0,0x1C(%eax); jne 2f; movl (%edx),%ecx; cmpl %ecx,-8(%eax); jne 2f; movl 4(%edx),%ecx; cmpl %ecx,0x6C(%eax); jne 2f; " // what is needed later must be in the entry
    "movw $0x5AC7,0x72(%eax); movl 8(%edx),%ecx; " TEXTS_ROOM("%edx") "lock; incl 20(%edx); lock; addl %ecx,24(%edx); ret $8; 2: movw $0,0x72(%eax); " TEXTS_ROOM("%edx") "jmp *8(%edx); _swlpad_textsTo: "); }
static patch::Call g_take, g_ask; static void* g_cut; static U8** g_all; static Room* g_room; static bool g_on; static LONGLONG g_t0; static unsigned long long g_c0;
static Room* roomOf(void* to) { MEMORY_BASIC_INFORMATION m; auto r = (Room*)((DWORD)to & 0xFFFF0000); return to && VirtualQuery(r, &m, sizeof m) && m.State == MEM_COMMIT && m.AllocationBase == r && m.Type == MEM_PRIVATE && r->magic == MAGIC && (U8*)to == (U8*)r + CODE + (swlpad_textsAsk - swlpad_textsFrom) ? r : 0; }
static bool find() {
    using namespace patch; HMODULE m = client(); g_room = 0; U8* take = only(m, "8B 0E 2B C2 8B 55 0C 89 45 F8 8D 45 F0 50 83 C6 08 56 89 4D F0 89 55 F4 E8"); U8* ask = only(m, "8D 78 14 8B 44 24 34 8B CF E8 ?? ?? ?? ?? 8B 44 24 1C 85 C0 74 04 8B 0F 89 08"); U8* all = only(m, "8B 4B 48 2B 4B 44 F7 C1 FC FF FF FF 75 07 8B C3 E8 ?? ?? ?? ?? 8B 45 14"); U8* last = only(m, "A1 ?? ?? ?? ?? 85 C0 75 20 68 50 01 00 00 E8 ?? ?? ?? ?? 83 C4 04 85 C0 74 08 50 E8 ?? ?? ?? ?? EB 02 33 C0 A3 ?? ?? ?? ?? 8B 4D 08 6A 00 51 6A 64");
    if (!take || !ask || !all || !last || !same(take + 29, "5E 5B 8B E5 5D C2 14 00")) return false;
    U8* c = ask + 9; void* made = target(c); if (!made && *c == 0xE8) if (Room* r = roomOf(c + 5 + *(int*)(c + 1)); r && inside(r->made)) { g_room = r; made = r->made; } // an earlier copy of us
    U8 *cut = target(take + 24), *f = (U8*)made; if (!cut || !f || !same(f, "55 8B EC 83 EC 10 56 8B F1 80 7E 78 00 57 8B F8 74 48 83 7F 10 14 75 42 8B 46 74 8B 0E 50 51") || !same(f + 0x3F, "8B 56 74 2B C7 89 45 FC 8D 45 F4 50 83 C6 08 56 89 4D F4 89 55 F8 E8") || target(f + 0x55) != cut) return false; // the client's own way for encrypted ones: same cutter, same three values
    if (!same(cut, "55 8B EC 83 E4 F0 81 EC 84 01 00 00 53 8B 5D 08 56 8B 75 0C 57 B0 23") || !same(cut + 0x20, "8D 43 1C C7 43 68 01 00 00 00 8B 08")) return false;
    g_all = *(U8***)(last + 1); if (!inside(g_all)) return false; g_cut = cut; U8* code = g_room ? (U8*)g_room + CODE : 0; g_take = {take + 24, code ? code + (swlpad_textsTake - swlpad_textsFrom) : 0, cut}; g_ask = {c, code, made}; return true;
}
static bool found() { static bool looked, ok; if (!looked) { looked = true; ok = find(); } return ok; }
static bool loaded() { U8* a = *(U8* volatile*)g_all; return a && *(U8* volatile*)(a + 0x48) != *(U8* volatile*)(a + 0x44); } // the client's own question before the first text
static bool can(char* why, int size) { if (!found()) { snprintf(why, size, "this client is not as expected"); return false; } if (loaded() || (g_room && memcmp((U8*)g_room + CODE, swlpad_textsFrom, swlpad_textsTo - swlpad_textsFrom))) { snprintf(why, size, g_room ? "the texts wait already, since the start" : "the texts are loaded already"); return false; } snprintf(why, size, "the texts are not loaded yet"); return true; }
static bool room() { // the piece of memory for both. It stays until the game ends
    if (g_room) return true; auto r = (Room*)VirtualAlloc(0, 0x2000, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE); if (!r) return false; DWORD o; r->made = g_ask.was; r->cut = g_cut; r->enter = (void*)EnterCriticalSection; r->leave = (void*)LeaveCriticalSection; InitializeCriticalSectionAndSpinCount(&r->lock, 4000); U8* code = (U8*)r + CODE; memcpy(code, swlpad_textsFrom, swlpad_textsTo - swlpad_textsFrom);
    if (!VirtualProtect(code, 0x1000, PAGE_EXECUTE_READ, &o)) { VirtualFree(r, 0, MEM_RELEASE); return false; } FlushInstructionCache(GetCurrentProcess(), code, 0x1000); r->magic = MAGIC; g_ask.to = code + (swlpad_textsAsk - swlpad_textsFrom); g_take.to = code + (swlpad_textsTake - swlpad_textsFrom); g_room = r; return true;
}
static bool set(bool on) {
    if (on) { if (!room()) return false; LARGE_INTEGER t; QueryPerformanceCounter(&t); g_t0 = t.QuadPart; g_c0 = __rdtsc(); if (!patch::lead(g_ask)) return false; if (patch::lead(g_take)) return true; patch::undo(g_ask); return false; } // first the place that cuts, then the one that leaves it
    bool ok = patch::undo(g_take); if (g_room->held == g_room->done) ok = patch::undo(g_ask) && ok; return ok; // nobody is ever in the DLL itself. While texts wait, the second place stays
}
// What one text costs when it is cut, pools included, from test/findtexts.h: a fixed part and one for each letter
enum { EACH = 146, LETTER = 1 };
static int tell(char* o, int size) {
    auto& r = *g_room; if (!r.held) return snprintf(o, size, "%s", loaded() ? "came too late: the texts were loaded already" : "the texts are not loaded yet"); LARGE_INTEGER t, f; QueryPerformanceCounter(&t); QueryPerformanceFrequency(&f); double gone = (double)(t.QuadPart - g_t0) * 1e3 / f.QuadPart, tick = gone > 0 ? (__rdtsc() - g_c0) / gone : 1e6; U left = r.held - r.done, main = 0, draw = 0; for (auto& w : r.who) if (w.id && w.id == g_main) main += w.n; else if (w.id && w.id == g_render) draw += w.n;
    return snprintf(o, size, "%u of %u texts were wanted and cut, the others spare about %u MB; all cuts together %.1f ms, the longest %.2f; main thread %u, drawing thread %u, others %u", r.done, r.held, (U)(((unsigned long long)left * EACH + (unsigned long long)(r.letters - r.doneLetters) * LETTER) >> 20), r.ticks / tick, r.most / tick, main, draw, r.done - main - draw);
}
} }
