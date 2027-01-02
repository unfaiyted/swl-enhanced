// What "Mark this moment" costs while nobody marks, and whether a mark writes what it should: the real Perf (addon.cpp) with a made-up host and a made-up client behind it. test/moment.sh runs it.
#define DllMain perfMain
#include "../addons/perf/addon.cpp"
#undef DllMain
static std::vector<std::string> g_heardLines; static char g_dir_[MAX_PATH]; static int g_sweepsNow; static const char* g_meter[32]; static int g_meterN, g_meterAt; static bool bad;
static void ck(const char* w, bool ok) { printf("%s %s\n", ok ? "ok  " : "FAIL", w); bad |= !ok; }
static void fakeLog(const AddonHost*, const char* f, ...) { char b[900]; va_list a; va_start(a, f); vsnprintf(b, sizeof b, f, a); va_end(a); g_heardLines.push_back(b); }
static int fakeData(const AddonHost*, const char* k, char* o, int n) { if (!strcmp(k, "meter")) { if (g_meterAt == g_meterN) return -1; return snprintf(o, n, "%s", g_meter[g_meterAt++]); } if (!strcmp(k, "sweeps")) return snprintf(o, n, "%d", g_sweepsNow); if (!strcmp(k, "sweepat")) return snprintf(o, n, "%d", (int)(GetTickCount() & 0x7FFFFFFF)); if (!strcmp(k, "sweepus")) return snprintf(o, n, "90000"); return snprintf(o, n, "1"); }
static int fakeSetting(const AddonHost*, const char*, const char* d, char* o, int n) { return snprintf(o, n, "%s", d); }
static void fakePrint(const AddonHost*, const char* t) { g_heardLines.push_back(t); }
static bool said(const char* w) { for (auto& l : g_heardLines) if (strstr(l.c_str(), w)) return true; return false; }
// the client's tables, as grow.h finds them
static LONG g_index, g_table[grow::COLUMNS + 1][grow::SIZE]; static float g_waitSum; static LONGLONG g_clock;
static void real(int c, int i, float v) { memcpy(&g_table[c][i], &v, 4); }
static void client(float ms, float main, float render, float load, float gpu) { int i = g_index; real(grow::COLUMNS, i, ms); real(grow::C_MAIN, i, main); real(grow::C_RENDER, i, render); real(grow::C_LOAD, i, load); g_waitSum += gpu; g_index = (i + 1) % grow::SIZE; }
static void add(float ms, float gpu) { g_clock += (LONGLONG)(ms * g_freq / 1000); LONG h = g_head; g_ring[h & (RING - 1)] = {g_clock, ms, (short)g_index, (unsigned short)(gpu / GPU_UNIT)}; g_head = h + 1; }
template <class F> static double each(int n, F f) { double best = 1e9; for (int r = 0; r < 7; r++) { LONGLONG a = ticks(); for (int i = 0; i < n; i++) f(i); best = std::min(best, (ticks() - a) * 1e6 / g_freq / n); } return best; }
int main() {
    LARGE_INTEGER f; QueryPerformanceFrequency(&f); g_freq = f.QuadPart; GetTempPathA(MAX_PATH - 20, g_dir_); strcat(g_dir_, "swlmoment\\"); CreateDirectoryA(g_dir_, 0); std::string marks = std::string(g_dir_) + "marks\\"; CreateDirectoryA(marks.c_str(), 0);
    static AddonHost host = {}; host.abi = ADDON_ABI; host.name = "perf"; host.dir = g_dir_; host.log = fakeLog; host.data = fakeData; host.setting = fakeSetting; host.print = fakePrint; g_host = &host; strcpy(g_zone, "5060"); strcpy(g_ui, "1"); g_zoneAt = GetTickCount() - 60000;
    for (int c = 0; c < grow::COLUMNS; c++) grow::g_cols[c] = g_table[c]; grow::g_total = g_table[grow::COLUMNS]; grow::g_now = &g_index; grow::g_query = &g_waitSum;
    // ---- the cost of each thing by itself
    AddonCanvas c = {}; volatile double with, without; g_window = 1; g_notes = false; frame(&c); without = each(20000, [&](int) { frame(&c); }); g_notes = true; with = each(20000, [&](int) { frame(&c); }); g_notes = false; printf("     the drawing thread: %.3f us a frame more (%.3f with, %.3f without)\n", with - without, with, without); ck("the drawing thread: under 1 us a frame", with - without < 1);
    double play = each(20000, [&](int) { scripts::swlpad_playBefore(); for (int k = 0; k < 6; k++) scripts::swlpad_stepNote((void*)(DWORD_PTR)(k % 3 + 1)); scripts::swlpad_playAfter(); }); printf("     the main thread, scripts: %.3f us a frame\n", play); ck("the main thread: under 2 us a frame", play < 2);
    // ---- twenty seconds and ten of play at 200 frames a second, looked at four times a second
    moment::g_looked = true; g_clock = ticks() - (LONGLONG)(20.0 * g_freq); moment::g_base = g_clock - g_freq; moment::State& s = moment::g_s; g_head = 0; s.at = 0; moment::g_on = true; s.since = ticks(); double most = 0, all = 0; int looks = 0;
    for (int i = 0; i < 80; i++) { for (int k = 0; k < 50; k++) { bool l = i % 8 == 3 && k == 20, g = i % 8 == 5 && k == 20; float ms = l ? 90 : g ? 60 : 5; add(ms, g ? 50 : 0); client(ms, l ? 88 : 3, g ? 58 : 4, l ? 85 : 0, g ? 50 : 0); } LONGLONG a = ticks(); moment::look(false); double t = (ticks() - a) * 1000. / g_freq; most = std::max(most, t); all += t; looks++; }
    printf("     Perf's own thread: %.3f ms for a look, four a second, at most %.3f\n", all / looks, most); ck("Perf's own thread: under 1 ms of each second", all / looks * 4 < 1); printf("     memory: %u KB, and %u for the frames, which were there already\n", (unsigned)(sizeof(moment::State) >> 10), (unsigned)(sizeof g_ring >> 10)); ck("memory: under 256 KB more", sizeof(moment::State) < 256 << 10);
    // ---- a mark
    for (int i = 0; i < 23; i++) { char n[60]; snprintf(n, sizeof n, "2020-01-%02d_10-00-00_old", i + 1); CreateDirectoryA((marks + n).c_str(), 0); moment::put(marks + n + "\\about.txt", "x"); } CreateDirectoryA((marks + "mine").c_str(), 0);
    s.heard = true; strcpy(moment::g_word, "here"); moment::g_askedAt = g_clock; InterlockedExchange(&moment::g_ask, 1); moment::marked(); ck("the mark asks our interface", said("[meter] tell") && moment::busy());
    static char o[200], sec[200]; double ui = 1000000, now = moment::ms(g_clock); // its clock: now is 1000000
    g_meter[g_meterN++] = "b 1000000"; g_meter[g_meterN++] = "n p 0 chat: drawing"; g_meter[g_meterN++] = "n p 1 the step itself"; const rec::Hitch& last = s.longs[(s.nLong - 1) % moment::HITCHES].p.h; snprintf(o, sizeof o, "o 1000000 | %.0f:40:0:35", ui - (now - last.t) - 2); g_meter[g_meterN++] = o; snprintf(sec, sizeof sec, "s 1000000 30 60 90 9 0 0 2 -1 -1 0 0 0"); g_meter[g_meterN++] = sec; moment::listen(now);
    strcpy(moment::g_word, "again"); moment::g_askedAt = g_clock + 2 * g_freq; InterlockedExchange(&moment::g_ask, 1); moment::marked(); ck("a second mark is noted beside the first", said("again is noted beside here"));
    for (int k = 0; k < 2000; k++) { add(5, 0); client(5, 3, 4, 0, 0); if (k % 50 == 49) moment::look(false); } g_heardLines.clear(); LONGLONG a = ticks(); moment::keep(); double wrote = (ticks() - a) * 1000. / g_freq; printf("     %s\n     written in %.0f ms, on Perf's own thread\n", g_heardLines.empty() ? "" : g_heardLines[0].c_str(), wrote);
    std::string dir; WIN32_FIND_DATAA d; HANDLE h = FindFirstFileA((marks + "*_here").c_str(), &d); if (h != INVALID_HANDLE_VALUE) { dir = marks + d.cFileName + "\\"; FindClose(h); } rec::Report r; ck("it reads like a recording", !dir.empty() && rec::read(dir, &r)); printf("     %u frames, %d hitches: files %d, card %d, ours %d; last %.0f\n", r.all.all, r.hitches, r.by[rec::FILES], r.by[rec::CARD], r.by[rec::OURS], r.last);
    ck("the causes are right", r.hitches >= 15 && r.by[rec::FILES] >= 7 && r.by[rec::CARD] >= 6 && r.by[rec::OURS] == 1); ck("both marks are in it", r.moment && r.marks.size() == 2 && r.marks[1].word == "again" && fabs(r.marks[1].t - r.marks[0].t - 2000) < 5); ck("ten seconds after it", fabs(r.last - r.marks[0].t - 10000) < 50);
    int n = 0, mine = 0, oldest = 0; h = FindFirstFileA((marks + "*").c_str(), &d); do { n += rec::ownFolder(d.cFileName); mine += !strcmp(d.cFileName, "mine"); oldest += !strncmp(d.cFileName, "2020-01-04", 10); } while (FindNextFileA(h, &d)); FindClose(h); ck("twenty are kept, and nothing of others is touched", n == 20 && mine == 1 && !oldest);
    if (FILE* t = fopen((dir + "report.txt").c_str(), "rb")) { char b[6000]; size_t k = fread(b, 1, sizeof b - 1, t); b[k] = 0; fclose(t); printf("%s\n", b); }
    puts(bad ? "FAIL moment" : "PASS moment"); return bad;
}
