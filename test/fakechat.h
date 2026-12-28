// The client's chat window as src/veil.h and src/chat.h look for it: the same bytes around the places they touch, made to run, with something behind them that counts.
#define FAKECLASS(id, name, count, ...) static struct { void* a; void* b; char n[sizeof name + 4]; } id##Type __attribute__((used)) = {0, 0, name}; static struct { DWORD sig, off, cd; void* type; void* h; } id##Loc __attribute__((used)) = {0, 0, 0, &id##Type, 0}; static struct { void* loc; void* f[count]; } id##Table __attribute__((used)) = {&id##Loc, {__VA_ARGS__}};
static int g_drew[2], g_hits[2], g_noted, g_depth; static char g_views[2][0x400] __attribute__((aligned(16))); // 0 the chat window, 1 something else
extern "C" { void fk_draw(); void fk_hit(); void fk_note(); void fk_show(void* view, float depth); void fk_click(void* view);
    __attribute__((used)) void __cdecl fk_drew(char* v) { g_drew[v == g_views[1]]++; } __attribute__((used)) void __cdecl fk_wasHit(char* v) { g_hits[v == g_views[1]]++; } __attribute__((used)) void __cdecl fk_noted() { g_noted++; } }
FAKECLASS(fcWindow, ".?AVChatWindow_c@@", 4) FAKECLASS(fcNode, ".?AVChatWindowNode_c@@", 12, 0, 0, 0, 0, 0, 0, 0, (void*)fk_note)
#define ENDS "popl %edi; popl %esi; popl %ebx; movl %ebp,%esp; popl %ebp; "
__asm__(".text\n.balign 16\n_fk_draw: .byte 0x55,0x8B,0xEC,0x83,0xE4,0xF8,0x83,0xEC,0x1C,0x0F,0x57,0xC0,0x53,0x8B,0xD9,0x83,0xBB,0xB8,0,0,0,0,0x56,0x57,0xF3,0x0F,0x11,0x44,0x24,0x18,0x0F,0x8F,0,0,0,0; pushl %ebx; call _fk_drew; popl %ecx; jmp 9f\n"
    ".org _fk_draw+0x198,0x90\n call _fk_draw\n.org _fk_draw+0x1B5,0x90\n call _fk_draw\n.org _fk_draw+0x24C,0x90\n call _fk_draw\n.org _fk_draw+0x269,0x90\n call _fk_draw\n9: flds 8(%ebp); " ENDS "ret $12; .fill 32,1,0x90\n"
    ".balign 16\n_fk_hit: .byte 0x55,0x8B,0xEC,0x83,0xEC,0x40,0x53,0x56,0x8B,0xF1,0xF3,0x0F,0x10,0x86,0x1C,3,0,0,0x33,0xDB,0x0F,0x2F,0x86,0x20,3,0,0,0x57; pushl %esi; call _fk_wasHit; popl %ecx; jmp 9f\n.org _fk_hit+0xE0,0x90\n call _fk_hit\n9: " ENDS "ret $12; .fill 64,1,0x90\n"
    ".globl _fk_show\n_fk_show: pushl %ebp; movl %esp,%ebp; pushl %ebx; pushl %esi; movl 8(%ebp),%esi; movss 12(%ebp),%xmm0; subl $0x208,%esp; movl %esp,%ebx; movl %esi,0x104(%ebx); movb $0,9(%ebp); pushl $0; .byte 0x6A,0,0x51,0x8B,0x8B,4,1,0,0,0xF3,0x0F,0x11,4,0x24; call _fk_draw; .byte 0xDD,0xD8,0x80,0x7D,9,0,0x74,0x3C; .fill 0x3C,1,0x90; addl $0x208,%esp; popl %esi; popl %ebx; popl %ebp; ret\n"
    "_fk_show2: .byte 0x0F,0x57,0xC0,0x6A,0,0x6A,1,0x51,0x8B,0xCE,0xF3,0x0F,0x11,4,0x24; call _fk_draw; .byte 0xDD,0xD8,0xB8; .long 0; ret\n"
    ".globl _fk_click\n_fk_click: pushl %edi; movl 8(%esp),%edi; subl $0x60,%esp; movl %edi,0x18(%esp); .byte 0x8B,0x44,0x24,0x18,0x8B,0x48,0x6C,0x52,0x8B,0x54,0x24,0x44,0x51,0x52,0x8B,0xCF; call _fk_hit; .byte 0x85,0xFF,0x74,5; .fill 5,1,0x90; addl $0x60,%esp; popl %edi; ret\n"
    ".balign 16\n_fk_note: .byte 0x55,0x8B,0xEC,0x83,0xE4,0xF8,0x83,0xEC,0x54,0xA1; .long _fk_cookie; .byte 0x33,0xC4,0x89,0x44,0x24,0x50,0x8B,0x55,8,0x53,0x56,0x8B,0xD9,0x57,0x8D,0x4C,0x24,0x40; call _fk_noted; " ENDS "ret $8; .fill 0x60,1,0x90\n");
static char g_tabNode[0x100];
static void chatNote(const char* t) { char s[0x1C]; put(s, 0, t); typedef void (__attribute__((thiscall)) *Fn)(void*, void*, int); (*(Fn* volatile*)g_tabNode)[7](g_tabNode, s, 1); }
static void chatFrame(DWORD n) { // the window is drawn and asked for the mouse all the time, as if it were open
    static bool set; static int was = -1; if (!set) { set = true; *(void**)g_views[0] = fcWindowTable.f; *(void**)g_views[1] = fcNodeTable.f + 9; *(float*)(g_views[0] + 0x320) = 1; *(void**)g_tabNode = fcNodeTable.f; put(g_tabNode, 0x30, "Answers"); put(g_tabNode, 0x4C, "x"); }
    if (GetFileAttributesA("closed.txt") != INVALID_FILE_ATTRIBUTES) { was = -1; return; }
    int d = g_drew[0], h = g_hits[0]; for (int i = 0; i < 2; i++) { fk_show(g_views[i], 3.f); fk_click(g_views[i]); } int now = (g_drew[0] - d) + 2 * (g_hits[0] - h); if (now != was) { was = now; printf("chat window %s%s\n", now & 1 ? "drawn" : "unseen", now & 2 ? ", takes the mouse" : ", lets clicks through"); }
    static bool told; if (n > 3000 && !told) { told = true; chatNote("You are not in that channel"); }
}
static void chatEnd() { printf("others drawn %d hit %d, answers passed on %d\n", g_drew[1], g_hits[1], g_noted); }
