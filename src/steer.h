// The arithmetic of walking where the stick points. No Windows calls, so it can be unit-tested natively. Angles are radians, 0 is ahead, to the right is positive, as in the client.
#pragma once
#include <math.h>
namespace steer {
static const float PI = 3.14159265f;
inline float wrap(float a) { a = fmodf(a, 2 * PI); return a > PI ? a - 2 * PI : a <= -PI ? a + 2 * PI : a; }
inline float yawOf(const float* q) { return wrap(2 * atan2f(q[1], q[3])); } // x y z w; right for a turn alone and for a turn followed by a tilt
inline void quatOf(float yaw, float* q) { q[0] = q[2] = 0; q[1] = sinf(yaw / 2); q[3] = cosf(yaw / 2); }
inline float towards(float from, float to, float most) { float d = wrap(to - from); return wrap(from + (d > most ? most : d < -most ? -most : d)); }
inline void keys(float a, bool* wasd) { float f = cosf(a), s = sinf(a); wasd[0] = f > .38f; wasd[1] = f < -.38f; wasd[2] = s < -.38f; wasd[3] = s > .38f; }
inline void one(float a, bool* wasd) { a = wrap(a); float w = fabsf(a); wasd[0] = w <= PI / 4; wasd[1] = w >= PI * .75f; wasd[2] = !wasd[0] && !wasd[1] && a < 0; wasd[3] = !wasd[0] && !wasd[1] && a > 0; } // the nearest single key: a dodge knows only four ways
enum { AHEAD = 9, BEHIND = 0xA, LEFT = 0xD, RIGHT = 0xE }; // the client's numbers for the four walking commands
inline int dodge(float a) { bool k[4]; one(a, k); return k[0] ? AHEAD : k[1] ? BEHIND : k[2] ? LEFT : RIGHT; } // which of them leads there, from where the character looks
// W alone while the character turns to the stick; while it has to face something else, whichever keys lead the same way from there
inline void walk(float stick, float camera, float heading, bool facing, bool* wasd) { if (facing) keys(wrap(camera + stick - heading), wasd); else { wasd[0] = true; wasd[1] = wasd[2] = wasd[3] = false; } }
inline bool attack(int vk) { return vk == 1 || vk == 2 || vk == 'Q' || vk == 'E' || vk == '1' || vk == '2' || vk == 'Z' || vk == 'C'; } // the ability keys of the hotbar
}
