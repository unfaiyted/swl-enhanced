// Do the switches of addons/perf find their places in the installed client, and does each put every byte back? The file is mapped, none of its code runs. usage: findperf.exe <client>
#include <windows.h>
#include <stdio.h>
#include <string>
#include "../addons/perf/tweaks.h"
#include "../addons/perf/flash.h"
int main(int c, char** v) {
    char* b = c > 1 ? (char*)LoadLibraryExA(v[1], 0, DONT_RESOLVE_DLL_REFERENCES) : 0; if (!b) { printf("cannot map it: %lu\n", GetLastError()); return 1; }
    auto nt = (IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew); auto& d = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_BASERELOC]; DWORD by = (DWORD)b - 0x400000, o; auto s = IMAGE_FIRST_SECTION(nt); // mapped this way its addresses are left as built, so adjust them here
    for (int i = 0; i < nt->FileHeader.NumberOfSections; i++) VirtualProtect(b + s[i].VirtualAddress, s[i].Misc.VirtualSize, PAGE_EXECUTE_READWRITE, &o);
    for (char *p = b + d.VirtualAddress, *e = p + d.Size; p < e;) { auto r = (IMAGE_BASE_RELOCATION*)p; if (!r->SizeOfBlock) break; WORD* w = (WORD*)(r + 1); for (DWORD i = 0; i < (r->SizeOfBlock - 8) / 2; i++) if (w[i] >> 12 == IMAGE_REL_BASED_HIGHLOW) *(DWORD*)(b + r->VirtualAddress + (w[i] & 0xFFF)) += by; p += r->SizeOfBlock; }
    tweak::g_client = (HMODULE)b; std::string was(b + s[0].VirtualAddress, s[0].Misc.VirtualSize); int bad = 0, seen = 0; char* text = b + s[0].VirtualAddress; auto same = [&] { return !memcmp(was.data(), text, was.size()); };
    auto ck = [&](const char* n, bool found, const char* why, auto on, auto off) { if (!found) { printf("FAIL %s: %s\n", n, why); bad = 1; return; } if (!same()) { printf("FAIL %s: looking for it changed something\n", n); bad = 1; } bool ok = on(); int k = 0; size_t first = 0; for (size_t i = 0; i < was.size(); i++) if (was[i] != text[i]) { if (!k++) first = i; } bool back = off(); if (!ok || !back || !same()) { printf("FAIL %s: on %d, off %d, bytes put back %d\n", n, ok, back, same()); bad = 1; } else printf("ok   %s: %d bytes from %08lx on, and put back\n", n, k, 0x400000 + (unsigned long)(text - b + first)); seen++; };
    for (auto& t : tweak::g_all) if (strcmp(t.name, "cores") && strcmp(t.name, "limit")) { bool f = t.can(t.why, sizeof t.why); ck(t.name, f, t.why, [&] { return t.set(true); }, [&] { return t.set(false); }); } // those two need nothing of the client
    ck("lists", true, "", [] { return flash::start(); }, [] { return flash::stop(); }); puts(bad ? "FAIL findperf" : "PASS findperf"); return bad;
}
