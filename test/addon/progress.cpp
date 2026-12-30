// For test/progress.sh: the line of Perf about shaders, two thirds done.
#include <windows.h>
#include "../../addons/perf/progress.h"
static void frame(const AddonCanvas* c) { progress(c, 800, 1200); }
static bool stop() { return true; }
static const Addon A = {ADDON_ABI, "Progress", frame, stop};
SWLPAD_ADDON { return host->abi == ADDON_ABI ? &A : 0; }
