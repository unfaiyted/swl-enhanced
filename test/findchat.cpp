// Does src/chat.h find the chat handler in the installed client? The file is mapped, none of its code runs. usage: findchat.exe <client>
#include "../src/chat.h"
int main(int c, char** v) {
    char* b = c > 1 ? (char*)LoadLibraryExA(v[1], 0, DONT_RESOLVE_DLL_REFERENCES) : 0; if (!b) { printf("cannot map it: %lu\n", GetLastError()); return 1; }
    auto nt = (IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew); auto& d = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_BASERELOC]; DWORD by = (DWORD)b - 0x400000, o; // mapped this way its addresses are left as built, so adjust them here
    VirtualProtect(b, nt->OptionalHeader.SizeOfImage, PAGE_EXECUTE_READWRITE, &o); auto s = IMAGE_FIRST_SECTION(nt); for (int i = 0; i < nt->FileHeader.NumberOfSections; i++) VirtualProtect(b + s[i].VirtualAddress, s[i].Misc.VirtualSize, PAGE_EXECUTE_READWRITE, &o);
    for (char *p = b + d.VirtualAddress, *e = p + d.Size; p < e;) { auto r = (IMAGE_BASE_RELOCATION*)p; if (!r->SizeOfBlock) break; WORD* w = (WORD*)(r + 1); for (DWORD i = 0; i < (r->SizeOfBlock - 8) / 2; i++) if (w[i] >> 12 == IMAGE_REL_BASED_HIGHLOW) *(DWORD*)(b + r->VirtualAddress + (w[i] & 0xFFF)) += by; p += r->SizeOfBlock; }
    void** t = chat::find((HMODULE)b); printf(t ? "found: table %08lx, handler %08lx\n" : "NOT FOUND\n", t ? (unsigned long)((char*)(t - 2) - b) : 0, t ? (unsigned long)((char*)*t - b) : 0); return !t;
}
