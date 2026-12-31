// Your blows and the shakes of the picture: how strong they feel. No list of abilities: each blow is measured against your own usual one. No Windows calls, tested in test/mapper_test.cpp.
#pragma once
#include <math.h>
#include <stdint.h>
#include "patterns.h"
namespace feel {
class Blows {
    double usual = 0; uint32_t at = 0; int was = -1; bool any = false;
public:
    enum { TOGETHER = 60, APART = 120, QUICK = 260 }; // ms. TOGETHER: one ability that hits several; only a stronger kind is felt on top. APART: never more often. QUICK: a rain of blows is felt more faintly
    int step(double amount, bool crit, uint32_t now, int* percent) { // a pattern, or -1
        if (!(amount > 0)) return -1; double w = usual > 0 ? amount / usual : 1; if (!crit) usual = usual > 0 ? usual + (amount - usual) * .12 : amount; // criticals would lift what is usual
        int kind = crit ? CRIT : w < .55 ? GRAZE : w < 1.7 ? BLOW : STRONG; uint32_t gap = any ? now - at : 100000;
        if (gap < APART && !(gap < TOGETHER && kind > was)) return -1; *percent = gap >= TOGETHER && gap < QUICK && kind < STRONG ? 65 : 100; at = now; was = kind; any = true; return kind;
    }
};
// The client's shake has a power from 1 to 4, a length and a time in which it fades (seconds); share: what is left of it at your distance, 0 to 1. Strong at first, then about half: a long even buzz only makes the hands numb. The root of the share: on a motor, a tenth of the strength is not a faint shake but none.
inline int shake(int power, float length, float fade, float share, int percent, AddonRumble* out) { // out: room for 16
    if (power < 1 || !(length > 0) || !(share > .05f)) return 0; if (power > 4) power = 4; if (share > 1) share = 1; if (!(fade > 0)) fade = .001f; if (length < .1f) length = .1f;
    float top = 255 * powf(1.4f, (float)(power - 4)) * sqrtf(share); int n = (int)(length / .125f + .5f); n = n < 1 ? 1 : n > 16 ? 16 : n;
    for (int i = 0; i < n; i++) { float left = (length - i * .125f) / fade, v = top * (left > 1 ? 1 : left < 0 ? 0 : left) * (i < 2 ? 1 : .55f) * (i & 1 ? .7f : 1); out[i] = {scaled((int)v, percent), scaled((int)(v * .45f), percent), 125}; }
    return n;
}
}
