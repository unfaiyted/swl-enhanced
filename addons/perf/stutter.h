// What made a frame long, worked out from the client's own times. Without Windows, so test/stutter_test.cpp can check it.
#pragma once
#include <algorithm>
#include <vector>
namespace stutter {
// total: from one turn of the main thread to the next. main: its own work in it. render: the render thread's work, gpu: the part of it in which it asked the graphics card for answers again and again. The rest are parts of main or render. All in ms.
struct Frame { float total = 0, main = 0, render = 0, load = 0, flash = 0, jobs = 0, gpu = 0; int shaders = 0; };
enum Cause { LOAD, GPU, MAIN, RENDER, FLASH, JOBS, SHADER, WAIT, CAUSES };
// load: the main thread waited for a file. gpu: the render thread waited for the graphics card. flash: the UI being drawn. jobs: the render thread waited for its helpers.
// wait: neither thread worked. Showing the frame falls in here, with all that may hold it up: a full queue of the graphics card, a frame limit, the screen's rhythm.
static const char* const NAMES[] = {"load", "gpu", "main", "render", "flash", "jobs", "shader", "wait"};
// Steady 30 frames a second are slow, but no stutter: it has to stand out from its neighbours too.
static inline bool isLong(float total, float usual) { return total >= 33 && total >= 2 * usual; }
static inline float usual(std::vector<float> v) { if (v.empty()) return 0; auto m = v.begin() + v.size() / 2; std::nth_element(v.begin(), m, v.end()); return *m; }
// What a run of frames lost by its long ones, in ms.
static inline float lost(const std::vector<float>& v) { float u = usual(v), sum = 0; for (float t : v) if (isLong(t, u)) sum += t - u; return sum; }
// The two threads note their times up to one frame apart, so a long frame is judged together with its neighbours. But one that is long itself keeps its times: they belong to it. And no part is longer than the frame.
static inline Frame around(const Frame& a, const Frame& b, const Frame& c, float usual) {
    Frame r = b; for (const Frame* f : {&a, &c}) if (!isLong(f->total, usual)) { r.main = std::max(r.main, f->main); r.render = std::max(r.render, f->render); r.load = std::max(r.load, f->load); r.flash = std::max(r.flash, f->flash); r.jobs = std::max(r.jobs, f->jobs); r.gpu = std::max(r.gpu, f->gpu); r.shaders += f->shaders; }
    for (float* p : {&r.main, &r.render, &r.load, &r.flash, &r.jobs, &r.gpu}) *p = std::min(*p, r.total); return r;
}
static inline Cause cause(const Frame& f) {
    if (f.load >= .4f * f.total) return LOAD; if (f.gpu >= .4f * f.total) return GPU; if (f.main >= .5f * f.total && f.main >= f.render) return MAIN; if (f.render < .5f * f.total) return WAIT;
    if (f.flash >= .5f * f.render) return FLASH; if (f.jobs >= .5f * f.render) return JOBS; return f.shaders > 0 ? SHADER : RENDER;
}
// The client keeps the last `size` frames in a ring and `now` is the one being written. How many of them are new since the last look?
static inline int fresh(int last, int now, int size) { int n = now - last; return n < 0 ? n + size : n; }
// Blocks lent out from any thread, without a lock
enum State { NONE, FREE, USED };
}
