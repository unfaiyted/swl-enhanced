// What addons/follow/site.h looks for, with the client's bytes: what /follow writes, the question "do you follow somebody?" once a frame, the walking, and the list of everybody known. The walking here goes along one line, 6 m a second.
// follow.txt drives it: start, alone (nobody to find), them <x>, wall 0|1, load 0|1 (the client asks no more), jump <x>, away and back (the front), end.
extern "C" { char fkf_me[0x200] __attribute__((aligned(16))), fkf_you[0x200] __attribute__((aligned(16))), fkf_node[0x20], fkf_who[0x30], *fkf_end = fkf_node + 0x1C; int fkf_flag, fkf_a, fkf_b, fkf_one = 1; float fkf_out __attribute__((used)) = 625, fkf_near __attribute__((used)) = 6.25f; void fkf_frame(char*); extern unsigned char fkf_step[] __asm__("_fkf_step"), fkf_cmd[] __asm__("_fkf_cmd");
    static bool fkf_wall, fkf_alone, fkf_done; static int fkf_asked;
    __attribute__((used)) void __cdecl fkf_find(int* id, char** out) { fkf_asked++; *out = id[0] == 0xC350 && id[1] == 42 && !fkf_alone ? fkf_node : fkf_end; }
    __attribute__((used)) void __cdecl fkf_walk(char* v) { float &x = *(float*)(v + 0x38), d = *(float*)(fkf_you + 0x38) - x; static DWORD was; DWORD n = GetTickCount(); float s = (n - was) * .006f; was = n; if (s > .3f) s = .1f; if (d * d > 625) *(int*)(v + 0x1F0) = *(int*)(v + 0x1F4) = 0; else if (d * d >= 6.25f && !fkf_wall) x += d > 0 ? s : -s; } }
__asm__(".text\n.balign 16\n_fkf_look: movl 4(%esp),%ecx; pushl %ecx; pushl %eax; call _fkf_find; addl $8,%esp; movl $7,%ecx; movl $7,%edx; ret $4\n.skip 16,0xCC\n"
    ".balign 16\n_fkf_ask: .byte 0xBA,1,0,0,0,0x33,0xC9,0x84,0x15; .long _fkf_flag; .byte 0x75,0x12,0x09,0x15; .long _fkf_flag; .byte 0x89,0x0D; .long _fkf_a; .byte 0x89,0x0D; .long _fkf_b; .byte 0x56,0x8B,0x35; .long _fkf_b; .byte 0x39,0xB0,0xF4,1,0,0,0x75,0x12,0x8B,0x35; .long _fkf_a; .byte 0x39,0xB0,0xF0,1,0,0,0x75,4,0x33,0xC0,0x5E,0xC3,0x8B,0xC2,0x5E,0xC3\n.skip 16,0xCC\n"
    ".balign 16\n.globl _fkf_step\n_fkf_step: .byte 0x55,0x8B,0xEC,0x83,0xE4,0xF0,0x8B,0x86,0x10,1,0,0,0x81,0xEC,0x98,0,0,0,0x83,0x38,1,0x53,0x57,0x74,0x3A; movl $0,0x1F0(%esi); movl $0,0x1F4(%esi); popl %edi; popl %ebx; movl %ebp,%esp; popl %ebp; ret\n"
    ".org _fkf_step+0x53\n.byte 0x81,0xBE,0xF0,1,0,0,0x50,0xC3,0,0,0x75,0xBA,0x8D,0x44,0x24,0x2C,0x50,0x8D,0x86,0xF0,1,0,0,0xE8; .long _fkf_look-(.+4); .byte 0x8B,0x44,0x24,0x2C,0x3B,0x05; .long _fkf_end; .byte 0x74,0x9E,0x8B,0x58,0x14,0x85,0xDB,0x74,0x97,0x8B,0x43,0x20,0xF3,0x0F,0x10,0x40,0x40,0x0F,0x16,0x40,0x38; pushl %esi; call _fkf_walk; addl $4,%esp; popl %edi; popl %ebx; movl %ebp,%esp; popl %ebp; ret\n"
    ".org _fkf_step+0xC9\n.byte 0x0F,0x2F,0x05; .long _fkf_out\n.org _fkf_step+0xEE\n.byte 0xF3,0x0F,0x10,0x05; .long _fkf_near\n.skip 32,0xCC\n"
    ".balign 16\n.globl _fkf_frame\n_fkf_frame: pushl %esi; movl 8(%esp),%esi; .byte 0x8B,0xC6,0xE8; .long _fkf_ask-(.+4); .byte 0x84,0xC0,0x74,5,0xE8; .long _fkf_step-(.+4); .byte 0xF3,0x0F,0x10,0x46,0x38; popl %esi; ret\n"
    ".balign 16\n.globl _fkf_cmd\n_fkf_cmd: .byte 0x8B,0x43,0x20,0x8B,0x4C,0x24,0x18,0x8B,0x11,0x89,0x90,0xF0,1,0,0,0x8B,0x49,4,0x89,0x88,0xF4,1,0,0,0xC3\n.skip 16,0xCC\n");
static bool g_follows; static void followStart(bool moved) {
    g_follows = true; *(int**)(fkf_me + 0x110) = &fkf_one; *(char**)(fkf_node + 0x14) = fkf_who; *(char**)(fkf_who + 0x20) = fkf_you; *(float*)(fkf_you + 0x38) = 10; if (moved) { DWORD o; VirtualProtect(fkf_cmd + 11, 1, PAGE_EXECUTE_READWRITE, &o); fkf_cmd[11] = 0xF8; }
}
static void followFrame(HWND h, DWORD n) {
    float &x = *(float*)(fkf_me + 0x38), &y = *(float*)(fkf_you + 0x38); int* id = (int*)(fkf_me + 0x1F0); static bool load, was, told; static float old; static DWORD at;
    if (FILE* q = fopen("follow.txt", "rb")) { char w[16] = ""; float v = 0; int k = fscanf(q, "%15s %f", w, &v); fclose(q); if (k > 0) { remove("follow.txt"); fkf_alone = false;
        if (!strcmp(w, "start")) { id[0] = 0xC350; id[1] = 42; } else if (!strcmp(w, "alone")) fkf_alone = true; else if (!strcmp(w, "them")) y = v; else if (!strcmp(w, "wall")) fkf_wall = v; else if (!strcmp(w, "load")) load = v; else if (!strcmp(w, "jump")) x = v; else if (!strcmp(w, "away")) SetForegroundWindow(GetDesktopWindow()); else if (!strcmp(w, "end")) fkf_done = true; else if (!strcmp(w, "back")) SetForegroundWindow(h); } }
    if (GetAsyncKeyState('W') & 0x8000) id[0] = id[1] = 0; // a key to walk
    if (!load) { fkf_frame(fkf_me); fkf_frame(fkf_you); } bool on = id[0]; if (on != was) { was = on; told = false; at = n; printf(on ? "follows\n" : "nobody\n"); }
    if (fabsf(x - old) > .001f) { old = x; at = n; told = false; } else if (on && !told && n - at > 400) { told = true; printf("stands %.1f from them\n", y - x); }
}
