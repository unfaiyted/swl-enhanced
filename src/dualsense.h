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
// Over Bluetooth a controller that was carried away or ran empty says nothing for seconds before the system gives it up, and what it said last, a stick pushed forward, would go on. The full reports come all the time, so half a second without one means that nobody is there. By cable the system says so at once, and the short reports of Bluetooth come only when something changes.
struct Silence { enum { AFTER = 500 }; bool full = false; uint32_t at = 0; void heard(const uint8_t* r, bool bluetooth, uint32_t now) { at = now; full = bluetooth && r[0] == 0x31; } bool is(uint32_t now) const { return full && now - at > AFTER && now - at < 0x80000000u; } };
// Which way of playing the motors the controller knows, from its feature report 0x20 (64 bytes, its number first): the version of its firmware, two bytes at 44. SDL's limit, the stricter of the two in use; the Edge always knows it.
enum { VERSION = 0x20, VERSION_LEN = 64 };
inline unsigned version(const uint8_t* r) { return r[0] == VERSION ? r[44] | r[45] << 8 : 0; }
inline bool newer(unsigned version, bool edge) { return edge || version >= 0x0224; }
// Output report that plays the two motors and nothing else. Every group of values in it counts only if its flag is set, and we set the two for
// the motors: lights, player number, triggers, microphone and volume stay as they are. Layout: docs/rumble.md.
enum { USB_OUT = 48, BT_OUT = 78 };
inline uint32_t crc(uint32_t c, const uint8_t* p, unsigned n) { while (n--) { c ^= *p++; for (int i = 0; i < 8; i++) c = c >> 1 ^ (c & 1 ? 0xEDB88320u : 0); } return c; }
// low: the strong motor on the left, high: the light one on the right, 0 to 255. r: BT_OUT bytes. Returns how many are used.
inline unsigned rumble(uint8_t* r, bool bluetooth, uint8_t count, uint8_t low, uint8_t high, bool newer = false) {
    for (int i = 0; i < BT_OUT; i++) r[i] = 0;
    uint8_t* c = r + (bluetooth ? 3 : 1);
    c[0] = 0x03; // 1: motors as in older pads, 2: instead of the fine haptics that come as sound
    auto half = [](uint8_t v) { return (uint8_t)((v + 1) / 2); }; // this older way plays about twice as strong as an Xbox pad would
    c[2] = half(high); c[3] = half(low);
    if (newer) { c[0] = 0x02; c[38] = 0x04; c[2] = high; c[3] = low; } // the finer way of newer firmware, at full strength: "more like the motors of older pads" (Sony, in the kernel's driver)
    if (!bluetooth) { r[0] = 0x02; return USB_OUT; }
    r[0] = 0x31; r[1] = (uint8_t)(count << 4); r[2] = 0x10;
    const uint8_t head = 0xA2; uint32_t k = ~crc(crc(0xFFFFFFFFu, &head, 1), r, BT_OUT - 4); // the pad ignores a report whose checksum is wrong
    for (int i = 0; i < 4; i++) r[BT_OUT - 4 + i] = (uint8_t)(k >> 8 * i);
    return BT_OUT;
}
}
