// Does src/chat.h find the chat handler in the installed client? The file is mapped, none of its code runs. usage: findchat.exe <client>
#include "../src/chat.h"
#include "../src/zoom.h"
static void say(const char*, ...) {}
static int limit() { // the table and camera made up here, laid out as the client has them
    static double node[2][9], head[9]; static char table[0x80], *tp = table; static float cam[3] = {5, 0, 12}; auto N = [](double* n) { return (char*)n; }; auto link = [](char* n, int at, void* to) { *(void**)(n + at) = to; };
    char *h = N(head), *a = N(node[0]), *b = N(node[1]); h[zoom::NIL] = 1; link(h, 4, a); link(a, 0, h); link(a, 8, b); link(b, 0, h); link(b, 8, h); *(unsigned*)(b + 16) = zoom::hash(zoom::NAME); *(unsigned*)(a + 16) = *(unsigned*)(b + 16) - 1; *(double*)(b + zoom::VALUE) = 12; *(char**)(table + zoom::MAP + 4) = h;
    zoom::g_log = say; zoom::g_table = &tp; zoom::g_max = cam + 2; double& v = *(double*)(b + zoom::VALUE); int bad = 0; auto ok = [&](const char* w, bool g) { if (!g) { bad = 1; printf("FAIL %s (%g, %g, %g)\n", w, v, cam[2], cam[0]); } };
    zoom::update(200); ok("raised", v == 24 && cam[2] == 24 && cam[0] == 5); zoom::update(200); ok("not twice", v == 24); cam[0] = 20; zoom::update(150); ok("lowered, camera comes along", v == 18 && cam[2] == 18 && cam[0] == 18);
    cam[2] = 0; zoom::update(200); ok("a forced view is left alone", v == 24 && cam[2] == 0); v = 10; cam[2] = 10; zoom::update(200); ok("loaded again", v == 20 && cam[2] == 20); zoom::stop(); ok("put back", v == 10 && cam[2] == 10); if (!bad) puts("ok   limit raised, followed and put back"); return bad;
}
int main(int c, char** v) {
    char* b = c > 1 ? (char*)LoadLibraryExA(v[1], 0, DONT_RESOLVE_DLL_REFERENCES) : 0; if (!b) { printf("cannot map it: %lu\n", GetLastError()); return 1; }
    auto nt = (IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew); auto& d = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_BASERELOC]; DWORD by = (DWORD)b - 0x400000, o; // mapped this way its addresses are left as built, so adjust them here
    VirtualProtect(b, nt->OptionalHeader.SizeOfImage, PAGE_EXECUTE_READWRITE, &o); auto s = IMAGE_FIRST_SECTION(nt); for (int i = 0; i < nt->FileHeader.NumberOfSections; i++) VirtualProtect(b + s[i].VirtualAddress, s[i].Misc.VirtualSize, PAGE_EXECUTE_READWRITE, &o);
    for (char *p = b + d.VirtualAddress, *e = p + d.Size; p < e;) { auto r = (IMAGE_BASE_RELOCATION*)p; if (!r->SizeOfBlock) break; WORD* w = (WORD*)(r + 1); for (DWORD i = 0; i < (r->SizeOfBlock - 8) / 2; i++) if (w[i] >> 12 == IMAGE_REL_BASED_HIGHLOW) *(DWORD*)(b + r->VirtualAddress + (w[i] & 0xFFF)) += by; p += r->SizeOfBlock; }
    void** t = chat::find((HMODULE)b); printf(t ? "found: table %08lx, handler %08lx\n" : "NOT FOUND\n", t ? (unsigned long)((char*)(t - 2) - b) : 0, t ? (unsigned long)((char*)*t - b) : 0); bool z = zoom::find((HMODULE)b); printf(z ? "found: zoom table %08lx, limit %08lx\n" : "ZOOM NOT FOUND\n", z ? (unsigned long)((char*)zoom::g_table - b) : 0, z ? (unsigned long)((char*)zoom::g_max - b) : 0); return limit() | !t | !z;
}
