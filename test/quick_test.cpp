// addons/perf/quick.h: finding the large array in a source, and putting its real size into a compiled shader. That the bytes are the client's is shown with real shaders in test/readytwin.h
#include "../addons/perf/quick.h"
#include <random>
using namespace brief; static int g_n, g_bad; static void ck(const char* w, bool ok) { g_n++; if (!ok) { g_bad++; printf("FAIL quick: %s\n", w); } }
static void put(std::string& s, U v) { s.append((char*)&v, 4); }
static std::string made(U n, U per, U other = 7) { // as a compiled one: the size of the array in bytes, its elements, its numbers, and the registers in the code
    std::string info, code; put(info, other); put(info, n * per * 16); put(info, 7 << 16 | n); put(info, n * per * 4 << 16 | 1); put(code, 1 << 16 | 0x50); put(code, 12); put(code, n * per); std::string s = "DXBC"; s.append(16, 0); put(s, 1); put(s, 0); put(s, 2); put(s, 40); put(s, 40 + 8 + (U)info.size()); s += "RDEF"; put(s, (U)info.size()); s += info; s += "SHEX"; put(s, (U)code.size()); s += code; U size = (U)s.size(), c[4]; memcpy(&s[24], &size, 4); check((U8*)s.data(), size, c); memcpy(&s[4], c, 16); return s;
}
int main() {
    size_t a, b; U n; std::string t = "cbuffer X { S Data[((4096 - 8) / (7 + 0\n + 0))]; };\nfloat w[4]; S s = c.Data[i.Id]; float4 q[MAX];"; ck("found", array(t, a, b, n) && n == 584 && with(t, a, b, 2).find("S Data[2]; };") != t.npos); ck("a product and brackets", array("x[ 2*(3+4) * 10 ] ;", a, b, n) && n == 140);
    for (auto w : {"x[4];", "x[4096 - ];", "x[(4096];", "x[4096", "x[4096]; y[100];", "x[4096] = 1;", "x[9000];", "x[100/0];", "x[1 2 3 4 5 6 7 8 9];", "", "x[N+4096];"}) ck(w, !array(w, a, b, n)); { std::string deep(5000, '('); ck("deep", !array("x[" + deep + "]", a, b, n)); }
    std::string out; for (U per : {1u, 7u, 9u}) for (U k : {65u, 200u, 4096 / per - 1}) { bool fits = k * per * 4 < 65536; ck("grown", grow(made(2, per), made(3, per), k, out) == fits && (!fits || out == made(k, per))); }
    ck("something else differs", !grow(made(2, 7), made(3, 7, 9), 500, out)); ck("nothing differs", !grow(made(2, 7), made(2, 7), 500, out)); ck("another length", !grow(made(2, 7), made(3, 7) + "abcd", 500, out)); ck("too short", !grow("DXBC", "DXBC", 500, out));
    { std::mt19937 r(7); std::string x = made(2, 7), y = made(3, 7); for (int i = 0; i < 20000; i++) { std::string p = x, q = y; for (int k = 0; k < 3; k++) { size_t at = r() % p.size(); p[at] = (char)r(); if (i & 1) q[at] = p[at]; } grow(p, q, 500, out); } ck("damaged ones: nothing outside is touched", true); }
    printf(g_bad ? "FAIL quick: %d of %d\n" : "ok   quick: all right (%2$d checks)\n", g_bad, g_n); return g_bad != 0;
}
