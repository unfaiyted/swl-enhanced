// How often and how long the main thread stood for a file that was still being downloaded, and for whom: the arithmetic, without Windows, so test/rec_test.cpp can check it. awaited.h notes them, rec.h reads them back. docs/client/loading.md, "Who waits".
// Addresses are those of the program on the disk (base 0x400000).
#pragma once
#include <stdio.h>
#include <string.h>
#include <algorithm>
#include <map>
#include <string>
#include <vector>
namespace halts {
enum { DEEP = 32, GIVEN = 4, FIGURE = 0x320 }; // callers that are kept, the first words each was called with, the bytes of a figure (VisualCATMesh_c)
struct Way { unsigned from[DEEP], given[DEEP][GIVEN]; int n; };
// The client keeps ebp as a frame nearly everywhere: [ebp] the frame of who called, [ebp+4] where it goes on, [ebp+8] on what it was given. word(address) reads 4 bytes, only ever between low and high.
template <class Word, class Code> static void climb(unsigned frame, unsigned low, unsigned high, Word word, Code code, Way* w) {
    w->n = 0; if (high < 8 + 4 * GIVEN) return; unsigned most = high - 8 - 4 * GIVEN; // the last frames of a thread have less above them: nobody we look for
    while (w->n < DEEP && frame >= low && frame <= most && !(frame & 3)) { unsigned from = word(frame + 4); if (!code(from)) return; w->from[w->n] = from; for (int i = 0; i < GIVEN; i++) w->given[w->n][i] = word(frame + 8 + 4 * i); w->n++; unsigned next = word(frame); if (next <= frame) return; frame = next; }
}
// Who it was for. The client's own machinery for files is passed over; the first above it that has a name is meant
struct Place { unsigned from, to; const char* name; };
static const Place PLACES[] = {{0x927ED0, 0x928130, "clothes of a figure"}, {0x928130, 0x9282C6, "clothes of a figure"}, {0x928F90, 0x92A110, "clothes of a figure"}, {0x91D160, 0x91D1EC, "picture of an item"}, {0x93AF40, 0x93B310, "an effect"}, {0x914FD0, 0x915020, "an effect"}, {0x530FE0, 0x5311B7, "the loader, which finished something at once"}, {0x5311C0, 0x531397, "the loader, which finished something at once"},
    {0xD5D290, 0xD5D493, "grass"}, {0xD58FA0, 0xD5A242, "the ground"}, {0xD69B80, 0xD6A024, "a texture"}, {0x91FCB0, 0x92011B, "a model"}, {0x943520, 0x943663, "a change to a figure's model"}, {0x8F71E0, 0x8F7AB8, "a figure"}, {0x8F9A80, 0x8F9BAB, "a figure"}};
static inline const char* whom(const unsigned* from, int n) { for (int i = 0; i < n; i++) for (auto& p : PLACES) if (from[i] >= p.from && from[i] < p.to) return p.name; return ""; }
static inline const char* sort(unsigned kind) { return kind == 1010001 ? "meshes" : kind == 1010004 ? "textures" : kind == 1010030 || kind == 1010516 ? "lists of models" : kind == 1020003 ? "speech" : "others"; }

struct Stop { double t = 0, ms = 0; unsigned kind = 0, number = 0; long figure = 0; double age = -1; std::string who; bool zone = false; }; // t: its end. figure: a running number, 0: not known. age: ms from the making of the figure to the beginning of the wait. zone: a loading screen, or just before or after one
struct Share { std::string name; int n = 0; double ms = 0; };
struct Sum {
    int n = 0, zones = 0; double ms = 0, most = 0, zoneMs = 0; std::vector<Share> who, kind; std::vector<Stop> ten; // the longest
    int known = 0; double knownMs = 0, left = 0; // of those whose figure is known: what would be left if all files of a figure had been ordered when it was made, and came one after the other
};
static inline Sum sum(std::vector<Stop> v) {
    Sum s; auto add = [](std::vector<Share>& l, const std::string& name, double ms) { for (auto& x : l) if (x.name == name) { x.n++; x.ms += ms; return; } l.push_back({name, 1, ms}); }; std::map<long, std::vector<const Stop*>> figures;
    for (auto& x : v) { s.n++; s.ms += x.ms; s.most = std::max(s.most, x.ms); if (x.zone) s.zones++, s.zoneMs += x.ms; add(s.who, x.who.empty() ? "not known" : x.who, x.ms); add(s.kind, sort(x.kind), x.ms); if (x.figure && x.age >= 0) s.known++, s.knownMs += x.ms, figures[x.figure].push_back(&x); }
    for (auto& f : figures) { auto& l = f.second; std::stable_sort(l.begin(), l.end(), [](const Stop* a, const Stop* b) { return a->age < b->age; }); double stood = 0, order = 0, late = 0; // stood: for the files before, as it was. order: until this one is here, from the making on. late: what would have been stood for instead
        for (auto* x : l) { order += x->ms; double wanted = x->age - stood + late; if (order > wanted) late += order - wanted; stood += x->ms; } s.left += late; }
    auto more = [](const Share& a, const Share& b) { return a.ms > b.ms; }; std::stable_sort(s.who.begin(), s.who.end(), more); std::stable_sort(s.kind.begin(), s.kind.end(), more);
    std::stable_sort(v.begin(), v.end(), [](const Stop& a, const Stop& b) { return a.ms > b.ms; }); if (v.size() > 10) v.resize(10); s.ten = std::move(v); return s;
}
}
