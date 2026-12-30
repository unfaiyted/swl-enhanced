// The parts of the program that updates which need no Windows. gameparts_test: unpacking and names. gameparts_test <game> <folder with our three .swf files>: does there what ui/addgame.sh does, to compare with test/release/same.py. gameparts_test zip <zip> <top> <folder>
#include <math.h>
#include <memory>
#include "../src/gameparts.h"
using namespace gameparts;
static int bad; static void ck(const char* n, bool ok) { printf("%s %s\n", ok ? "ok  " : "FAIL", n); bad += !ok; }
static bool refused(const std::function<void()>& f) { try { f(); return false; } catch (const std::exception&) { return true; } }
static Bytes zip(const std::vector<std::pair<std::string, Bytes>>& f) { Bytes r, l; auto p4 = [](Bytes& b, uint32_t v) { add(b, U32(v)); }; auto p2 = [](Bytes& b, int v) { add(b, W({v})); }; for (auto& e : f) { const uint32_t at = (uint32_t)r.size(), n = (uint32_t)e.second.size(), c = unzip::crc(e.second); p4(r, 0x04034b50); for (int v : {20, 0, 0, 0, 0}) p2(r, v); p4(r, c); p4(r, n); p4(r, n); p2(r, (int)e.first.size()); p2(r, 0); r.insert(r.end(), e.first.begin(), e.first.end()); add(r, e.second);
        p4(l, 0x02014b50); for (int v : {20, 20, 0, 0, 0, 0}) p2(l, v); p4(l, c); p4(l, n); p4(l, n); p2(l, (int)e.first.size()); for (int v : {0, 0, 0, 0}) p2(l, v); p4(l, 0); p4(l, at); l.insert(l.end(), e.first.begin(), e.first.end()); } const uint32_t at = (uint32_t)r.size(); add(r, l); p4(r, 0x06054b50); for (int v : {0, 0, (int)f.size(), (int)f.size()}) p2(r, v); p4(r, (uint32_t)l.size()); p4(r, at); p2(r, 0); return r; }
int main(int n, char** v) {
    if (n == 5) { try { for (auto& f : unzip::files(readAll(v[2]), v[3])) { fs::path p = fs::path(v[4]) / f.first; fs::create_directories(p.parent_path()); writeAll(p, f.second); } return 0; } catch (const std::exception& e) { puts(e.what()); return 1; } }
    if (n == 3) { const fs::path ui = v[2]; Said said; Bytes b[3]; const char* names[] = {"SwlPadBar.swf", "SwlPadLogin.swf", "SwlPadSmall.swf"}; for (int i = 0; i < 3; i++) b[i] = readAll(ui / names[i]); all(v[1], b[0], b[1], b[2], said); for (int i = 0; i < 3; i++) writeAll(ui / names[i], b[i]); maps(v[1], ui / "maps", "", said); for (auto& s : said) puts(s.c_str());
        const Bytes st = readAll(ui / "maps" / "stamp"); return maps(v[1], ui / "again", std::string(st.begin(), st.end()), said) || fs::exists(ui / "again"); }
    for (const char* s : {"mod/a.dll", "mod/ui/SwlPad/Modules.xml", "a b", "README.txt"}) ck(s, unzip::safe(s));
    for (const char* s : {"", "/a", "a/", "../a", "a/../b", "a//b", "C:/a", "a\\b", "a:b", ".hidden", "a.", "a ", "nul", "x/CON.txt", "com1", "a\nb", "\xC3\xBC"}) ck((std::string("refused: ") + s).c_str(), !unzip::safe(s));
    const Bytes x = {1, 2, 3}; { auto f = unzip::files(zip({{"t/a", x}, {"t/b/c", {}}}), "t"); ck("a zip", f.size() == 2 && f["a"] == x); }
    for (const char* s : {"t/../a", "a", "tt/a", "/t/a", "t/a\\b", "t/C:a", "../t/a", "t//etc"}) ck((std::string("a zip with ") + s + " is refused as a whole").c_str(), refused([&] { unzip::files(zip({{"t/good", x}, {s, x}}), "t"); }));
    ck("the same name twice, in other letters", refused([&] { unzip::files(zip({{"t/a", x}, {"t/A", x}}), "t"); })); { const Bytes z = zip({{"t/a", Bytes(300, 7)}, {"t/b", x}}); bool all = true; for (size_t i = 0; i < z.size(); i++) all &= refused([&] { unzip::files(cut(z, 0, i), "t"); }); ck("cut off anywhere: refused", all); int got = 0; for (size_t i = 33; i < 333; i++) { Bytes y = z; y[i] ^= 1; got += refused([&] { unzip::files(y, "t"); }); } ck("one bit changed in a file: refused", got == 300); }
    { unsigned r = 1; for (int i = 0; i < 20000; i++) { Bytes d(1 + (r = r * 1103515245 + 12345) / 65536 % 200); for (auto& b : d) b = (uint8_t)((r = r * 1103515245 + 12345) >> 16); try { unzip::inflate(d.data(), d.size(), 100000); } catch (const std::exception&) {} } ck("nonsense is unpacked without harm", true); }
    ck("our own zlib can be read", [] { Bytes d(200000); for (size_t i = 0; i < d.size(); i++) d[i] = (uint8_t)(i * 7); const Bytes z = zlib(d); return unzip::inflate(&z[2], z.size() - 6, d.size()) == d; }());
    puts(bad ? "FAIL gameparts_test" : "PASS gameparts_test"); return bad != 0;
}
