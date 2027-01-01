// swlpad.ini as text we can work with. Notepad can save it as "Unicode", a power failure can leave it empty or full of zeros, and an editor can have it half written for a moment. No Windows calls, so it can be tested natively. Used by store.h
#pragma once
#include <string>
namespace plaintext {
enum State { GOOD, MISSING, BUSY, EMPTY, BROKEN }; // BUSY: another program has it. BROKEN: there is something in it, but no text
enum { MOST = 32767 }; // as much as the core keeps of it
inline State clean(std::string& t) { // from the bytes of the file to its text. Saved as Unicode by Notepad it is turned into what we write ourselves, UTF-8
    auto at = [&](size_t i) { return (unsigned char)t[i]; }; const bool little = t.size() > 1 && at(0) == 0xFF && at(1) == 0xFE, big = t.size() > 1 && at(0) == 0xFE && at(1) == 0xFF;
    if (little || big) {
        std::string o; auto unit = [&](size_t k) -> unsigned { return little ? at(k) | at(k + 1) << 8 : at(k) << 8 | at(k + 1); };
        for (size_t i = 2; i + 1 < t.size(); i += 2) {
            unsigned c = unit(i); if (c >= 0xD800 && c < 0xDC00 && i + 3 < t.size()) { const unsigned low = unit(i + 2); if (low >= 0xDC00 && low < 0xE000) { c = 0x10000 + ((c - 0xD800) << 10) + (low - 0xDC00); i += 2; } }
            if (c < 0x80) o += (char)c; else { if (c < 0x800) o += (char)(0xC0 | c >> 6); else { if (c < 0x10000) o += (char)(0xE0 | c >> 12); else { o += (char)(0xF0 | c >> 18); o += (char)(0x80 | (c >> 12 & 63)); } o += (char)(0x80 | (c >> 6 & 63)); } o += (char)(0x80 | (c & 63)); }
        }
        t.swap(o);
    }
    if (t.find('\0') != t.npos) return BROKEN; return t.find_first_not_of(" \t\r\n") == t.npos ? EMPTY : GOOD;
}
inline bool damaged(State s) { return s == EMPTY || s == BROKEN; }
inline const char* said(State s) { return s == MISSING ? "it is not there" : s == BUSY ? "another program has it open" : s == EMPTY ? "it is empty" : s == BROKEN ? "it is damaged" : "it is fine"; }
inline void whole(std::string& t) { // cut at a length: no half of a letter stays at the end
    size_t n = t.size(), k = 0; while (k < 3 && k < n && ((unsigned char)t[n - 1 - k] & 0xC0) == 0x80) k++; if (k == n) return; const unsigned char c = (unsigned char)t[n - 1 - k]; const size_t want = c < 0x80 ? 0 : c >= 0xF0 ? 3 : c >= 0xE0 ? 2 : c >= 0xC0 ? 1 : 0; if (c >= 0xC0 && k < want) t.resize(n - 1 - k);
}
// How long the file has been in a state that is not fine: an editor that empties a file and then writes it is through in a moment
struct Spell {
    State is = GOOD; unsigned since = 0; bool told = false;
    unsigned lasts(State s, unsigned now) { const bool same = s == is || (damaged(s) && damaged(is)); is = s; if (!same) { since = now; told = false; } return s == GOOD ? 0 : now - since; }
    bool once() { const bool first = !told; told = true; return first; }
};
}
