#pragma once
// How far around the camera nothing may be put off (t_reach.h). No Windows and nothing of the client, so ./build.sh test can check it.
namespace reach {
enum { LEAST = 60, OURS = 45, RESERVE = 15, MOST = 300 }; // metres. OURS: how far our own targeting goes, RANGE in ui/SwlPadTarget.as and 5 more, up to which it keeps somebody. RESERVE: what is put off may take 9 frames and then its meshes must be read, while one runs towards it. MOST: farther than that is no camera behind a character
// camera: from it to the character. aim: how far the client's crosshair looks from the character. Below 0: not known, and then nothing at all may be put off
static float limit(float camera, float aim) { if (!(camera >= 0 && camera <= MOST) || !(aim >= 0 && aim <= MOST)) return -1; float l = camera + (aim > OURS ? aim : (float)OURS) + RESERVE; return l > LEAST ? l : (float)LEAST; }
}
