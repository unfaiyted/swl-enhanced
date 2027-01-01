// The client needs three DirectX files of Microsoft: d3dcompiler_43, d3dx11_43 and d3dx9_43. Under Wine and Proton its own ones take their place as long as none lie in the game's folder, and with those thousands of its pictures cannot be made from their files: menus stay white, and the drawing waits meanwhile. The installer for Linux puts Microsoft's there (release/directx.sh).
// Which ones are in use is said once at the start, from our own thread: three looks into memory, no file. On Windows nothing is said, there is nothing else there.
#pragma once
#include "addons.h"
#include "session.h"
namespace dxfiles {
inline bool winesOwn(HMODULE m) { return m && !memcmp((const char*)m + 0x40, "Wine builtin DLL", 16); } // the mark that Wine gives its own DLLs
template <class Log> inline void look(Log log) {
    if (addons::onWindows()) return; int there = 0, own = 0; for (const char* n : {"d3dcompiler_43.dll", "d3dx11_43.dll", "d3dx9_43.dll"}) if (HMODULE m = GetModuleHandleA(n)) there++, own += winesOwn(m);
    if (!there) return; if (!own) { log("DirectX files: all %d are Microsoft's", there); return; }
    log("DirectX files: %d of %d are Wine's own, so menus can stay white. The install line for Linux, once more, puts Microsoft's there", own, there); session::give(session::find(), log, 404); }
}
