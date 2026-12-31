// The fonts, icons, map signs and maps of the player's own game for our UI: the same as ui/addfonts.py, addicons.py, addmapicons.py, addmaps.py and as ui/addgame.cs, for the program that updates (src/update.cpp).
// No Windows calls, so test/gameparts_test.cpp runs it under Linux and compares all three. What is wanted and why is explained in the .py files; whoever changes one changes the others. Every place is read with at(): what does not fit throws, as there.
#pragma once
#include "unzip.h"
#include <algorithm>
#include <filesystem>
#include <functional>
#include <math.h>
#include <memory>
#include <set>
#include <stdio.h>
#include <stdlib.h>
namespace gameparts {
namespace fs = std::filesystem; typedef std::vector<std::string> Said;
inline FILE* open(const fs::path& p, bool write) {
#ifdef _WIN32
    return _wfopen(p.c_str(), write ? L"wb" : L"rb");
#else
    return fopen(p.c_str(), write ? "wb" : "rb");
#endif
}
inline Bytes readAll(const fs::path& p) { FILE* f = open(p, false); if (!f) throw Broken("cannot be read: " + p.filename().string()); Bytes r; uint8_t b[65536]; for (size_t n; (n = fread(b, 1, sizeof b, f)) > 0;) r.insert(r.end(), b, b + n); const bool bad = ferror(f); fclose(f); if (bad) throw Broken("cannot be read: " + p.filename().string()); return r; }
inline Bytes readAt(const fs::path& p, uint32_t at, uint32_t n) { FILE* f = open(p, false); if (!f) throw Broken("cannot be read: " + p.filename().string()); if (n > 64u << 20) { fclose(f); throw Broken("too large"); } Bytes r(n);
#ifdef _WIN32
    _fseeki64(f, at, SEEK_SET);
#else
    fseeko(f, at, SEEK_SET);
#endif
    r.resize(fread(r.data(), 1, n, f)); fclose(f); return r; }
inline long long room = -1; // tests only: as if the disk had this many bytes left
inline void writeAll(const fs::path& p, const uint8_t* d, size_t n) { FILE* f = open(p, true); if (!f) throw Broken("cannot be written: " + p.filename().string()); bool ok = true; if (room >= 0 && (room -= (long long)n) < 0) { room = 0; n /= 2; ok = false; } ok = fwrite(d, 1, n, f) == n && ok; if (fclose(f) || !ok) throw Broken("cannot be written, is the disk full? " + p.filename().string()); }
inline void writeAll(const fs::path& p, const Bytes& b) { writeAll(p, b.data(), b.size()); }

// ---------- the parts of a .swf ----------
typedef std::initializer_list<int> Ints;
inline int U16(const Bytes& b, size_t o) { return b.at(o) | b.at(o + 1) << 8; }
inline uint32_t R32(const Bytes& b, size_t o) { return (uint32_t)U16(b, o) | (uint32_t)U16(b, o + 2) << 16; }
inline Bytes W(Ints v) { Bytes r; for (int x : v) { r.push_back((uint8_t)x); r.push_back((uint8_t)(x >> 8)); } return r; }
inline Bytes U32(uint32_t v) { return {(uint8_t)v, (uint8_t)(v >> 8), (uint8_t)(v >> 16), (uint8_t)(v >> 24)}; }
inline Bytes cut(const Bytes& b, uint64_t from, uint64_t to) { from = std::min<uint64_t>(from, b.size()); to = std::max(from, std::min<uint64_t>(to, b.size())); return Bytes(b.begin() + from, b.begin() + to); }
inline void add(Bytes& to, const Bytes& b) { to.insert(to.end(), b.begin(), b.end()); }
inline Bytes join(std::initializer_list<Bytes> all) { Bytes r; for (auto& b : all) add(r, b); return r; }
inline Bytes make(int kind, std::initializer_list<Bytes> parts = {}) { const Bytes d = join(parts); return join({W({kind << 6 | 63}), U32((uint32_t)d.size()), d}); }
inline Bytes named(const std::string& s) { Bytes r(s.begin(), s.end()); r.push_back(0); return r; }
inline Bytes zlib(const Bytes& d) { // not packed smaller, only in the form the client expects
    uint32_t a = 1, b = 0; for (uint8_t x : d) { a = (a + x) % 65521; b = (b + a) % 65521; } Bytes r = {0x78, 0x01}; size_t o = 0; do { const size_t n = std::min<size_t>(65535, d.size() - o); r.push_back(o + n == d.size()); add(r, W({(int)n, (int)~n})); r.insert(r.end(), d.begin() + o, d.begin() + o + n); o += n; } while (o < d.size());
    add(r, {(uint8_t)(b >> 8), (uint8_t)b, (uint8_t)(a >> 8), (uint8_t)a}); return r; }
struct Swf { uint8_t version; Bytes b; Swf(const Bytes& d) { version = d.at(3); if (d.at(0) != 'C') b = cut(d, 8, d.size()); else { if (d.size() < 10) throw Broken("cut off"); b = unzip::inflate(&d[0] + 10, d.size() - 10, 256u << 20); } }
    size_t start() const { return (5 + 4 * (b.at(0) >> 3) + 7) / 8 + 4; }
    Bytes with(const Bytes& more) const { const Bytes body = join({cut(b, 0, start()), more, cut(b, start(), b.size())}); return join({{'F', 'W', 'S', version}, U32((uint32_t)body.size() + 8), body}); } }; // right after the header
struct Tag { int kind; Bytes d; };
inline std::vector<Tag> tags(const Bytes& b, size_t o) { std::vector<Tag> r; while (o < b.size()) { const int h = U16(b, o); o += 2; uint64_t l = h & 63; if (l == 63) { l = R32(b, o); o += 4; } r.push_back({h >> 6, cut(b, o, o + l)}); if (!(h >> 6)) break; o = (size_t)std::min<uint64_t>(o + l, b.size()); } return r; }
inline std::string nameAt(const Bytes& d, size_t o, size_t* next = 0) { std::string s; while (d.at(o)) s += (char)d[o++]; if (next) *next = o + 1; return s; }
inline std::vector<std::pair<int, std::string>> exports(const Bytes& d) { std::vector<std::pair<int, std::string>> r; size_t o = 2; for (int k = U16(d, 0); k > 0; k--) { const int i = U16(d, o); r.push_back({i, nameAt(d, o + 2, &o)}); } return r; }
struct Bits { const Bytes* b; size_t p; Bits(const Bytes& from, size_t o) : b(&from), p(o * 8) {}
    int U(int n) { int v = 0; for (; n > 0; n--, p++) v = (int)((unsigned)v << 1 | (b->at(p >> 3) >> (7 - (p & 7)) & 1)); return v; } int S(int n) { const int v = U(n); return n > 0 && v >> (n - 1) ? v - (1 << n) : v; }
    void skip(int n) { p += n; if (n > 0 && (p - 1) >> 3 >= b->size()) throw Broken("cut off"); } size_t end() { p = (p + 7) / 8 * 8; return p / 8; } };
struct Write { Bytes b; int n = 0; Write& U(int v, int bits) { for (int i = bits - 1; i >= 0; i--, n++) { if (n % 8 == 0) b.push_back(0); if (v >> i & 1) b[n / 8] |= (uint8_t)(128 >> n % 8); } return *this; } };

inline Bytes fonts(const Bytes& from, const Bytes& swf) {
    const Swf f(from); const auto src = tags(f.b, f.start()); std::vector<int> order; std::map<int, std::string> names; for (auto& t : src) if (t.kind == 56) for (auto& p : exports(t.d)) { if (!names.count(p.first)) order.push_back(p.first); names[p.first] = p.second; }
    order.erase(std::remove_if(order.begin(), order.end(), [&](int i) { return names[i] != "_StandardFont" && names[i] != "_Headline"; }), order.end()); if (order.size() != 2) throw Broken("the game's fonts are not where they are expected");
    Bytes all; for (auto& t : src) if (t.kind == 75 || t.kind == 73) for (int k = 0; k < 2; k++) if (order[k] == U16(t.d, 0)) { add(all, make(t.kind, {W({60001 + k}), cut(t.d, 2, t.d.size())})); break; }
    for (int k = 0; k < 2; k++) add(all, make(56, {W({1, 60001 + k}), named(names[order[k]])})); return Swf(swf).with(all);
}

// ---------- icons ----------
inline bool digits(const std::string& s, size_t from) { if (s.size() <= from) return false; for (size_t i = from; i < s.size(); i++) if (s[i] < '0' || s[i] > '9') return false; return true; }
inline bool letters(const std::string& s, size_t from) { if (s.size() <= from) return false; for (size_t i = from; i < s.size(); i++) { const unsigned char c = s[i]; if (!((c >= '0' && c <= '9') || ((c | 32) >= 'a' && (c | 32) <= 'z') || c == '_')) return false; } return true; }
// A pattern is a list with | between: the name itself, or its beginning with # for digits and * for letters, digits and _ after it, at least one
inline bool wanted(const std::string& n, const char* patterns) { for (const char* p = patterns; *p;) { const char* e = strchr(p, '|'); const std::string w(p, e ? (size_t)(e - p) : strlen(p)); const char last = w.back(); const size_t k = w.size() - 1; if (last == '#' ? !n.compare(0, k, w, 0, k) && digits(n, k) : last == '*' ? !n.compare(0, k, w, 0, k) && letters(n, k) : n == w) return true; if (!e) break; p = e + 1; } return false; }
static const char* const want[][2] = {{"WalletController", "T#"}, {"MainMenuWindow", "T#|MailIcon"}, {"AgentSystem", "T#"}, {"MissionJournalWindow", "_Icon_Mission_*|_Icon_Modifier_*|_Icon_XP|_Icon_Cash|_Icon_Member"}, {"DialogueController", "_Icon_Modifier_*"}, {"ChallengeJournal", "_Icon_Mission_*"}, {"TargetInfo", "MT_*"}, {"Achievement", "NewNotification|checkmark|RewardIcon|FilthFilter"},
    {"CharacterSheet2D", "ItemBackground_Plain|ItemStroke_Plain|ItemBackground_Chakra0|ItemBackground_Chakra1|ItemBackground_Chakra2|ItemBackground_Chakra3|ItemBackground_Chakra4|ItemBackground_Chakra5|ItemBackground_Chakra6|ItemBackground_Chakra7|ItemBackground_Chakra8|ItemBackground_Chakra9|ItemStroke_Chakra0|ItemStroke_Chakra1|ItemStroke_Chakra2|ItemStroke_Chakra3|ItemStroke_Chakra4|ItemStroke_Chakra5|ItemStroke_Chakra6|ItemStroke_Chakra7|ItemStroke_Chakra8|ItemStroke_Chakra9|ItemBackground_Aegis2|ItemStroke_Aegis2|Sheet_*"},
    {"DressingRoom", "Slot_#"}, {"SkillHiveSimple", "BladesIcon|HammersIcon|FistsIcon|BloodIcon|ChaosIcon|ElementalsIcon|ShotgunsIcon|PistolsIcon|AssaultRiflesIcon|CastTimeIcon|ReCastTimeIcon"}, {"InspectionController", "LogoTemplar|LogoIlluminati|LogoDragon|Cloth_*"}, {"GroupSearch", ""}};
struct In { std::string file, ours, from; std::vector<std::string> way; }; // a step in the way: a name, or a number for a place by order
inline std::vector<In> inside() { std::vector<In> r; for (int i = 1; i < 8; i++) r.push_back({"CharacterSheet2D", "Sheet_Hint" + std::to_string(i), "Equipment", {"icon_chakra_" + std::to_string(i), "m_Watermark"}}); r.push_back({"CharacterSheet2D", "Sheet_HintW", "Equipment", {"icon_firstweapon", "m_Watermark"}}); r.push_back({"CharacterSheet2D", "Sheet_Ground", "Equipment", {"1"}}); r.push_back({"CharacterSheet2D", "Sheet_Level", "CharacterSheet2DContent", {"m_NameBox", "1"}});
    for (const char* n : {"Headgear1", "Headgear2", "Hats", "Neck", "Chest", "Back", "Leg", "Hands", "Feet", "Multislot"}) r.push_back({"InspectionController", std::string("Cloth_") + n, "InspectionWindow", {std::string("m_ClothingIcon") + n}}); return r; }
inline std::vector<In> parts() { std::vector<In> r; const char* t[] = {"Charisma", "Dexterity", "Intelligence", "Power", "Resilience", "Supernatural"}; for (int i = 0; i < 6; i++) r.push_back({"AgentSystem", "Icon_Trait_" + std::to_string(118 + i), "RosterIcon", {"m_TraitCategories", std::string("m_") + t[i]}}); for (int i = 1; i < 4; i++) r.push_back({"AgentSystem", "Icon_Stat_" + std::to_string(i), "RosterIcon", {"m_Stat" + std::to_string(i), ""}}); r.push_back({"AgentSystem", "Icon_Clock", "MissionSlot", {"m_DurationIcon"}});
    for (auto& g : {std::make_pair("Tank", "Tank"), std::make_pair("Damage", "DPS"), std::make_pair("Healer", "Healer")}) { const std::string n = std::string("Icon_Role_") + g.first, from = std::string(g.second) + "Icon"; r.push_back({"GroupSearch", n, from + "Enabled", {}}); r.push_back({"GroupSearch", n + "_Off", from + "Disabled", {}}); } return r; }
inline int shapeVersion(int k) { return k == 2 ? 1 : k == 22 ? 2 : k == 32 ? 3 : k == 83 ? 4 : 0; }
inline bool isPicture(int k) { return k == 6 || k == 20 || k == 21 || k == 35 || k == 36 || k == 90; }
inline size_t matrix(const Bytes& b, size_t o) { Bits r(b, o); for (int i = 0; i < 2; i++) if (r.U(1)) { const int n = r.U(5); r.skip(2 * n); } const int n = r.U(5); r.skip(2 * n); return r.end(); }
inline size_t rect(const Bytes& b, size_t o) { Bits r(b, o); const int n = r.U(5); r.skip(4 * n); return r.end(); }
inline bool unseen(const Bytes& b, size_t o) { Bits r(b, o); const int plus = r.U(1), mul = r.U(1), n = r.U(4); int m = 256, a = 0; if (mul) for (int i = 0; i < 4; i++) m = r.S(n); if (plus) for (int i = 0; i < 4; i++) a = r.S(n); return m + a <= 0; }
inline size_t colour(const Bytes& b, size_t o) { Bits r(b, o); int k = r.U(1); k += r.U(1); const int n = r.U(4); r.skip(4 * k * n); return r.end(); }
typedef std::vector<size_t> Found;
inline size_t one(const Bytes& b, size_t o, int v, Found& found) { const int t = b.at(o); o++; const int size = v > 2 ? 4 : 3; if (t == 0) return o + size; if (t == 0x10 || t == 0x12 || t == 0x13) { o = matrix(b, o); return o + 1 + (b.at(o) & 15) * (size + 1) + (t == 0x13 ? 2 : 0); } if (t >= 0x40 && t <= 0x43) { found.push_back(o); return matrix(b, o + 2); } throw Broken("fill " + std::to_string(t)); }
inline size_t fills(const Bytes& b, size_t o, int v, Found& found) { int n = b.at(o); o++; if (n == 255 && v > 1) { n = U16(b, o); o += 2; } for (; n > 0; n--) o = one(b, o, v, found); return o; }
inline size_t lines(const Bytes& b, size_t o, int v, Found& found) { int n = b.at(o); o++; if (n == 255) { n = U16(b, o); o += 2; } for (; n > 0; n--) { o += 2; if (v < 4) { o += v > 2 ? 4 : 3; continue; } const int f = b.at(o); o += 2; if ((f >> 4 & 3) == 2) o += 2; if (f & 8) o = one(b, o, v, found); else o += 4; } return o; }
inline Found pictures(const Bytes& b, int v) {
    size_t o = rect(b, 2); Found found; if (v == 4) o = rect(b, o) + 1; o = fills(b, o, v, found); o = lines(b, o, v, found); Bits r(b, o); int f = r.U(4), l = r.U(4);
    for (;;) { if (r.U(1)) { if (r.U(1)) { const int n = r.U(4) + 2; if (r.U(1)) r.skip(2 * n); else { r.U(1); r.skip(n); } } else { const int n = r.U(4) + 2; r.skip(4 * n); } continue; }
        const int k = r.U(5); if (!k) return found; if (k & 1) { const int n = r.U(5); r.skip(2 * n); } if (k & 2) r.skip(f); if (k & 4) r.skip(f); if (k & 8) r.skip(l); if (k & 16) { size_t e = fills(b, r.end(), v, found); e = lines(b, e, v, found); r = Bits(b, e); f = r.U(4); l = r.U(4); } }
}
struct Copy {
    std::map<int, Tag> defs; std::map<std::string, int> names; std::map<int, int> made; std::vector<Bytes> out; int next, deep = 0;
    Copy(const Swf& f, int first) : next(first) { for (auto& t : tags(f.b, f.start())) { const int c = t.kind; if (shapeVersion(c) || isPicture(c) || c == 39 || c == 46 || c == 84 || c == 11 || c == 33 || c == 37 || c == 7 || c == 34) defs[U16(t.d, 0)] = t; else if (c == 56) for (auto& p : exports(t.d)) names[p.second] = p.first; } }
    const Tag& def(int i) const { auto f = defs.find(i); if (f == defs.end()) throw Broken("no part " + std::to_string(i)); return f->second; }
    int name(const std::string& n) const { auto f = names.find(n); if (f == names.end()) throw Broken("no part " + n); return f->second; }
    int in(int i, const std::string& where) const { const bool byOrder = digits(where, 0); int n = 0; for (auto& t : tags(def(i).d, 4)) { const int c = t.kind; const Bytes& x = t.d; if (c == 1) break; if ((c != 26 && c != 70) || !(x.at(0) & 2)) continue; const int f = x[0]; size_t o = c == 26 ? 5 : 6; if (f & 4) o = matrix(x, o); if (f & 8) o = colour(x, o); if (f & 16) o += 2; if (byOrder ? n == atoi(where.c_str()) : (f & 32) && nameAt(x, o) == where) return U16(x, c == 26 ? 3 : 4); n++; } throw Broken("no part " + where); }
    int nested(const In& w) const { int i = name(w.from); for (auto& step : w.way) { bool got = false; for (auto& t : tags(def(i).d, 4)) { const int c = t.kind; const Bytes& x = t.d; if ((c != 26 && c != 70) || !(x.at(0) & 2) || (c == 70 && x.at(1) & 8)) continue; const int a = c == 26 ? 3 : 4; size_t o = x[0] & 4 ? matrix(x, a + 2) : a + 2; if (x[0] & 8) o = colour(x, o); if (x[0] & 16) o += 2; if ((x[0] & 32 ? nameAt(x, o) : "") == step && def(U16(x, a)).kind == 39) { i = U16(x, a); got = true; break; } } if (!got) throw Broken("no part " + step); } return i; }
    int lighter(int i) { Write w; w.U(3, 2).U(11, 4); for (int v : {40, 40, 40, 700, 170, 185, 205, 0}) w.U(v, 11); const int n = next++; out.push_back(make(39, {W({n, 1}), make(26, {{10, 1, 0}, W({i}), w.b}), make(1), make(0)})); return n; }
    static void put(Bytes& d, size_t o, int v) { (void)d.at(o + 1); d[o] = (uint8_t)v; d[o + 1] = (uint8_t)(v >> 8); }
    int take(int i) { if (auto f = made.find(i); f != made.end()) return f->second; if (deep > 100) throw Broken("a part inside itself"); struct Level { int& n; Level(int& d) : n(d) { n++; } ~Level() { n--; } } level(deep);
        const Tag& t = def(i); Bytes d = t.d; const int c = t.kind; if (shapeVersion(c)) { for (size_t o : pictures(d, shapeVersion(c))) if (U16(d, o) != 65535) put(d, o, take(U16(d, o))); } else if (c == 39) d = join({{0, 0, 1, 0}, still(d)}); else if (!isPicture(c)) throw Broken("kind " + std::to_string(c));
        const int n = made[i] = next++; out.push_back(make(c, {W({n}), cut(d, 2, d.size())})); return n; }
    Bytes still(const Bytes& d) { Bytes r; for (auto& t : tags(d, 4)) { const int c = t.kind; Bytes x = t.d; if (c == 1) break; if (c != 26 && c != 70) continue; const int f = x.at(0); const size_t o = c == 26 ? 3 : 4; if (!(f & 2) || f & 1 || (c == 70 && x.at(1) & 8)) continue; const size_t m = f & 4 ? matrix(x, o + 2) : o + 2; if (f & 8 && unseen(x, m)) continue; put(x, o, take(U16(x, o))); x[0] &= 127; add(r, make(c, {x})); } add(r, make(1)); add(r, make(0)); return r; }
    bool attempt(const std::string& n, Said& bad, const std::function<int()>& get, int& got) { const size_t kept = out.size(); const int was = next; const auto before = made; try { got = get(); return true; } catch (const std::exception& e) { next = was; made = before; out.resize(kept); bad.push_back(n + ": " + e.what()); return false; } } // all of it or nothing
};
inline Bytes icons(const fs::path& folder, const Bytes& swf, Said& said) {
    int first = 61000; Bytes all; std::vector<std::string> order; Said bad; std::map<std::string, int> have; const auto ins = inside(), pts = parts();
    for (auto& w : want) { const std::string file = w[0]; std::unique_ptr<Copy> src; try { src.reset(new Copy(Swf(readAll(folder / (file + ".swf"))), first)); } catch (const std::exception& e) { bad.push_back(file + ".swf: " + e.what()); continue; }
        for (auto& p : ins) if (p.file == file) try { int i = src->name(p.from); for (auto& s : p.way) i = src->in(i, s); src->names[p.ours] = i; } catch (const std::exception& e) { bad.push_back(p.ours + ": " + e.what()); }
        int got = 0; const auto names = src->names; for (auto& n : names) { if (have.count(n.first) || !wanted(n.first, w[1])) continue; if (src->attempt(n.first, bad, [&] { return src->take(n.second); }, got)) { order.push_back(n.first); have[n.first] = got; } }
        for (auto& p : pts) if (p.file == file && src->attempt(p.ours, bad, [&] { const int i = src->take(src->nested(p)); return p.ours.find("_Stat_") != std::string::npos ? src->lighter(i) : i; }, got)) { if (!have.count(p.ours)) order.push_back(p.ours); have[p.ours] = got; }
        for (auto& b : src->out) add(all, b); first = src->next; }
    for (auto& n : order) add(all, make(56, {W({1, have[n]}), named("Swl_" + n.substr(std::min(n.find_first_not_of('_'), n.size())))})); if (first > 64000) throw Broken("too many parts");
    said.push_back("icons of the game: " + std::to_string(order.size())); for (auto& b : bad) said.push_back("  left out " + b); return Swf(swf).with(all);
}

// ---------- signs on the map ----------
static const char* const signs[] = {"arrowself", "player", "playerdirection", "player_dragons", "player_illuminati", "player_templars", "shop", "missiongiver", "missiongiver_new", "missionitem", "missionitem_new", "questlocation", "questdirection", "resurrectionpoint", "resurrectionpoint_red", "tracking", "marker", "marker_green", "tower", "facility", "boss", "boss_grey", "enemy_spawns", "npc_help", "radar_blip", "energy_cybernetic", "tombstone", "tombstonedirection",
    "entrance_zone", "entrance_dungeon", "entrance_agartha", "npc", "control_dragons", "control_illuminati", "control_templars", "spawn_dragons", "spawn_illuminati", "spawn_templars", "hotspot", "vendor", "vendor_pvp", "bank", "tradepost", "hairsalon", "facial"};
inline Bytes tga(const Bytes& d, int& w, int& h) {
    const int kind = d.at(2), z = d.at(16) / 8; size_t o = 18 + d.at(0); w = U16(d, 12); h = U16(d, 14); if ((kind != 2 && kind != 10) || (z != 3 && z != 4) || w > 4096 || h > 4096) throw Broken("an unknown kind of picture"); Bytes px((size_t)w * h * z);
    if (kind == 2) { if (d.size() < o + px.size()) throw Broken("cut off"); std::copy(d.begin() + o, d.begin() + o + px.size(), px.begin()); }
    else for (size_t at = 0; at < px.size();) { const int c = d.at(o++); size_t n = (size_t)((c & 127) + 1) * z; if (at + n > px.size()) throw Broken("too long"); if (c & 128) { for (size_t i = 0; i < n; i++) px[at + i] = d.at(o + i % z); o += z; } else { for (size_t i = 0; i < n; i++) px[at + i] = d.at(o + i); o += n; } at += n; }
    Bytes r; r.reserve((size_t)w * h * 4); for (int y = 0; y < h; y++) { size_t i = (size_t)(d.at(17) & 32 ? y : h - 1 - y) * w * z; for (int x = 0; x < w; x++, i += z) { const int a = z == 4 ? px[i + 3] : 255; r.push_back((uint8_t)a); for (int k = 2; k >= 0; k--) r.push_back((uint8_t)(px[i + k] * a / 255)); } } return r; }
inline Bytes place(int x, int y) { Write w; w.U(1, 1).U(22, 5).U(20 << 16, 22).U(20 << 16, 22).U(0, 1).U(15, 5).U(x, 15).U(y, 15); return w.b; } // 20 units a pixel, moved to x, y
inline void edges(Write& s, int x, int y) { const int d[] = {x, y, -x, -y}; for (int i = 0; i < 4; i++) s.U(3, 2).U(14, 4).U(0, 1).U(i % 2, 1).U(d[i], 16); }
inline Bytes mapSigns(const fs::path& folder, const Bytes& swf, Said& said) {
    Bytes all, names; int i = 64001, found = 0; for (const char* n : signs) { const fs::path p = folder / (std::string("minimap_") + n + ".tga"); std::error_code ec; if (!fs::exists(p, ec)) { said.push_back(std::string("map signs: no ") + n); continue; }
        int w, h; const Bytes px = tga(readAll(p), w, h); const int X = w * 10, Y = h * 10; Write b, s; b.U(16, 5).U(-X, 16).U(X, 16).U(-Y, 16).U(Y, 16); s.U(5, 6).U(16, 5).U(-X, 16).U(-Y, 16).U(1, 1); edges(s, 2 * X, 2 * Y); s.U(0, 6);
        add(all, make(36, {W({i}), {5}, W({w, h}), zlib(px)})); add(all, make(32, {W({i + 1}), b.b, {1, 0x41}, W({i}), place(-X, -Y), {0, 0x10}, s.b})); add(all, make(39, {W({i + 2, 1}), make(26, {{6}, W({1, i + 1}), Bytes(1)}), make(1), make(0)})); add(names, W({i + 2})); add(names, named(std::string("map_") + n)); found++; i += 3; }
    add(all, make(56, {W({found}), names})); said.push_back("map signs: " + std::to_string(found)); return Swf(swf).with(all);
}

// ---------- maps ----------
struct Spot { int f; uint32_t o, l; }; struct Tile { int x, y; Bytes jpg; }; struct Level { uint32_t c, r; std::vector<uint32_t> t; };
inline Bytes box(int w, int h) { Write b; b.U(17, 5).U(0, 17).U(w, 17).U(0, 17).U(h, 17); return b.b; }
inline Bytes picture(const std::vector<Tile>& tiles, int size, int border, const int* crop) {
    int wide = 0, high = 0; for (auto& t : tiles) { wide = std::max(wide, t.x + size); high = std::max(high, t.y + size); } if (crop) { wide = crop[0]; high = crop[1]; } Bytes r = make(9, {Bytes(3)}), f; Write s; int nf = 0; while (tiles.size() >> nf) nf++;
    for (size_t i = 0; i < tiles.size(); i++) { const Tile& t = tiles[i]; add(r, make(21, {W({(int)i + 1}), t.jpg})); f.push_back(0x41); add(f, W({(int)i + 1})); add(f, place((t.x - border) * 20, (t.y - border) * 20)); s.U(5, 6).U(16, 5).U(t.x * 20, 16).U(t.y * 20, 16).U((int)i + 1, nf); edges(s, (crop ? crop[0] : size) * 20, (crop ? crop[1] : size) * 20); }
    s.U(0, 6); add(r, make(2, {W({100}), box(wide * 20, high * 20), {(uint8_t)tiles.size()}, f, {0, (uint8_t)(nf << 4)}, s.b})); add(r, make(26, {{6}, W({1, 100}), Bytes(1)})); add(r, make(1)); add(r, make(0)); const Bytes body = join({box(wide * 20, high * 20), {0, 0x1e, 1, 0}, r}); return join({{'F', 'W', 'S', 8}, U32((uint32_t)body.size() + 8), body});
}
// Into the folder <to>, which is made. have: the stamp of what is there already; if that is the same, nothing is made and the answer is false
inline bool maps(const fs::path& game, const fs::path& to, const std::string& have, Said& said) {
    const Bytes idx = readAll(game / "RDB" / "le.idx"); const uint64_t n = idx.size() < 28 ? 0 : R32(idx, 24); if (idx.size() <= 28 + 36 * n || memcmp(&idx[0], "IBDR", 4)) throw Broken("unknown index of the game's resources"); std::map<uint32_t, Spot> lists, data;
    for (uint64_t i = 0; i < n; i++) { const uint32_t t = R32(idx, (size_t)(28 + 8 * i)); if (t != 1010012 && t != 1010013) continue; const size_t o = (size_t)(28 + 8 * n + 28 * i); (t == 1010012 ? lists : data)[R32(idx, (size_t)(32 + 8 * i))] = {idx.at(o), R32(idx, o + 4), R32(idx, o + 8)}; }
    std::map<uint32_t, std::set<int>> all; std::map<uint32_t, uint32_t> also; for (auto& e : lists) { auto d = data.find(e.first); if (e.second.f == 255 || d == data.end() || d->second.f == 255) continue; all[e.first & 0xFFFFFF].insert((int)(e.first >> 24)); } // 255: not downloaded yet
    for (auto& e : data) { if (e.first >> 24 || all.count(e.first)) continue; for (auto& m : all) if (m.first / 10 == e.first / 10 && m.second.count(0)) { const double l = data[m.first].l; if (fabs(l - e.second.l) < l * .1) { also[e.first] = m.first; break; } } } // the same picture under a number next to it
    std::string sign = "swlpad_update 1"; for (auto& e : all) { sign += ";" + std::to_string(e.first) + ":"; for (int v : e.second) sign += std::to_string(v) + ","; } for (auto& e : also) sign += ";" + std::to_string(e.first) + "=" + std::to_string(e.second); if (sign == have) return false; // the number goes up when something here changes
    fs::create_directories(to); std::string rows = "<Maps>\n"; int places = 0; uint64_t total = 0; auto read = [&](const Spot& s) { char f[16]; snprintf(f, sizeof f, "%02d.rdbdata", s.f); return readAt(game / "RDB" / f, s.o, s.l); };
    for (auto& e : all) { const uint32_t m = e.first; const std::string num = std::to_string(m); int size[2] = {0, 0}; std::vector<int> good;
        for (int v : e.second) { const uint32_t key = m | (uint32_t)v << 24; const Bytes d = read(lists[key]); std::vector<uint32_t> w(d.size() / 4); for (size_t i = 0; i < w.size(); i++) w[i] = R32(d, 4 * i); const std::string kind(d.begin(), d.begin() + std::min<size_t>(4, d.size())); uint32_t levels; size_t o; if (kind == "MTIL" && w.at(1) == 2) { levels = w.at(3); o = 4; } else if (kind == "MTI1") { levels = w.at(1); o = 2; } else { said.push_back("maps: " + num + " has an unknown kind of list"); continue; }
            std::vector<Level> L; for (; levels > 0; levels--) { Level a; a.c = w.at(o); a.r = w.at(o + 1); o += 4; const uint64_t k = 2ull * a.c * a.r; if (a.c > 4096 || a.r > 4096 || o > w.size() || w.size() - o < k) throw Broken("a list of maps that is cut off"); a.t.assign(w.begin() + o, w.begin() + o + (size_t)k); o += (size_t)k; L.push_back(a); }
            if (o != w.size() || L.size() < 3) { said.push_back("maps: " + num + " is not laid out as expected"); continue; }
            const Bytes J = read(data[key]); const Level &fine = L[L.size() - 1], &use = L[L.size() - 2]; const int c = (int)use.c, r = (int)use.r, whole[] = {(int)fine.c * 64, (int)fine.r * 64}; if (!size[0]) { size[0] = whole[0]; size[1] = whole[1]; } auto jpgAt = [&](const Level& l, size_t i) { return cut(J, l.t.at(2 * i), (uint64_t)l.t.at(2 * i) + l.t.at(2 * i + 1)); };
            std::vector<Bytes> jpg; bool fits = whole[0] == size[0] && whole[1] == size[1]; for (int i = 0; i < c * r; i++) { jpg.push_back(jpgAt(use, i)); const Bytes& j = jpg.back(); if (j.size() < 2 || j[0] != 0xFF || j[1] != 0xD8) fits = false; } if (!fits) { said.push_back("maps: " + num + " does not fit"); continue; }
            const std::string name = num + "_" + std::to_string(v); auto put = [&](const std::string& f, const Bytes& b) { writeAll(to / (f + ".swf"), b); total += b.size(); }; const int big = std::max(size[0], size[1]); const int crop[] = {(int)(512ll * size[0] / big), (int)(512ll * size[1] / big)}; put(name, picture({{0, 0, jpgAt(L[0], 0)}}, 512, 0, crop));
            for (int by = 0; by < r; by += 2) for (int bx = 0; bx < c; bx += 2) { std::vector<Tile> four; for (int y = by; y < std::min(r, by + 2); y++) for (int x = bx; x < std::min(c, bx + 2); x++) four.push_back({x % 2 * 256, y % 2 * 256, jpg[(size_t)y * c + x]}); put(name + "_" + std::to_string(bx / 2) + "_" + std::to_string(by / 2), picture(four, 256, 4, 0)); }
            good.push_back(v); }
        if (!good.empty()) { rows += "<M i=\"" + num + "\" w=\"" + std::to_string(size[0]) + "\" h=\"" + std::to_string(size[1]) + "\" v=\""; for (size_t i = 0; i < good.size(); i++) rows += (i ? "," : "") + std::to_string(good[i]); rows += "\"/>\n"; places++; } }
    for (auto& e : also) rows += "<M i=\"" + std::to_string(e.first) + "\" as=\"" + std::to_string(e.second) + "\"/>\n"; rows += "</Maps>\n"; writeAll(to / "maps.xml", (const uint8_t*)rows.data(), rows.size()); writeAll(to / "stamp", (const uint8_t*)sign.data(), sign.size());
    said.push_back("maps: " + std::to_string(places) + " places, " + std::to_string(also.size()) + " more that share a picture, " + std::to_string(total >> 20) + " MB"); return true;
}

// ---------- the game's keys, with ours: as keys.sh ----------
static const char keysMark[] = "made by swl-controller";
inline std::string keys(const Bytes& theirs) { // empty: the file looks different, leave the keys alone
    std::string s, in(theirs.begin(), theirs.end()); if (!in.compare(0, 3, "\xEF\xBB\xBF")) in.erase(0, 3); for (size_t i = 0; i < in.size(); i++) { if (in[i] == '\r') { s += '\n'; if (i + 1 < in.size() && in[i + 1] == '\n') i++; } else s += in[i]; }
    const std::string a = "<HotKeyGroup label=\"Hotkeys_Targeting\">", c = "<HotKey id=\"Chat_Activate\" key1=\"ENTER\"", label = "label=\"&lt;localized token=Hotkeys_Combat_Targetlock /&gt;\""; auto once = [&](const std::string& x) { const size_t p = s.find(x); return p != std::string::npos && s.find(x, p + 1) == std::string::npos; }; if (!once(a) || !once(c)) return "";
    s.insert(s.find(a) + a.size(), "\n    <HotKey id=\"Target_HostilePrevious\" key1=\"F6\" " + label + "/>\n    <HotKey id=\"Target_HostileNext\" key1=\"F7\" " + label + "/>"); s.insert(s.find(c) + c.size(), " key2=\"SLASH\""); return s + "<!-- " + keysMark + " -->\n";
}
// All of it. bar, login, small: our three .swf files as they come in a release, which are changed
inline void all(const fs::path& game, Bytes& bar, Bytes& login, Bytes& small, Bytes& desk, Said& said) {
    const fs::path gui = game / "Data" / "Gui" / "Default", flash = gui / "Flash"; const Bytes font = readAll(flash / "gfxfontlib.swf"); try { bar = icons(flash, bar, said); } catch (const std::exception& e) { said.push_back(std::string("without the game's icons, the UI writes words instead: ") + e.what()); }
    bar = fonts(font, bar); bar = mapSigns(gui / "gfx" / "WorldmapGUI", bar, said); login = fonts(font, login); small = fonts(font, small); desk = fonts(font, desk);
}
}
