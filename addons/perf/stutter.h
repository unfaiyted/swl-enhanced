// What made a frame long, worked out from the client's own times. Without Windows, so test/stutter_test.cpp can check it.
#pragma once
#include <algorithm>
#include <vector>
namespace stutter {
// total: from one turn of the main thread to the next. main: its own work in it. render: the render thread's work. The rest are parts of those two. All in ms.
struct Frame { float total = 0, main = 0, render = 0, load = 0, flash = 0, jobs = 0; int shaders = 0; };
enum Cause { LOAD, MAIN, RENDER, FLASH, JOBS, SHADER, WAIT, CAUSES }; // WAIT: neither thread worked: graphics card, disk, or another program had the processor
static const char* const NAMES[] = {"load", "main", "render", "flash", "jobs", "shader", "wait"}; // load: the main thread waited for a file. flash: the UI being drawn. jobs: the render thread waited for its helpers
// Steady 30 frames a second are slow, but no stutter: it has to stand out from its neighbours too.
static inline bool isLong(float total, float usual) { return total >= 33 && total >= 2 * usual; }
static inline float usual(std::vector<float> v) { if (v.empty()) return 0; auto m = v.begin() + v.size() / 2; std::nth_element(v.begin(), m, v.end()); return *m; }
// The two threads note their times one frame apart, so a long frame is judged together with both neighbours.
static inline Frame around(const Frame& a, const Frame& b, const Frame& c) {
    Frame r = b; for (const Frame* f : {&a, &c}) { r.main = std::max(r.main, f->main); r.render = std::max(r.render, f->render); r.load = std::max(r.load, f->load); r.flash = std::max(r.flash, f->flash); r.jobs = std::max(r.jobs, f->jobs); r.shaders += f->shaders; } return r;
}
static inline Cause cause(const Frame& f) {
    if (f.load >= .4f * f.total) return LOAD; if (f.main >= .5f * f.total && f.main >= f.render) return MAIN; if (f.render < .5f * f.total) return WAIT;
    if (f.flash >= .5f * f.render) return FLASH; if (f.jobs >= .5f * f.render) return JOBS; return f.shaders > 0 ? SHADER : RENDER;
}
// The client keeps the last `size` frames in a ring and `now` is the one being written. Which of them are new since the last look?
static inline int fresh(int last, int now, int size) { int n = now - last; return n < 0 ? n + size : n; }
// Blocks lent out from any thread, without a lock
enum State { NONE, FREE, USED };
}
