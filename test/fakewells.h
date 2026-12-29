// What src/wells.h looks for, with the client's bytes: the click on a well of its map, the loop over the wells you have found, the way to travel and its price. The last two are really called.
extern "C" { char fk_wellCookie[4] __attribute__((used)); void* fkw_world; char fkw_me[0x500], fk_travelBox[0x200]; extern unsigned char fk_clickAt[] __asm__("_fkw_click");
    __attribute__((used)) void __cdecl fk_travelled(void* box, int* id) { printf("travel %d %d, box %s, thread %s\n", id[0], id[1], box == fk_travelBox ? "right" : "wrong", GetCurrentThreadId() == GetWindowThreadProcessId(GetForegroundWindow(), 0) ? "right" : "wrong"); }
    __attribute__((used)) void* __fastcall fkw_player(void*, void*) { return fkw_me; } }
__asm__(".text\n.balign 16\n_fkw_go: .byte 0x55,0x8B,0xEC,0x83,0xE4,0xF8,0x81,0xEC,0x8C,0,0,0,0xA1; .long _fk_wellCookie; .byte 0x33,0xC4,0x89,0x84,0x24,0x88,0,0,0,0x53,0x8B,0x5D,8,0x56,0x8B,0xB3,0x78,1,0,0; pushl 12(%ebp); pushl %ebx; call _fk_travelled; addl $8,%esp; popl %esi; popl %ebx; movl %ebp,%esp; popl %ebp; ret $8\n"
    ".org _fkw_go+0x12F\n.byte 0x8B,0x40,0x0C,0x50; .byte 0xE8; .long _fkw_price-(.+4)\n.balign 16\n.skip 32,0xCC\n"
    "_fkw_price: .byte 0x55,0x8B,0xEC,0x83,0xEC,0x58,0xA1; .long _fk_wellCookie; .byte 0x33,0xC5,0x89,0x45,0xF8,0x53,0x8B,0x5D,8,0x56,0x57,0x53,0x8D,0x45,0xDC,0x68,1,0,0,0; addl $8,%esp; movl %ebx,%eax; subl $2780,%eax; popl %edi; popl %esi; popl %ebx; movl %ebp,%esp; popl %ebp; ret\n.balign 16\n"
    ".globl _fkw_click\n_fkw_click: .byte 0x8B,0x0D; .long _fkw_world; .byte 0x8B,0x11,0x8B,0x42,0x10,0xFF,0xD0,0x8B,0xF0,0x8B,0x8E,0x48,4,0,0,0x80,0xB9,0x6C,1,0,0,0,0x0F,0x84,0,0,0,0\n"
    ".org _fkw_click+0x4B\n.byte 0x8B,0x87,0,4,0,0,0x8B,0x48,0x10,0x8B,0x50,0x14,0x89,0x54,0x24,0x18,0x83,0xF9,7,0x0F,0x85\n.org _fkw_click+0x6C\n.byte 0x8B,0x8E,0x48,4,0,0,0x50,0x51,0x89,0x54,0x24,0x3C,0xE8; .long _fkw_go-(.+4)\n.skip 32,0xCC\n"
    ".balign 16\n_fkw_loop: .byte 0x8B,0x9E,0x90,3,0,0,0x8B,0x4C,0x24,0x18,0x3B,0x99,0x94,3,0,0,0x0F,0x84,0,0,0,0,0x83,0x7B,0x1C,0,0x0F,0x84,0,0,0,0,0x80,0x7B,0x25,0,0xF3,0x0F,0x10,0x43,0x10\n.org _fkw_loop+0x395\n.byte 0x83,0xC3,0x28,0x3B,0x99,0x94,3,0,0\n.skip 16,0xCC\n");
static bool g_wells;
static void wellsStart(bool moved) { // three wells, one of them only for killers of players; the second place in the list has no number, as an empty one
    static char list[4 * 0x28]; static void* vt[5]; static void* obj = vt; vt[4] = (void*)fkw_player; fkw_world = &obj; auto put = [&](int i, unsigned id, float x, float z, bool red) { char* w = list + i * 0x28; *(float*)(w + 0x10) = x; *(float*)(w + 0x14) = 5; *(float*)(w + 0x18) = z; *(unsigned*)(w + 0x1C) = id; w[0x25] = red; };
    put(0, 7001, 320.25f, 330, false); put(2, 7002, 520, 610.5f, false); put(3, 7003, 9, 8, true); *(char**)(fkw_me + 0x390) = list; *(char**)(fkw_me + 0x394) = list + sizeof list; *(char**)(fkw_me + 0x448) = fk_travelBox; fk_travelBox[0x16C] = 1;
    if (moved) { DWORD o; VirtualProtect(fk_clickAt + 0x5D, 1, PAGE_EXECUTE_READWRITE, &o); fk_clickAt[0x5D] = 8; }
}
static void wellsKey(WPARAM w) { if (w == 'Q') { fk_travelBox[0x16C] ^= 1; printf("travelling %s\n", fk_travelBox[0x16C] ? "on" : "off"); } }
