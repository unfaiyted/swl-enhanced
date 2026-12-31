// Is there a newer version? What a version number is, which of two is newer, and what GitHub's answer says. No Windows calls, so it is tested by itself; the asking is in launcher.cpp, and install.ps1 counts in the same way.
#pragma once
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
namespace updates {
enum { TEXT = 80 }; static const long long PAUSE = 60; // seconds
inline bool digit(char c) { return c >= '0' && c <= '9'; } inline bool letter(char c) { return digit(c) || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'); }
// 0.1.0 or 0.1.0-pre.1: three numbers, then at most four parts of letters and digits. Whatever comes from outside has to pass here before it is shown or becomes part of an address.
inline bool valid(const char* s) {
    for (int i = 0; i < 3; i++) { int n = 0; while (digit(*s)) s++, n++; if (n < 1 || n > 5 || (i < 2 && *s++ != '.')) return false; } if (!*s) return true; if (*s++ != '-') return false;
    for (int i = 0; i < 4; i++) { int n = 0; while (letter(*s)) s++, n++; if (n < 1 || n > 12) return false; if (!*s) return true; if (*s++ != '.') return false; } return false;
}
inline bool test(const char* v) { return strchr(v, '-') != 0; }
inline int compare(const char* a, const char* b) { // more than 0: a is newer. Both valid
    for (int i = 0; i < 3; i++) { char *x, *y; long p = strtol(a, &x, 10), q = strtol(b, &y, 10); if (p != q) return p > q ? 1 : -1; a = x + (i < 2); b = y + (i < 2); }
    if (*a != *b) return *a ? -1 : 1; if (!*a) return 0; // the finished one is newer than its test versions
    for (;;) { a++; b++; const int n = (int)strcspn(a, "."), m = (int)strcspn(b, "."); const bool p = (int)strspn(a, "0123456789") == n, q = (int)strspn(b, "0123456789") == m;
        if (p && q) { long long x = atoll(a), y = atoll(b); if (x != y) return x > y ? 1 : -1; } else if (p != q) return p ? -1 : 1; else { int c = strncmp(a, b, n > m ? n : m); if (c) return c > 0 ? 1 : -1; }
        a += n; b += m; if (!*a || !*b) return (*a != 0) - (*b != 0); }
}
// The newest version named in GitHub's answer, one release or a list of them. In a text of theirs every quote has a backslash, so this name can only be the real one.
inline bool newest(const char* json, bool tests, char* out) {
    static const char key[] = "\"tag_name\":"; *out = 0; for (const char* p = json; (p = strstr(p, key));) { p += sizeof key - 1; while (*p == ' ') p++; if (*p++ != '"') continue; if (*p == 'v') p++; char v[TEXT]; int n = (int)strcspn(p, "\""); if (n >= TEXT || !p[n]) continue; memcpy(v, p, n); v[n] = 0; if (valid(v) && (tests || !test(v)) && (!*out || compare(v, out) > 0)) strcpy(out, v); }
    return *out;
}
// swlpad/update.txt: when GitHub was asked last, in seconds, and the newest version it named, or a dash; then the version that could not be installed by itself, which is left to the button. Older versions read only the first two
struct Note { long long at = 0; char version[TEXT] = "", failed[TEXT] = ""; };
inline Note readNote(const char* s) { Note n; char v[TEXT] = "", f[TEXT] = ""; if (sscanf(s, "%lld %79s %79s", &n.at, v, f) < 1) n.at = 0; if (valid(v)) strcpy(n.version, v); if (valid(f)) strcpy(n.failed, f); return n; }
inline int writeNote(char* o, int cap, const Note& n) { return snprintf(o, cap, "%lld %s%s%s\n", n.at, *n.version ? n.version : "-", *n.failed ? " " : "", n.failed); }
inline bool due(const Note& n, long long now) { return n.at > now || now - n.at >= PAUSE; } // at every start of the launcher; only one opened again within a minute does not ask, as GitHub answers 60 questions an hour and no more. A clock that was set back does not stop it for good
inline bool worth(const Note& n, const char* mine, bool tests) { return *n.version && valid(mine) && (tests || !test(n.version)) && compare(n.version, mine) > 0; }
// The program that updates (update.cpp) asks nobody but these: GitHub about this project's versions, their files, and the place GitHub sends a download on to (sentOn)
inline bool mayAsk(const char* host, const char* path, bool sentOn) {
    auto begins = [](const char* s, const char* b) { return !strncmp(s, b, strlen(b)); }; if (strstr(path, "..") || strchr(path, '\\')) return false;
    if (!strcmp(host, "api.github.com")) return begins(path, "/repos/unfaiyted/swl-enhanced/releases"); if (!strcmp(host, "github.com")) return begins(path, "/unfaiyted/swl-enhanced/releases/download/v");
    return sentOn && (!strcmp(host, "release-assets.githubusercontent.com") || !strcmp(host, "objects.githubusercontent.com"));
}
}
