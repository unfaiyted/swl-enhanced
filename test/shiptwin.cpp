// A copy of the addon's switches as a DLL of its own, so that test/findshipped.h can let one copy go and start the next, as it happens at each change of a setting
#include "poison.h"
#include "../addons/perf/tweaks.h"
#include "readytwin.h"
#include "everytwin.h"
#include "checkfile.h"
#include "faultstwin.h"
static LONG* g_total; BOOL WINAPI DllMain(HINSTANCE, DWORD why, void* ends) { if (why == DLL_PROCESS_DETACH && !ends && g_total) { auto& s = tweak::shipping::g_sum; g_total[0] += s.taken + s.again; g_total[1] += s.late; g_total[2] += s.wrong; } if (why == DLL_PROCESS_DETACH && ends) tweak::logwait::gone(); /* as Perf does */ return TRUE; } // what this copy did, also as the one that stayed
extern "C" __declspec(dllexport) int __cdecl twin(HMODULE client, int what) {
    using namespace tweak; namespace S = shipping; namespace R = shaderroom; if (what == 11) { g_total = (LONG*)client; return 1; } g_client = client; char w[96];
    switch (what) { case 0: return S::can(w, sizeof w) && frame::find(); case 1: return S::set(true); case 2: return S::set(false); case 3: return R::set(true); case 4: return R::set(false); case 5: frame::swlpad_drawJobs(); return 1;
        case 6: return S::g_ours && S::g_full == 1 && !S::g_keeper.retire; case 7: return S::stay(); case 8: return R::g_did.state == R::DONE; case 9: return S::stop(S::OWED); case 10: return R::g_did.given; } if (what >= 12 && what < 25) return readyMake(what - 12); if (what >= 25 && what < 31) return everyMake(what - 12); if (what == 31) return checkMake(); if (what == 32) return faultsMake(); if (what == 33) return logwait::can(w, sizeof w); if (what == 34) return logwait::set(true); return 0;
}
