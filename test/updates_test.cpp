// The numbers of versions and GitHub's answer, src/updates.h. versions.txt: from old to new, every pair is compared; the Windows test does the same with install.ps1. usage: updates_test <versions.txt>
#include "../src/updates.h"
#include <vector>
#include <string>
static int bad; static void ok(const char* what, bool y) { if (!y) { printf("FAIL %s\n", what); bad = 1; } }
int main(int, char** a) {
    std::vector<std::string> v; char l[200]; FILE* f = fopen(a[1], "r"); if (!f) return 1; while (fgets(l, sizeof l, f)) { l[strcspn(l, "\r\n")] = 0; if (*l) v.push_back(l); } fclose(f); ok("the list is there", v.size() > 10);
    for (size_t i = 0; i < v.size(); i++) for (size_t j = 0; j < v.size(); j++) { int c = updates::compare(v[i].c_str(), v[j].c_str()), want = (i > j) - (i < j); if (c != want) { printf("FAIL %s against %s: %d\n", v[i].c_str(), v[j].c_str(), c); bad = 1; } }
    for (auto& s : v) ok("a number", updates::valid(s.c_str())); for (auto s : {"", "1", "1.2", "1.2.", "1.2.3.4", "v1.2.3", "1.2.3-", "1.2.3-a..b", "1.2.3-a/b", "1.2.3-a b", "1.2.3&x", "123456.1.1", "1.2.3-a.b.c.d.e", "1.2.3-abcdefghijklm", "built Dec 30 2026"}) ok(s, !updates::valid(s));
    char o[updates::TEXT]; const char* list = "[{\"tag_name\":\"v0.2.0-pre.2\",\"body\":\"say \\\"tag_name\\\":\\\"v9.9.9\\\"\"},{\"tag_name\": \"v0.2.0-pre.10\"},{\"tag_name\":\"v0.1.0\"},{\"tag_name\":\"v8/../..\"},{\"tag_name\":5}]";
    ok("the newest with test versions", updates::newest(list, true, o) && !strcmp(o, "0.2.0-pre.10")); ok("the newest finished one", updates::newest(list, false, o) && !strcmp(o, "0.1.0")); ok("nothing in nothing", !updates::newest("{\"message\":\"Not Found\"}", true, o) && !updates::newest("{\"tag_name\":\"v0.1.0-pre.1", true, o)); // the second: cut off
    updates::Note n = updates::readNote("1000 0.2.0-pre.1\n"); ok("the note", n.at == 1000 && !strcmp(n.version, "0.2.0-pre.1")); updates::writeNote(l, sizeof l, n); ok("written as read", !strcmp(l, "1000 0.2.0-pre.1\n")); ok("an empty one", updates::readNote("").at == 0 && !*updates::readNote("5 -").version && !*updates::readNote("5 %s/x").version);
    ok("once a day", !updates::due(n, 1000 + updates::DAY - 1) && updates::due(n, 1000 + updates::DAY) && updates::due(n, 10)); ok("worth saying", updates::worth(n, "0.1.0", true) && !updates::worth(n, "0.1.0", false) && !updates::worth(n, "0.2.0", true) && !updates::worth(n, "built today", true));
    { auto m = updates::mayAsk; const char* z = "/unfaiyted/swl-enhanced/releases/download/v0.1.0/x.zip"; ok("only this project's addresses", m("api.github.com", "/repos/unfaiyted/swl-enhanced/releases/latest", false) && m("github.com", z, false) && m("release-assets.githubusercontent.com", "/a?b", true) && !m("release-assets.githubusercontent.com", "/a?b", false) && !m("github.com", "/somebody/swl-enhanced/releases/download/v1/x.zip", true) && !m("github.com", "/unfaiyted/swl-enhanced/releases/download/v1/../../../../x", true) && !m("github.com.example.org", z, true) && !m("example.org", z, true) && !m("xobjects.githubusercontent.com", "/", true)); }
    puts(bad ? "updates: FAILED" : "updates: ok"); return bad;
}
