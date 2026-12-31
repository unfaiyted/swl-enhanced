// The notes of the program that updates (update.cpp), and its reading of SHA256SUMS. No Windows calls, so test/gameparts_test.cpp tries both.
// The plan is what a later start needs to put everything back: for each file its place and whether one was there. It ends with their number, so one that is cut off, or full of zeros after the power failed, is not taken for a shorter one.
#pragma once
#include "unzip.h"
namespace plan {
struct Item { std::string to; bool had; std::string sum; }; // to: below the game's folder, with /
struct Plan { bool maps = false, hadMaps = false; std::vector<Item> items; };
inline std::string write(const Plan& p) { std::string s; if (p.maps) s += std::string("m") + (p.hadMaps ? '1' : '0') + "maps\n"; for (auto& i : p.items) s += std::string("f") + (i.had ? '1' : '0') + i.to + "\n"; return s + "end " + std::to_string(p.items.size()) + "\n"; }
inline bool read(const std::string& s, Plan& p) { // the whole of it, or false
    p = Plan(); for (size_t o = 0, e; (e = s.find('\n', o)) != std::string::npos; o = e + 1) { const std::string l = s.substr(o, e - o); if (l == "end " + std::to_string(p.items.size())) return e + 1 == s.size(); if (l.size() < 3 || (l[1] != '0' && l[1] != '1')) return false; const std::string to = l.substr(2); const bool had = l[1] == '1';
        if (l[0] == 'm' && to == "maps" && !p.maps && p.items.empty()) { p.maps = true; p.hadMaps = had; } else if (l[0] == 'f' && unzip::safe(to)) p.items.push_back({to, had, ""}); else return false; }
    return false;
}
// The checksum of one file, in small letters. Empty: it is not in the list, or twice with different ones
inline std::string sumOf(const std::string& list, const std::string& file) {
    std::string r; for (size_t o = 0; o < list.size();) { const size_t e = std::min(list.find('\n', o), list.size()); std::string l = list.substr(o, e - o); o = e + 1; while (!l.empty() && (unsigned char)l.back() <= 32) l.pop_back(); if (l.size() < 67 || l[64] != ' ' || (l[65] != ' ' && l[65] != '*') || l.substr(66) != file) continue;
        std::string x = l.substr(0, 64); for (char& c : x) { if (c >= 'A' && c <= 'F') c |= 32; if (!((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))) return ""; } if (!r.empty() && r != x) return ""; r = x; }
    return r;
}
}
