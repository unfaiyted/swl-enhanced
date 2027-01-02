// Which files of the game belong to clothes, weapons and figures, which of them this computer lacks, and how much that is. "Full client" does not bring them: they belong to no package of Funcom's, so the game fetches each when somebody wears it, and the picture waits for it.
// Only reads. The launcher's part and the game's use the same: whoever wants the index from the program's memory instead of the file hands in his own entries. No Windows calls but those that open a file, so test/extras_test.cpp runs all of it under Linux.
// And of the small files a loading screen waits for: readZones, below.
// The way: every model has a list (kind 1010030) that names the file it was made from and its meshes (1010001) and textures (1010004). All lists must be looked at once to know which are clothes, 340 MB; what they say is kept in a file of ours with the checksum of each list, so after a patch only the lists that are new are read.
#pragma once
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <algorithm>
#include <functional>
#include <memory>
#include <string>
#include <unordered_map>
#include <vector>
#ifdef _WIN32
#include <windows.h>
#endif
namespace extras {
typedef uint8_t U8; typedef uint32_t U; typedef uint64_t U64;
enum : U { MESH = 1010001, TEXTURE = 1010004, LIST = 1010030, SHADE = 1010043, ZONE = 1010039, GONE = 255, TEX = 0x80000000u, MOST = 4000000, LONGEST = 4u << 20, MAGIC = 0x31585753, HEAD = 28 };
enum Group : U8 { NONE, CLOTHES, WEAPONS, FIGURES, LOADING /* shadows of a zone's rooms and houses: fetched first, see readZones */, GROUPS }; // LOADING first, then in this order. The first four stand in our file, so their numbers stay
inline U turnOf(Group g) { return g % LOADING; }
enum Flag : U8 { PACKAGE = 1 /* in a package: the launcher's own business */, NEVER = 2 /* the launcher passes it over */, REFUSED = 0x40 };
struct Entry { U kind, id; U8 file, flags, lang[2]; U at, size; U8 hash[16]; }; static_assert(sizeof(Entry) == 36, "two parts of the index side by side: 8 bytes and 28");
inline U64 hashOf(const Entry& e) { U64 h; memcpy(&h, e.hash, 8); return h; }

// ---------- files ----------
// Open for as short as possible and for everybody else to read, write and replace: the launcher puts a new index in the place of the old one
class File {
#ifdef _WIN32
    HANDLE h = INVALID_HANDLE_VALUE;
public: explicit File(const std::string& p) { h = CreateFileA(p.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); } ~File() { if (h != INVALID_HANDLE_VALUE) CloseHandle(h); } bool good() const { return h != INVALID_HANDLE_VALUE; }
    bool read(U64 at, void* to, U n) { OVERLAPPED o = {}; o.Offset = (DWORD)at; o.OffsetHigh = (DWORD)(at >> 32); DWORD got = 0; return !n || (ReadFile(h, to, n, &got, &o) && got == n); }
    U64 size() { LARGE_INTEGER s; return GetFileSizeEx(h, &s) ? (U64)s.QuadPart : 0; }
#else
    FILE* f;
public: explicit File(const std::string& p) : f(fopen(p.c_str(), "rb")) {} ~File() { if (f) fclose(f); } bool good() const { return f; }
    bool read(U64 at, void* to, U n) { return !n || (!fseeko(f, (off_t)at, SEEK_SET) && fread(to, 1, n, f) == n); }
    U64 size() { return fseeko(f, 0, SEEK_END) ? 0 : (U64)ftello(f); }
#endif
    File(const File&) = delete; File& operator=(const File&) = delete; };

// ---------- the index ----------
// RDB/le.idx: "IBDR", version, checksum, how many; then kind and id of all, sorted; then 28 bytes for each. Of its 27 MB only these five kinds stay in memory (8 MB, 5 after readZones). False: not as expected, or cut off
enum { KINDS = 5 }; static const U kindOf[KINDS] = {LIST, MESH, TEXTURE, SHADE, ZONE};
struct Index { std::vector<Entry> lists, meshes, textures, shades, zones; // each sorted by id. shades: after readZones only those a zone can ask for
    std::vector<Entry>* of(U kind) { return kind == LIST ? &lists : kind == MESH ? &meshes : kind == TEXTURE ? &textures : kind == SHADE ? &shades : kind == ZONE ? &zones : 0; } const std::vector<Entry>* of(U kind) const { return const_cast<Index*>(this)->of(kind); }
    const Entry* find(U kind, U id) const { const auto* o = of(kind); if (!o) return 0; const auto& v = *o; auto i = std::lower_bound(v.begin(), v.end(), id, [](const Entry& e, U id) { return e.id < id; }); return i != v.end() && i->id == id ? &*i : 0; } };
inline bool readIndex(const std::string& path, Index& x) {
    x = Index(); File f(path); U head[7]; if (!f.good() || !f.read(0, head, HEAD) || memcmp(head, "IBDR", 4) || !head[6] || head[6] > MOST || f.size() < HEAD + 36ull * head[6]) return false;
    const U n = head[6]; enum { STEP = 65536 }; std::vector<U> k(STEP * 2); U from[KINDS] = {}; U64 last = 0;
    for (U i = 0; i < n; i += STEP) { const U m = std::min<U>(STEP, n - i); if (!f.read(HEAD + 8ull * i, k.data(), m * 8)) return false;
        for (U j = 0; j < m; j++) { const U64 now = (U64)k[j * 2] << 32 | k[j * 2 + 1]; if (i + j && now <= last) return false; last = now; if (auto* v = x.of(k[j * 2])) { if (v->empty()) from[std::find(kindOf, kindOf + KINDS, k[j * 2]) - kindOf] = i + j; Entry e = {}; e.kind = k[j * 2]; e.id = k[j * 2 + 1]; v->push_back(e); } } }
    std::vector<U8> b; for (int w = 0; w < KINDS; w++) { auto* v = x.of(kindOf[w]); const U at = from[w], all = (U)v->size(); for (U i = 0; i < all; i += STEP) { const U m = std::min<U>(STEP, all - i); b.resize(m * 28); if (!f.read(HEAD + 8ull * n + 28ull * (at + i), b.data(), m * 28)) return false; for (U j = 0; j < m; j++) memcpy((char*)&(*v)[i + j] + 8, &b[j * 28], 28); } } // sorted, so each kind stands in one piece
    return !x.lists.empty(); }

// ---------- one list ----------
inline bool digit(char c) { return c >= '0' && c <= '9'; } inline char low(char c) { return c >= 'A' && c <= 'Z' ? c + 32 : c; }
inline U number(const char* p, const char* end) { U64 v = 0; int n = 0; while (p < end && digit(*p) && n++ < 10) v = v * 10 + (*p++ - '0'); return n && n < 11 && v < TEX && (p == end || !digit(*p)) ? (U)v : 0; }
// Made from gfx\gear\clothing\..., gfx\gear\weapon\..., gfx\character\...; either slash, any case. The rest of gfx\gear (what people of the game hold) goes with the figures
inline Group groupOf(const char* p, const char* end) {
    for (; end - p > 4; p++) { if (low(*p) != 'g' || low(p[1]) != 'f' || low(p[2]) != 'x' || (p[3] != '\\' && p[3] != '/')) continue; std::string part[2]; const char* q = p + 3; for (auto& s : part) { while (q < end && (*q == '\\' || *q == '/')) q++; while (q < end && *q != '\\' && *q != '/' && *q != '"' && s.size() < 32) s += low(*q++); }
        return part[0] == "character" ? FIGURES : part[0] != "gear" ? NONE : part[1] == "clothing" ? CLOTHES : part[1] == "weapon" ? WEAPONS : FIGURES; }
    return NONE; }
struct Found { Group group = NONE; std::vector<U> refs; }; // refs: an id of a mesh, or with TEX one of a texture; each once
inline bool readList(const U8* d, U n, U id, Found& o) { // false: this is not that list
    o = Found(); U head[2]; if (n < 12) return false; memcpy(head, d, 8); if (head[0] != LIST || head[1] != id) return false; const char *b = (const char*)d + 8, *end = (const char*)d + n; o.group = groupOf(b, end); if (!o.group) return true;
    static const char mesh[] = "<RenderMesh file=\""; const size_t l = sizeof mesh - 1; for (const char* p = b; (p = (const char*)memchr(p, '<', end - p)); p++) if ((size_t)(end - p) > l && !memcmp(p, mesh, l)) if (const U v = number(p + l, end)) o.refs.push_back(v);
    for (const char* p = b; (p = (const char*)memchr(p, ':', end - p)); p++) if (p - b >= 7) { const bool t = !memcmp(p - 7, "1010004", 7); if (t || !memcmp(p - 7, "1010001", 7)) if (const U v = number(p + 1, end)) o.refs.push_back(t ? v | TEX : v); }
    std::sort(o.refs.begin(), o.refs.end()); o.refs.erase(std::unique(o.refs.begin(), o.refs.end()), o.refs.end()); return true; }

// ---------- what all lists say, and our file of it ----------
struct Known { U id; U64 hash; Group group; U from, n; }; struct Book { std::vector<Known> lists; std::vector<U> refs; U unread = 0; }; // lists sorted by id; unread: not here or not as expected, so not known, and asked again the next time
typedef std::function<bool(const Entry&, U8* to)> ReadFn; typedef std::function<bool(U done, U all)> GoOn; // goOn: false stops. Called before each list
enum Result { SAME /* the old book is right */, MADE, STOPPED, ODD /* too much is not as expected: nothing is to be done with it */ };
inline Result make(const Book& old, const std::vector<Entry>& lists, const ReadFn& read, const GoOn& goOn, Book& o) {
    o = Book(); std::vector<Found> got(lists.size()); std::vector<U8> state(lists.size()); /* 1 from the old book, 2 read */ std::vector<U> todo, was(lists.size()); size_t j = 0;
    for (size_t i = 0; i < lists.size(); i++) { while (j < old.lists.size() && old.lists[j].id < lists[i].id) j++; if (j < old.lists.size() && old.lists[j].id == lists[i].id && old.lists[j].hash == hashOf(lists[i])) { state[i] = 1; was[i] = (U)j; } else todo.push_back((U)i); }
    if (todo.empty() && old.lists.size() == lists.size()) { o = old; return SAME; }
    std::sort(todo.begin(), todo.end(), [&](U a, U b) { const Entry &x = lists[a], &y = lists[b]; return x.file != y.file ? x.file < y.file : x.at < y.at; }); // forwards through the disk
    std::vector<U8> b; U done = 0; for (U i : todo) { if (!goOn(done++, (U)todo.size())) return STOPPED; const Entry& e = lists[i]; if (e.file == GONE || e.size < 12 || e.size > LONGEST) { o.unread++; continue; } b.resize(e.size); if (!read(e, b.data()) || !readList(b.data(), e.size, e.id, got[i])) { o.unread++; continue; } state[i] = 2; }
    if (o.unread > 50 + lists.size() / 50) return ODD;
    for (size_t i = 0; i < lists.size(); i++) { if (!state[i]) continue; Known k = {lists[i].id, hashOf(lists[i]), NONE, (U)o.refs.size(), 0}; if (state[i] == 1) { const Known& w = old.lists[was[i]]; k.group = w.group; k.n = w.n; o.refs.insert(o.refs.end(), old.refs.begin() + w.from, old.refs.begin() + w.from + w.n); } else { k.group = got[i].group; k.n = (U)got[i].refs.size(); o.refs.insert(o.refs.end(), got[i].refs.begin(), got[i].refs.end()); } o.lists.push_back(k); }
    return MADE; }
// As a file: magic, a sum over the rest, how many lists, how many refs, the lists in 16 bytes each, the refs. Anything odd is as if there were none
inline U sum(const U* p, size_t n) { U h = 2166136261u; while (n--) h = (h ^ *p++) * 16777619u; return h; }
inline std::vector<U> pack(const Book& b) { std::vector<U> o = {MAGIC, 0, (U)b.lists.size(), (U)b.refs.size()}; for (auto& k : b.lists) { o.push_back(k.id); o.push_back((U)k.hash); o.push_back((U)(k.hash >> 32)); o.push_back((U)k.group | k.n << 8); } o.insert(o.end(), b.refs.begin(), b.refs.end()); o[1] = sum(&o[2], o.size() - 2); return o; }
inline bool unpack(const std::vector<U>& d, Book& b) { b = Book(); if (d.size() < 4 || d[0] != MAGIC || d[2] > MOST || d[3] > MOST || d.size() != 4 + 4 * (size_t)d[2] + d[3] || d[1] != sum(&d[2], d.size() - 2)) return false; U64 at = 0; Book o;
    for (U i = 0; i < d[2]; i++) { const U* p = &d[4 + 4 * (size_t)i]; Known k = {p[0], (U64)p[2] << 32 | p[1], (Group)(p[3] & 255), (U)at, p[3] >> 8}; if (k.group >= LOADING || (at += k.n) > d[3] || (i && o.lists.back().id >= k.id)) return false; o.lists.push_back(k); } if (at != d[3]) return false; o.refs.assign(d.begin() + 4 + 4 * (size_t)d[2], d.end()); b = std::move(o); return true; }
inline bool load(const std::string& path, Book& b) { b = Book(); File f(path); if (!f.good()) return false; const U64 n = f.size(); if (n < 16 || n % 4 || n > 64u << 20) return false; std::vector<U> d((size_t)n / 4); return f.read(0, d.data(), (U)n) && unpack(d, b); }
inline bool save(const std::string& path, const Book& b) { const std::vector<U> d = pack(b); const std::string part = path + ".new"; FILE* f = fopen(part.c_str(), "wb"); if (!f) return false; bool ok = fwrite(d.data(), 4, d.size(), f) == d.size(); ok = !fclose(f) && ok;
#ifdef _WIN32
    ok = ok && MoveFileExA(part.c_str(), path.c_str(), MOVEFILE_REPLACE_EXISTING);
#else
    ok = ok && !rename(part.c_str(), path.c_str());
#endif
    if (!ok) remove(part.c_str()); return ok; }

// ---------- the small files a loading screen waits for ----------
// For each zone there is a list (1010039, its id is the zone's number) of pictures of the soft shadows where walls and things meet ("FAO" in the client, 1010043). The client asks for each as soon as the thing is in view. One that does not come stays asked for, and the next loading screen waits up to two minutes for it (docs/client/loading.md, "A file that was given up").
// The index has nearly twice as many; what no list names is never asked for (0xD94CE0 is the only place that asks). Of 25,633 on a computer that had been to many zones, every one is named. Read here as the client does (0xD94EC0): version 6, four counts, then 24 bytes for each picture: a count, the width and height used, the whole width and height, the id.
// A list that is not here yet names nothing: its pictures come the next time, after the zone was visited.
inline void readZones(Index& x, const ReadFn& read) { std::vector<U> ids; std::vector<U8> b; for (const Entry& z : x.zones) { if (z.file == GONE || z.size < 20 || z.size > 256u << 20) continue; Entry part = z; part.size = 20; U head[5]; if (!read(part, (U8*)head) || head[0] != 6) continue; const U64 n = (U64)head[1] + head[2]; if (!n || n > 200000 || 20 + n * 24 > z.size) continue;
        part.size = (U)(20 + n * 24); b.resize(part.size); if (!read(part, b.data())) continue; for (U i = 0; i < n; i++) { U id; memcpy(&id, &b[20 + i * 24 + 20], 4); ids.push_back(id); } }
    std::sort(ids.begin(), ids.end()); std::vector<Entry> named; for (const Entry& e : x.shades) if (std::binary_search(ids.begin(), ids.end(), e.id)) named.push_back(e); x.shades.swap(named); x.shades.shrink_to_fit(); x.zones = {}; }

// ---------- what is missing ----------
// The index holds the size on the way (packed) while a file is missing, and the size on the disk once it is there. What it will be there is reckoned: over the files two computers had and had not, meshes grow 1.9 times and textures 3.3 times. The shadows are one byte for each point, which the lists say exactly: 11.3 times over all that one computer lacked
struct Want { U kind, id, size; Group group; U64 disk() const { return kind == MESH ? size * 39ull / 20 : kind == SHADE ? size * 45ull / 4 : size * 33ull / 10; } };
inline bool lacks(const Entry& e) { return e.file == GONE && !(e.flags & (PACKAGE | NEVER | REFUSED)); }
struct Sum { U files[GROUPS] = {}; U64 net[GROUPS] = {}, disk[GROUPS] = {}; template <class T> static T add(const T (&v)[GROUPS]) { T n = 0; for (int i = 1; i < GROUPS; i++) n += v[i]; return n; } U all() const { return add(files); } U64 allNet() const { return add(net); } U64 allDisk() const { return add(disk); } };
inline std::vector<Want> missing(const Book& b, const Index& x, Sum* s = 0) { // after readZones. In the order to fetch them: what loading screens wait for, clothes, weapons, figures, and the small ones first. What two groups need counts for the first
    std::unordered_map<U, Group> g; for (auto& k : b.lists) if (k.group) for (U i = k.from; i < k.from + k.n; i++) { Group& w = g[b.refs[i]]; if (!w || k.group < w) w = k.group; }
    std::vector<Want> o; for (auto& r : g) { const U kind = r.first & TEX ? TEXTURE : MESH, id = r.first & ~TEX; const Entry* e = x.find(kind, id); if (e && lacks(*e) && e->size && e->size <= 256u << 20) o.push_back({kind, id, e->size, r.second}); } for (const Entry& e : x.shades) if (lacks(e) && e.size && e.size <= 16u << 20) o.push_back({SHADE, e.id, e.size, LOADING});
    std::sort(o.begin(), o.end(), [](const Want& a, const Want& b) { return a.group != b.group ? turnOf(a.group) < turnOf(b.group) : a.size != b.size ? a.size < b.size : a.kind != b.kind ? a.kind < b.kind : a.id < b.id; }); if (s) { *s = Sum(); for (auto& w : o) { s->files[w.group]++; s->net[w.group] += w.size; s->disk[w.group] += w.disk(); } } return o; }

// The game's large files, RDB/00.rdbdata and so on, one open at a time: the lists are asked for in their order
struct Data { std::string dir; U at = ~0u; std::unique_ptr<File> f; explicit Data(const std::string& rdb) : dir(rdb) {}
    bool operator()(const Entry& e, U8* to) { if (e.file != at) { char n[24]; snprintf(n, sizeof n, "%02u.rdbdata", e.file); f.reset(new File(dir + n)); at = e.file; } return f->good() && f->read(e.at, to, e.size); } };
}
