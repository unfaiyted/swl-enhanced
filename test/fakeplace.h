// What src/place.h looks for: the client's way to its controller of input modes, and "give up the circle, if there is one". The circle itself as the client has it: a key brings it up, or gives it up if it is there; the left button sets it down when let go within half a second.
extern "C" { char fk_modes[0xD0]; char* fk_modesAt __attribute__((used)) = fk_modes; void fk_endPlace(); extern unsigned char fk_endAt[] __asm__("_fk_endPlace");
    __attribute__((used)) void __cdecl fk_ended(char* c) { *(int*)(c + 0x1C) = 0; printf("given up, thread %s\n", GetCurrentThreadId() == GetWindowThreadProcessId(GetForegroundWindow(), 0) ? "right" : "wrong"); } }
__asm__(".text\n.balign 16\n_fk_noRef: ret\n.balign 16\n_fk_getModes: .byte 0x55,0x8B,0xEC,0x83,0xE4,0xF8,0x83,0xEC,8,0x83,0x3D; .long _fk_modesAt; .byte 0,0x56,0x57,0x75,0; movl 8(%ebp),%eax; movl _fk_modesAt,%ecx; movl %ecx,(%eax); popl %edi; popl %esi; movl %ebp,%esp; popl %ebp; ret\n"
    ".balign 16\n_fk_close: pushl %ecx; call _fk_ended; popl %ecx; ret\n"
    ".balign 16\n.globl _fk_endPlace\n_fk_endPlace: .byte 0x55,0x8B,0xEC,0x51,0x8D,0x45,0xFC,0x57,0x50; call _fk_getModes; .byte 0x8B,0x7D,0xFC,0x83,0xC4,4,0x83,0x7F,0x1C,4,0x75,7,0x8B,0xCF; call _fk_close; call _fk_noRef; .byte 0x5F,0x8B,0xE5,0x5D,0xC3\n");
static bool g_places; static void placeStart(bool moved) { g_places = true; if (moved) { DWORD o; VirtualProtect(fk_endAt + 23, 1, PAGE_EXECUTE_READWRITE, &o); fk_endAt[23] = 5; } }
static void placeMessage(UINT m, WPARAM w) {
    int& mode = *(int*)(fk_modes + 0x1C); static DWORD down; if (m == WM_KEYDOWN && w == 'Q') { mode = mode ? 0 : 4; printf(mode ? "circle\n" : "circle lost\n"); }
    if (m == WM_LBUTTONDOWN) down = GetTickCount(); if (m == WM_LBUTTONUP && mode) { if (GetTickCount() - down < 500) { mode = 0; printf("placed\n"); } else printf("dragged\n"); }
}
