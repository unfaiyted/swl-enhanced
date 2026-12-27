// DualSense input report parsing. No Windows calls, so it can be unit-tested natively.
#pragma once
#include <stdint.h>
namespace ds {
struct State { uint16_t buttons; uint8_t lt, rt; int16_t lx, ly, rx, ry; }; // XInput bit layout, plus:
enum { PS = 0x0400, TOUCH = 0x0800 };                                       // two bits XInput leaves unused
inline int16_t axis(int v) { v *= 257; return (int16_t)(v > 32767 ? 32767 : v < -32768 ? -32768 : v); }
// Handles USB (0x01, 64 bytes), Bluetooth full (0x31, 78 bytes) and Bluetooth basic (0x01, 10 bytes).
inline bool parse(const uint8_t* r, unsigned n, bool bluetooth, State* s) {
    const uint8_t *a, *b; uint8_t lt, rt;
    if (n >= 11 && r[0] == 0x31) { a = r + 2; b = a + 7; lt = a[4]; rt = a[5]; }
    else if (n >= 11 && r[0] == 0x01 && !bluetooth) { a = r + 1; b = a + 7; lt = a[4]; rt = a[5]; }
    else if (n >= 10 && r[0] == 0x01) { a = r + 1; b = a + 4; lt = a[7]; rt = a[8]; }
    else return false;
    static const uint8_t hat[16] = {1, 1|8, 8, 8|2, 2, 2|4, 4, 4|1}; // N NE E SE S SW W NW -> up1 down2 left4 right8
    uint16_t k = hat[b[0] & 15];
    if (b[0] & 0x10) k |= 0x4000; // square -> X
    if (b[0] & 0x20) k |= 0x1000; // cross -> A
    if (b[0] & 0x40) k |= 0x2000; // circle -> B
    if (b[0] & 0x80) k |= 0x8000; // triangle -> Y
    if (b[1] & 0x01) k |= 0x0100; if (b[1] & 0x02) k |= 0x0200; // L1 R1
    if (b[1] & 0x10) k |= 0x0020; if (b[1] & 0x20) k |= 0x0010; // create -> Back, options -> Start
    if (b[1] & 0x40) k |= 0x0040; if (b[1] & 0x80) k |= 0x0080; // L3 R3
    if (b[2] & 0x01) k |= PS; if (b[2] & 0x02) k |= TOUCH;
    s->buttons = k; s->lt = lt; s->rt = rt;
    s->lx = axis(a[0] - 128); s->ly = axis(128 - a[1]); s->rx = axis(a[2] - 128); s->ry = axis(128 - a[3]);
    return true;
}
}
