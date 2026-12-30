// A copy of the addon's switches as a DLL of its own, so that test/findshipped.h can let one copy go and start the next, as it happens at each change of a setting
#include "../addons/perf/tweaks.h"
extern "C" __declspec(dllexport) int __cdecl twin(HMODULE client, int what) {
    using namespace tweak; namespace S = shipping; namespace R = shaderroom; g_client = client; char w[96];
    switch (what) { case 0: return S::can(w, sizeof w) && frame::find(); case 1: return S::set(true); case 2: return S::set(false); case 3: return R::set(true); case 4: return R::set(false); case 5: frame::swlpad_drawJobs(); return 1;
        case 6: return S::g_ours && S::g_full == 1 && !S::g_keeper.retire; case 7: return S::stay(); case 8: return R::g_did.state == R::DONE; case 9: return S::stop(S::OWED); case 10: return R::g_did.given; } return 0;
}
