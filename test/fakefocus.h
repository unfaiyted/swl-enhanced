// The client's own chat line and its keyboard, as src/focus.h looks for them, for test/typing.sh. FAKE_FOCUS: "yes" has the places in the client, "other" a client that looks different, so only the line itself is there.
// Enter, / and R open the line, Enter and Escape close it; "wrote: <line>" goes to the output. nochat.txt: Enter opens nothing. FAKE_LATE: the line has the keyboard only so many ms after its key. button.txt: a button of a Flash window has it. end.txt: the game ends
#pragma once
#include <string>
extern "C" { __attribute__((used)) char* fk_focus[4]; __attribute__((used)) char* fk_all; __attribute__((used)) unsigned char fk_flash[4]; extern unsigned char fk_kbWho[]; }
#define WORD_(s) "; .long _fk_focus+" #s "; .byte "
__asm__(".text\n.balign 16\n_fk_kbNone: ret\n.balign 16\n_fk_kbLock: .byte 0x55,0x8B,0xEC,0x51,0x53,0x8B,0x5D,8,0x56,0x8B,0x37,0xC7,3,0,0,0,0,0x85,0xF6,0x74,0x3A; call _fk_kbNone; .byte 0x8B,7,0x33,0xF6,0x39,0x70,0x10,0x74,0x11,0x8B,0x4F,4; .fill 32,1,0x90\n"
    ".balign 16\n.globl _fk_kbWho\n_fk_kbWho: .byte 0x55,0x8B,0xEC,0x53,0x8B,0x5D,8,0x56,0x8B,0x35" WORD_(0) "0x57,0x33,0xFF,0x85,0xF6,0x74,0x7C; call _fk_kbNone; .byte 0xA1" WORD_(0) "0x33,0xF6,0x39,0x70,0x10,0x74,0x15,0x8B,0x0D" WORD_(4) "0xE8,0,0,0,0,0x84,0xC0,0x74,6,0x8B,0x3D" WORD_(4) "0x90\n"
    ".org _fk_kbWho+0x91,0x90\n.byte 0x8B,0x0D" WORD_(8) "0xA1" WORD_(12) "0x3B,0xC8,0x74,0x16,0x2B,0xC1,0xC1,0xF8,3,0x53,0x8D,0x7C,0xC1,0xF8; call _fk_kbLock; ret\n"
    ".balign 16\n_fk_kbTurn: .byte 0x55,0x8B,0xEC,0x83,0xE4,0xF8,0xA1; .long _fk_focus; .byte 0x83,0xEC,0x1C,0x53,0x8A,0x5D,0x0C,0x56,0x57,0x88,0x1D; .long _fk_flash; .byte 0x85,0xC0,0x74,0x11,0x84,0xDB,0x74,0x11,0x6A,0,0x6A,4,0x6A,0x15,0x50,0xFF,0x15; .long 0; ret\n" // the byte, which every text sets: pre.12 took it for Flash
    ".balign 16\n_fk_kbGive: .byte 0x55,0x8B,0xEC,0x53,0x8A,0x5D,8,0x56,0x88,0x99,0x94,0,0,0,0x8B,0x35; .long _fk_all; .byte 0x57,0x85,0xF6,0x74,0x55,0x8D,0x7E,4\n.org _fk_kbGive+0x42,0x90\n.byte 0x84,0xDB,0x74,0x17,0x8B,0x8E,0xDC,0,0,0; call _fk_kbNone; ret\n");
static bool g_line; static int g_lineAt = -1; static std::string g_wrote; static char g_ctlOf[0x20], g_partOf[0x20], g_flashOf[0x20], g_all[0xE0]; static char* g_earlier[2];
static void lineHas(bool on, bool flash = false) { char* what = flash ? g_flashOf : g_partOf; *(int*)(g_flashOf + 8) = 1; *(char**)(g_all + 0xDC) = g_flashOf; fk_all = g_all; fk_flash[0] = on; *(int*)(g_ctlOf + 0x10) = 1; *(int*)(g_partOf + 8) = 1; fk_focus[0] = on ? g_ctlOf : 0; fk_focus[1] = on ? what : 0; g_line = on; }
static void focusStart(bool other) { if (!other) return lineHas(false); DWORD o; VirtualProtect(fk_kbWho, 1, PAGE_EXECUTE_READWRITE, &o); fk_kbWho[1] ^= 1; }
static void focusFrame() { // also: another window had the keyboard before, and is gone. The client leaves such an entry on its stack
    static bool button; const bool b = GetFileAttributesA("button.txt") != INVALID_FILE_ATTRIBUTES; if (b != button) { button = b; lineHas(b, true); g_line = false; printf("button %d\n", b); } static char gone[0x20]; if (!g_earlier[0]) { g_earlier[0] = gone; g_earlier[1] = g_partOf; fk_focus[2] = (char*)g_earlier; fk_focus[3] = (char*)(g_earlier + 2); }
    if (g_lineAt >= 0 && (int)GetTickCount() - g_lineAt >= 0) { g_lineAt = -1; lineHas(true); } }
static void focusKey(int vk) {
    if (!g_line) { if ((vk == VK_RETURN || vk == VK_OEM_2 || vk == VK_DIVIDE || vk == 'R') && GetFileAttributesA("nochat.txt") == INVALID_FILE_ATTRIBUTES) { g_wrote = ""; const char* l = getenv("FAKE_LATE"); if (l) g_lineAt = (int)GetTickCount() + atoi(l); else lineHas(true); } return; }
    if (vk == VK_RETURN || vk == VK_ESCAPE) { printf("%s: %s\n", vk == VK_RETURN ? "wrote" : "left", g_wrote.c_str()); lineHas(false); } else if (vk >= '0' && vk <= 'Z') g_wrote += (char)vk; }
