// What our chat window keeps (src/history.h), under many times the lines of a fight.
#include <stdio.h>
#include <algorithm>
#include "../src/history.h"
using namespace history;
static int bad, n; static void ok(const char* what, bool v) { n++; if (!v) { bad++; printf("FAIL history: %s\n", what); } }
static std::vector<unsigned> numbers(const std::string& x) { std::vector<unsigned> o; for (size_t i = 0; (i = x.find("<L n=\"", i)) != x.npos; i += 6) o.push_back(strtoul(x.c_str() + i + 6, 0, 10)); return o; }
static unsigned after(const std::string& x) { return strtoul(x.c_str() + x.find("a=\"") + 3, 0, 10); }
int main() {
    { Lines l; l.add("General", "ChatGroupVicinity", "Ann", "a <b> & \"c\"", "21:07", "i,1"); ok("a line as the UI reads it", l.file(true) == "<Chat a=\"0\">\n<L n=\"1\" w=\"General\" c=\"ChatGroupVicinity\" f=\"Ann\" t=\"a &lt;b> &amp; &quot;c&quot;\" h=\"21:07\" k=\"i,1\"/>\n</Chat>\n"); }
    ok("channels of a fight", fights("ChatGroupOutgoingEffectByMe") && fights("Combat") && !fights("ChatGroupTell") && !fights("System") && !fights("ChatgroupTeam") && !fights("lootitems"));
    { Lines l; for (int i = 0; i < 30; i++) l.add("General", "ChatGroupVicinity", "Ann", "word", "", ""); l.add("Combat", "ChatGroupTell", "Bea", "whisper", "", ""); for (int i = 0; i < 20000; i++) { l.add("Combat", "ChatGroupIncoming", "", "blow", "", ""); if (i % 900 == 0) l.add("Combat", "ChatgroupTeam", "Cem", "group", "", ""); }
      std::string x = l.file(true); int whisper = 0, group = 0, word = 0; for (size_t i = 0; (i = x.find("t=\"", i)) != x.npos; i += 3) { whisper += !x.compare(i + 3, 7, "whisper"); group += !x.compare(i + 3, 5, "group"); word += !x.compare(i + 3, 4, "word"); }
      ok("20,000 blows push out nothing that was said", whisper == 1 && group == 23 && word == 30); ok("a tab has its limit", numbers(x).size() == 30 + KEEP); ok("the newest is there", numbers(x).back() == l.count);
      for (int i = 0; i < 300; i++) l.add("Combat", "ChatgroupTeam", "Cem", "group", "", ""); ok("words have their limit too", numbers(l.file(true)).size() == 30 + KEEP); }
    { Lines l; for (int t = 0; t < 12; t++) for (int i = 0; i < 200; i++) l.add("Tab " + std::to_string(t), "ChatGroupVicinity", "Ann", "x", "", ""); ok("many tabs: all of them together have a limit", l.all.size() == ALL); int sum = 0; for (auto& t : l.tabs) sum += t.lines; ok("and the counting is right", sum == ALL); }
    { Lines l; l.add("Whispers", "ChatGroupTell", "Bea", "an old whisper", "", ""); for (int i = 0; i < 300; i++) for (int t = 0; t < 7; t++) l.add("Tab " + std::to_string(t), "ChatgroupVicinity", "Ann", "x", "", ""); ok("many full tabs push out no whisper in a quiet one", l.file(true).find("an old whisper") != std::string::npos && l.all.size() <= ALL); }
    // a reader that looks now and then, at 100 lines a second: with the two files it has every line that is still kept, in order
    for (int often : {1, 3, 7, 20, 60}) { Lines l; unsigned last = 0; std::string news, all; auto whole = [&] { all = l.file(true); l.whole = l.count; }; whole(); int said = 0, got = 0, wholes = 0, most = 0; for (int r = 0; r < 600; r++) { for (int i = 0; i < 15; i++) if ((r * 15 + i) % 37 == 0) { l.add("Combat", "ChatGroupTell", "Bea", "whisper", "", ""); said++; } else l.add("Combat", "ChatGroupIncoming", "", "blow", "", "");
            if (l.piled()) whole(); news = l.file(false); most = std::max(most, (int)numbers(news).size()); if (r % often) continue; auto take = [&](const std::string& x) { size_t i = 0; for (unsigned k : numbers(x)) { i = x.find("<L n", i + 1); if (k <= last) continue; last = k; got += !x.compare(x.find("t=\"", i) + 3, 7, "whisper"); } };
            if (after(news) > last) { wholes++; take(all); ok("no gap after the large file", after(news) <= last); } take(news); ok("up to the newest", last == l.count); }
        char w[120]; snprintf(w, sizeof w, "looking every %d. time: %d of %d whispers, the large file %d times, at most %d lines in the small one", often, got, said, wholes, most); ok(w, got >= said - 1 - (often > 1 ? often * 15 / 37 : 0) && most <= NEWS + PILE + 15); if (often == 1) ok("nobody needs the large file who looks each time", wholes == 0); }
    if (!bad) printf("ok history: %d checks\n", n); return bad ? 1 : 0;
}
