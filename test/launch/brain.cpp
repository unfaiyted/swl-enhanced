// The launcher's logic (src/launch.h) as a program: names of the values first, then a line in (pad and values) and a line out (what to do) for every picture.
#include "../../src/launch.h"
using namespace launch;
int main(int argc, char**) { // with a word behind it: the page with the news is closed at the start; with two: and Start is pressed by itself
    char s[8192], n[NAME]; float f; for (int i = 0; i < VALUES; i++) { nameOf(i, n, sizeof n); printf("%s%s", i ? "," : "", n); } puts(""); for (int i = 0; i < PLACES; i++) { placeOf(i, n, sizeof n, &f); printf("%s%s", i ? "," : "", n); } puts(""); fflush(stdout);
    auto values = [](char* p, char* kind, double* v, int max) { for (int i = 0; i < max && p; i++) { kind[i] = *p == 'u' ? 0 : *p; v[i] = *p == 'u' ? 0 : atof(p + 1); p = strchr(p, ','); if (p) p++; } };
    if (!fgets(s, sizeof s, stdin)) return 1; { char k[PLACES]; double v[PLACES]; int bad; values(s, k, v, PLACES); int r = placesFit(k, v, &bad); if (bad >= 0) placeOf(bad, n, sizeof n, &f); printf("%d %s\n", r, bad < 0 ? "" : n); fflush(stdout); }
    static Brain b; static Tidy t; static Starter self; Ready r; r.want = argc > 2; r.seen = r.clear = true; bool first = true; while (fgets(s, sizeof s, stdin)) {
        In in; int front, pad, mouse, held, pressed, at = 0; sscanf(s, "%u %d %d %d %d %d %f %f %f %n", &in.now, &front, &pad, &mouse, &held, &pressed, &in.lx, &in.ly, &in.ry, &at); in.front = front; in.pad = pad; in.mouse = mouse; in.held = (uint16_t)held; in.pressed = (uint16_t)pressed;
        Values v; values(s + at, v.kind, v.v, VALUES); Out o; View w = look(v); if (argc > 1 && first) t.ask(false, in.now, true); first = false; if (!t.step(w, in.now, false, o) && !self.step(w, in.now, r, o)) { if (*o.note) { char was[sizeof o.note]; strcpy(was, o.note); b.step(w, in, o); strcpy(o.note, was); } else b.step(w, in, o); }
        printf("{\"acts\":["); for (int i = 0; i < o.n; i++) printf("%s[%d,%g,%g,%d]", i ? "," : "", o.acts[i].t, o.acts[i].x, o.acts[i].y, o.acts[i].wheel);
        printf("],\"show\":%d,\"frame\":[%g,%g,%g,%g],\"hints\":%d,\"note\":\"%s\",\"chosen\":\"%s\",\"screen\":%d,\"row\":%d}\n", o.show, o.frame.x0, o.frame.y0, o.frame.x1, o.frame.y1, o.hints, o.note, Brain::label(b.chosen()), w.screen, b.chosen() - ROW); fflush(stdout);
    }
}
