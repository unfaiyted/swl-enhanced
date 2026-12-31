// What of a log may go into a problem report. A list of what may, not of what may not: a line stays only if it has the form of a line that our own sources write (forms.h, made by tools/forms.py), and every word that is filled in there is one of our words or a number.
// Anything else stays out and is counted: chat, names, keys, lines of somebody else, another alphabet. The names known on this computer are taken out besides, wherever they stand. No Windows calls: test/sieve_test.cpp runs the same code. docs/report.md
#pragma once
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <algorithm>
#include <functional>
#include <string>
#include <unordered_set>
#include <vector>
#include "forms.h"
namespace sieve {
typedef std::string S; typedef const char* P;
inline bool dig(char c) { return c >= '0' && c <= '9'; } inline bool let(char c) { return (c | 32) >= 'a' && (c | 32) <= 'z'; } inline bool hexd(char c) { return dig(c) || ((c | 32) >= 'a' && (c | 32) <= 'f'); } inline bool wordy(char c) { return dig(c) || let(c) || c == '_'; }
inline char low(char c) { return c >= 'A' && c <= 'Z' ? (char)(c + 32) : c; } inline S lower(S s) { for (char& c : s) c = low(c); return s; }
inline bool starts(const S& s, P a) { return !s.compare(0, strlen(a), a); }
inline const std::unordered_set<S>& words() { static const std::unordered_set<S> w(std::begin(kWords), std::end(kWords)); return w; }
inline bool known(const S& w) { return words().count(lower(w)) > 0; }

// ---------- what is known on this computer ----------
struct Names { std::vector<S> all; // in small letters, the longest first
    void add(S s) { while (!s.empty() && (unsigned char)s.back() <= 32) s.pop_back(); while (!s.empty() && (unsigned char)s[0] <= 32) s.erase(0, 1); s = lower(s); if (s.size() < 2 || s.size() > 64) return;
        for (P common : {"user", "users", "admin", "administrator", "owner", "default", "public", "home", "steamuser", "localhost", "workgroup", "desktop", "pc"}) if (s == common) return; // no names, and words of our own lines
        if (std::find(all.begin(), all.end(), s) != all.end()) return; all.push_back(s); std::stable_sort(all.begin(), all.end(), [](const S& a, const S& b) { return a.size() > b.size(); }); }
    S hide(const S& s) const { // four letters and more anywhere, also inside of another word; shorter ones only by themselves
        S r = s, l = lower(s); for (const S& n : all) for (size_t at = 0; (at = l.find(n, at)) != S::npos;) { const size_t e = at + n.size(); if (n.size() < 4 && ((at && wordy(l[at - 1])) || (e < l.size() && wordy(l[e])))) { at = e; continue; } r.replace(at, n.size(), "<name>"); l.replace(at, n.size(), "\1\1\1\1\1\1"); at += 6; } return r; } };
inline S noFolders(const S& s) { // of a place on a disk only the last part stays: from a drive (or a share, or a folder of Linux) to the last stroke of the line
    size_t from = S::npos; for (size_t i = 0; i < s.size(); i++) { const bool edge = !i || !wordy(s[i - 1]); if ((edge && i + 2 < s.size() && let(s[i]) && s[i + 1] == ':' && (s[i + 2] == '\\' || s[i + 2] == '/')) || (edge && !s.compare(i, 2, "\\\\"))) { from = i; break; }
        if (edge && s[i] == '/' && (!i || s[i - 1] == ' ' || s[i - 1] == '"' || s[i - 1] == '=' || s[i - 1] == '(')) { const S l = lower(s.substr(i, 12)); for (P p : {"/home/", "/users/", "/root/", "/run/", "/mnt/", "/media/", "/var/", "/tmp/", "/opt/", "/usr/"}) if (starts(l, p)) from = i; if (from != S::npos) break; } }
    if (from == S::npos) { const S l = lower(s); for (P p : {"\\users\\", "/users/", "/home/", "documents and settings"}) if (l.find(p) != S::npos) return "<folder>"; return s; }
    const size_t to = s.find_last_of("\\/"); S last = s.substr(to + 1); const size_t e = last.find_first_of(" \"),;"); if (last.substr(0, e).find('.') == S::npos) last = e == S::npos ? "" : last.substr(e); return s.substr(0, from) + "<folder>/" + last; } // a last part without a dot is a folder as well, perhaps the one with the player's name

// ---------- a piece of text that somebody filled in ----------
inline bool program(const S& t) { const size_t d = t.rfind('.'); if (d == S::npos || d < 1 || t.size() > 48) return false; const S e = lower(t.substr(d)); if (e != ".dll" && e != ".exe" && e != ".drv" && e != ".asi" && e != ".ax") return false; size_t run = 0, strokes = 0; for (size_t i = 0; i < d; i++) { if (!wordy(t[i]) && !strchr("-.+", t[i])) return false; run = hexd(t[i]) ? run + 1 : 0; strokes += t[i] == '-'; if (run > 12 || strokes > 3) return false; } /* no key */ return true; } // the name of a file with a program in it
inline bool number(const S& t) { size_t i = 0, d = 0, dots = 0; if (i < t.size() && (t[i] == '-' || t[i] == '+')) i++; for (; i < t.size(); i++) if (dig(t[i])) d++; else if (t[i] == '.' && d) dots++; else return false; return d && d <= 15 && dots < 2; }
inline bool ours(const S& t) { for (size_t a = 0; a < t.size();) { if (!let(t[a])) { a++; continue; } size_t b = a; while (b < t.size() && let(t[b])) b++; if (!known(t.substr(a, b - a))) return false; a = b; } return true; }
inline bool chain(const S& t) { int parts = 0; for (size_t i = 0; i < t.size();) { if (!hexd(t[i]) || (i && wordy(t[i - 1]))) { i++; continue; } size_t e = i; while (e < t.size() && hexd(t[e])) e++; if (e < t.size() && t[e] == ':' && e + 1 < t.size() && (hexd(t[e + 1]) || t[e + 1] == ':')) { if (++parts > 2 || t[e + 1] == ':') return true; i = e + 1; } else { parts = 0; i = e; } } return false; } // a:b:c:d, as addresses of computers and network cards are written
inline bool said(const S& t) { // every word one of ours, a number of ten digits at most, or a short one in hex with a digit in it
    if (chain(t)) return false; for (size_t i = 0; i < t.size();) { const char c = t[i]; if (!wordy(c)) { if (!strchr(" .,:;()[]+-/%='\"!?*#<>|&~^", c)) return false; i++; continue; }
        size_t e = i; while (e < t.size() && wordy(t[e])) e++; S w = t.substr(i, e - i);
        { size_t f = i; while (f < t.size() && (wordy(t[f]) || t[f] == '.' || t[f] == '-' || t[f] == '+')) f++; while (f > i && !wordy(t[f - 1])) f--; const S whole = t.substr(i, f - i); if (program(whole) && ours(whole)) { i = f; continue; }
          size_t dots = 0, runs = 0, digits = 0; for (size_t k = 0; k < whole.size(); k++) if (whole[k] == '.' && k && k + 1 < whole.size() && dig(whole[k - 1]) && dig(whole[k + 1])) dots++; else if (whole[k] == '-' || k + 1 == whole.size()) { runs++; } else digits += dig(whole[k]); if (dots >= 3 || (runs >= 4 && digits >= 4)) return false; /* the address of a computer, or a long key in pieces */ }
        const size_t digits = (size_t)std::count_if(w.begin(), w.end(), dig); bool hex = w.size() <= 8 && digits; for (char x : w) hex = hex && hexd(x); if (w.size() > 2 && w.size() <= 10 && w[0] == '0' && (w[1] | 32) == 'x') { hex = true; for (size_t k = 2; k < w.size(); k++) hex = hex && hexd(w[k]); }
        if (digits == w.size() ? digits > 10 : !hex) { for (size_t a = 0; a < w.size();) { if (w[a] == '_' || dig(w[a])) { size_t b = a; while (b < w.size() && dig(w[b])) b++; if (b - a > 4) return false; a = b == a ? a + 1 : b; continue; } size_t b = a; while (b < w.size() && let(w[b])) b++; if (!known(w.substr(a, b - a))) return false; a = b; } }
        i = e; }
    return true; }
inline bool address(P s) { int dots = 0; for (; *s; s++) if (dig(*s)) { P e = s; dots = 0; while (dig(*e) || (*e == '.' && dig(e[1]))) dots += *e++ == '.'; if (dots >= 3) return true; s = e - 1; } return false; }

// ---------- the form of a line, as printf has it ----------
inline bool fits(P f, P s, int& left) { // left: so many steps at most
    for (;;) { if (--left < 0) return false; if (!*f) return !*s; if (*f != '%') { if (*f++ != *s++) return false; continue; } if (f[1] == '%') { if (*s++ != '%') return false; f += 2; continue; }
        f++; while (*f && strchr("-+ #0*.123456789", *f)) f++; while (*f == 'l' || *f == 'h' || *f == 'z' || !strncmp(f, "I64", 3)) f += *f == 'I' ? 3 : 1; const char k = *f; if (!k) return false; f++;
        if (k == 'c') { if (!wordy(*s) && *s != ' ') return false; s++; continue; }
        if (strchr("diufgeE", k)) { while (*s == ' ') s++; if (*s == '-' || *s == '+') s++; int n = 0; while (dig(*s)) s++, n++; if (!n || n > 15) return false; if (strchr("fgeE", k)) { if (*s == '.' && dig(s[1])) for (s++; dig(*s);) s++; if (*s == 'e' && (s[1] == '-' || s[1] == '+')) for (s += 2; dig(*s);) s++; } while (*s == ' ' && *f != ' ') s++; continue; }
        if (strchr("xXp", k)) { while (*s == ' ') s++; if (*s == '0' && (s[1] | 32) == 'x') s += 2; int n = 0; while (hexd(*s)) s++, n++; if (!n || n > 16) return false; continue; }
        if (k != 's' && k != 'S') return false;
        const size_t all = strlen(s); for (size_t n = 0; n <= all && n <= 300; n++) { if (left < 0) return false; if (*f && *f != '%' && s[n] != *f) continue; if (fits(f, s + n, left)) return said(S(s, n)); } return false; } }
inline bool form(const S& s, P mark = 0) { for (P f : kForms) { const bool ui = !strncmp(f, "UI ", 3); if (mark ? !ui : ui) continue; if (*f != '%' && *f != s[0]) continue; int left = 20000; if (fits(f, s.c_str(), left)) return true; } return false; }

// ---------- the kinds of files ----------
inline bool clock(const S& s) { static const char m[] = "00:00:00.000 "; if (s.size() < 14) return false; for (int i = 0; i < 13; i++) if (m[i] == '0' ? !dig(s[i]) : s[i] != m[i]) return false; return true; }
inline bool lineLog(S& s) { // swlpad.log and swlpad_launcher.log: the time, and then a form of ours. Perf puts its lines together from pieces, so there it is each word
    if (!clock(s)) return false; const S r = s.substr(13); if (form(r)) return true; size_t e; if (r[0] != '[' || (e = r.find("] ")) == S::npos) return false; const S who = r.substr(1, e - 1), t = r.substr(e + 2); if (!known(who)) return false; return form(t) || (who == "perf" && said(t)); }
inline bool lineUpdate(S& s) { return form(s) || (starts(s, "  ") && said(s)); } // swlpad\update.log
inline bool lineClient(S& s) { // ClientLog.txt: only what our own interface has written, and of that nothing it hands to the DLL (settings, names, words of the player)
    size_t e = s.find("] [ID:"), k = e; if (s[0] != '[' || e == S::npos || e > 40) return false; for (k += 6; k < s.size() && dig(s[k]);) k++; static const char pre[] = "] WARNING: Scaleform.SwlPad - "; if (s.compare(k, sizeof pre - 1, pre)) return false; const S t = s.substr(k + sizeof pre - 1);
    for (P f : kForms) if (!strncmp(f, "UI ", 3) && starts(t, f + 3) && said(t.substr(strlen(f + 3)))) { s = "ui: " + t; return true; } return false; }
inline bool place(const S& t) { // where code stands: 45f070, ?1a20000+30, ntdll+2f3c0 or ntdll+2f3c0(NtWait...)
    size_t i = 0; const size_t plus = t.find('+'); if (t[0] == '?') i = 1; auto hex = [&](size_t a, size_t b) { if (b <= a || b - a > 8) return false; for (; a < b; a++) if (!hexd(t[a])) return false; return true; }; if (plus == S::npos) return hex(i, t.size());
    size_t end = t.find('('); if (end != S::npos) { if (t.back() != ')' || t.size() - end > 60) return false; for (size_t k = end + 1; k + 1 < t.size(); k++) if (!wordy(t[k]) && !strchr("@?$", t[k])) return false; } else end = t.size();
    if (!hex(plus + 1, end)) return false; if (i) return hex(1, plus); if (!plus || plus > 48) return false; for (size_t k = 0; k < plus; k++) if (!wordy(t[k]) && !strchr("-.", t[k])) return false; return true; }
inline bool lineCode(S& s) { // hang.txt and our own notes of a crash: places in code, numbers, our words
    S rest; for (size_t i = 0; i < s.size();) { if (s[i] == ' ' || s[i] == '\t') { rest += ' '; i++; continue; } size_t e = i; while (e < s.size() && s[e] != ' ' && s[e] != '\t') e++; S t = s.substr(i, e - i); S end; while (t.size() > 1 && strchr(",:;)", t.back()) && !(t.back() == ')' && t.find('(') != S::npos)) { end = t.back() + end; t.pop_back(); } if (t.size() > 1 && t[0] == '(') t.erase(0, 1); if (!place(t) && !program(t)) rest += t; rest += end; i = e; } return said(rest); }
inline bool symbol(const S& t) { for (char c : t) if (!wordy(c) && !strchr(":~<>$?*&,()-=+!.@` '", c)) return false; return t.size() <= 200; }
inline bool lineCrash(S& s) { // the client's CrashLog.txt and RawCallstack.txt. No memory: the numbers it copies from the stack stay out
    static const char* const f[] = {"Access violation reading from memory location 0x%p.", "Access violation writing to memory location 0x%p.", "Access violation writing to write-protected memory location 0x%p.", "This could be a random memory overwrite happening.", "Data execution prevention violation at memory location 0x%p.", "In page error reading from memory location 0x%p. NTSTATUS=0x%08X", "In page error writing to memory location 0x%p. NTSTATUS=0x%08X", "Data execution prevention violation at memory location 0x%p. NTSTATUS=0x%08X",
        "EAX:%08X", "EBX:%08X", "ECX:%08X", "EDX:%08X", "ESI:%08X", "EDI:%08X", "ESP:%08X", "EBP:%08X", "EIP:%08X", "CS:%04X  DS:%04X  ES:%04X", "FS:%04X  GS:%04X  SS:%04X", "Flags:   %08X", "FPU Ctrl:%08X", "Stack memory not accessible.", "Registers", "Callstack", "Callstack:", "Registers:", "[File]", "[Details]", "[0x%p] Symbol not found.", "0x%p"};
    S t = s; while (!t.empty() && t.back() == ' ') t.pop_back(); for (P x : f) { int left = 2000; if (fits(x, t.c_str(), left)) { s = t; return true; } }
    static const char* const kinds[] = {"Access Violation", "Datatype Misalignment", "Breakpoint", "Single Step", "Array Bounds Exceeded", "Floating Point ", "Integer Divide By Zero", "Integer Overflow", "Privileged Instruction", "In Page Error", "Illegal Instruction", "Non Continuable Exception", "Stack Overflow", "Invalid Disposition", "Guard Page", "Invalid Handle", "<Unknown>"};
    for (P k : kinds) if (starts(t, k)) { const size_t a = t.find("(0x"), b = t.find(") in ", a); if (a == S::npos || b != a + 11 || t.size() > 200) return false; const S who = noFolders(t.substr(b + 5)); if (!program(who[0] == '<' ? who.substr(9) : who)) return false; for (size_t i = a + 3; i < b; i++) if (!hexd(t[i])) return false; for (size_t i = strlen(k); i < a; i++) if (!let(t[i]) && t[i] != ' ') return false; if (!said(t.substr(strlen(k), a - strlen(k))) && strcmp(k, "Floating Point ")) return false; s = t.substr(0, b + 5) + who; return true; }
    if (starts(t, "[0x")) { const size_t b = t.find("] "); if (b == S::npos || b < 4 || b > 20) return false; for (size_t i = 3; i < b; i++) if (!hexd(t[i])) return false; const size_t in = t.find(" + 0x", b); if (in == S::npos) return false; const S sym = t.substr(b + 2, in - b - 2); if (!symbol(sym) || sym.find(' ') != S::npos) return false; size_t h = in + 5; while (h < t.size() && hexd(t[h])) h++; if (h == in + 5 || h - in > 14) return false; s = t.substr(0, h); return true; } // without the name of the source file: the client has none for its own code, others have a folder in it
    return false; }
inline bool lineTable(S& s, bool head) { // a table of Perf: numbers, and words of ours. What else stands in a field, such as a word the player has marked a moment with, becomes "text"
    S o; size_t i = 0; int odd = 0, all = 0; for (;;) { size_t e = s.find(',', i); const bool last = e == S::npos; if (last) e = s.size(); const S c = s.substr(i, e - i); all++; if (c.empty() || number(c) || (c.size() <= 80 && !address(c.c_str()) && said(c))) o += c; else { o += "text"; odd++; } if (last) break; o += ','; i = e + 1; } if (all < 2 || odd * 2 > all || (head && odd)) return false; s = o; return true; }
inline bool lineSetting(S& s) { // Key=number of a settings file, and only keys of ours; a section as it is
    if (s.size() > 60) return false; if (s[0] == '[') { const S n = s.size() > 2 && s.back() == ']' ? s.substr(1, s.size() - 2) : ""; return !n.empty() && said(n); } const size_t e = s.find('='); if (e == S::npos || !e || !said(s.substr(0, e)) || s.find(' ') != S::npos) return false; const S v = s.substr(e + 1); return v.size() <= 9 && number(v); }

// ---------- a whole file ----------
typedef bool (*Rule)(S&); struct Result { S text; int in = 0, out = 0; };
inline S plain(const S& b) { // UTF-16 becomes bytes; a letter that is no ASCII becomes \1, and with that the line stays out
    size_t zero = 0; const size_t look = b.size() < 4096 ? b.size() : 4096; for (size_t i = 0; i < look; i++) zero += !b[i]; const bool le = starts(b, "\xFF\xFE"), be = starts(b, "\xFE\xFF"); if (!le && !be && zero * 4 < look + 1) { S r = starts(b, "\xEF\xBB\xBF") ? b.substr(3) : b; return r; }
    size_t odd = 0; for (size_t i = 1; i < look; i += 2) odd += !b[i]; const bool little = le || (!be && odd * 2 >= zero); S r; for (size_t i = le || be ? 2 : 0; i + 1 < b.size(); i += 2) { const uint8_t lo = (uint8_t)b[i + !little], hi = (uint8_t)b[i + little]; r += hi || lo > 127 ? '\1' : (char)lo; } return r; }
inline Result file(const S& bytes, Rule rule, const Names& names, size_t most = 512 << 10, bool cut = false) { // cut: its beginning is missing, so the first line is only a piece
    Result r; const S b = plain(bytes); std::vector<S> l; for (size_t i = 0; i < b.size();) { size_t e = b.find('\n', i); if (e == S::npos) e = b.size(); S s = b.substr(i, std::min<size_t>(e - i, 2000)); const bool whole = e - i <= 1500; i = e + 1; if (cut) { cut = false; continue; } while (!s.empty() && s.back() == '\r') s.pop_back(); if (s.empty()) continue;
        bool ok = whole; for (char c : s) if ((unsigned char)c > 126 || ((unsigned char)c < 32 && c != '\t')) ok = false; if (ok) { s = noFolders(s); ok = rule(s) && !address(s.c_str() + (clock(s) ? 13 : 0)); } if (!ok) { r.out++; continue; } l.push_back(names.hide(s)); r.in++; }
    size_t size = 0, from = l.size(); const size_t head = std::min<size_t>(l.size(), 200); S first; for (size_t i = 0; i < head && first.size() < most / 4; i++) first += l[i] + "\n"; for (; from && size < most; from--) size += l[from - 1].size() + 1; // the beginning and the end count
    if (!from) for (const S& s : l) r.text += s + "\n"; else { r.text = first; if (from > head) r.text += "... " + std::to_string(from - head) + " lines ...\n"; for (size_t i = std::max(from, head); i < l.size(); i++) r.text += l[i] + "\n"; } return r; }
inline Result table(const S& bytes, const S& head, const Names& names, size_t most, bool cut) { // head: its first line, if bytes are only the end of it
    S h = plain(head); h = h.substr(0, h.find('\n')); while (!h.empty() && (unsigned char)h.back() < 32) h.pop_back(); Result r, t = file(bytes, [](S& s) { return lineTable(s, false); }, names, most, cut); bool ok = !h.empty(); for (char c : h) ok = ok && (unsigned char)c < 127; if (ok && lineTable(h, true) && !starts(t.text, h.c_str())) r.text = h + "\n"; r.text += t.text; r.in = t.in; r.out = t.out; return r; }

// ---------- the player's own words ----------
inline S own(S s, const Names& names) { // any language. Only what is known to be private is taken out
    S r; for (char c : s) r += (unsigned char)c < 32 || c == 127 ? ' ' : c; if (r.size() > 1000) { r.resize(1000); while (!r.empty() && ((unsigned char)r.back() & 0xC0) == 0x80) r.pop_back(); if (!r.empty() && (unsigned char)r.back() >= 0xC0) r.pop_back(); }
    for (size_t at = 0; (at = r.find('@', at)) != S::npos;) { size_t a = at, b = at; while (a && (wordy(r[a - 1]) || strchr(".+-", r[a - 1]))) a--; while (b + 1 < r.size() && (wordy(r[b + 1]) || strchr(".-", r[b + 1]))) b++; if (b > at && a < at) { r.replace(a, b - a + 1, "<mail>"); at = a + 6; } else at++; }
    for (size_t i = 0; i < r.size(); i++) if (dig(r[i]) && (!i || !dig(r[i - 1]))) { size_t e = i, d = 0; while (e < r.size() && (dig(r[e]) || (r[e] == '.' && e + 1 < r.size() && dig(r[e + 1])))) d += r[e++] == '.'; if (d >= 3) r.replace(i, e - i, "<address>"); }
    return names.hide(noFolders(r)); }

// ---------- what Windows has noted about the game: Application Error 1000, Application Hang 1002, Windows Error Reporting 1001 ----------
inline bool game(const S& s) { const S l = lower(s); return l == "secretworldlegendsdx11.exe" || l == "secretworldlegends.exe" || l == "clientpatcher.exe"; }
inline S version(const S& s) { if (s.empty() || s.size() > 24) return ""; for (char c : s) if (!dig(c) && c != '.') return ""; return s; }
inline S hexOf(const S& s) { if (s.empty() || s.size() > 18) return ""; size_t i = starts(s, "0x") ? 2 : 0; for (; i < s.size(); i++) if (!hexd(s[i])) return ""; return s; }
inline S event(int id, const std::vector<S>& v, const Names& names) { // "" if it is not about the game, or not as expected
    auto at = [&](size_t i) { return i < v.size() ? v[i] : S(); }; auto mod = [&](const S& s) { return program(s) ? names.hide(s) : S("another module"); };
    if (id == 1000 && game(at(0))) return "crash: " + at(0) + " in " + mod(at(3)) + " " + version(at(4)) + ", code " + hexOf(at(6)) + ", at " + hexOf(at(7));
    if (id == 1002 && game(at(0))) return "did not answer any more and was closed: " + at(0);
    if (id == 1001) for (size_t i = 0; i < v.size(); i++) if (game(v[i])) { S r = "noted by Windows: "; const S kind = at(2); r += kind == "APPCRASH" || kind == "AppHangB1" || kind == "BEX" || kind == "AppHangTransient" || kind == "APPLICATION HANG" || kind == "InPageError" || kind == "LiveKernelEvent" ? kind : S("something"); r += " " + v[i]; for (size_t k = i + 1; k < v.size() && k < i + 9; k++) { const S x = program(v[k]) ? mod(v[k]) : !version(v[k]).empty() ? version(v[k]) : hexOf(v[k]); if (!x.empty()) r += " " + x; } return r; }
    return ""; }
}
