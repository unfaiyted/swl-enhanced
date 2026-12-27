// Listens to the game's chat window. Each of its tabs has a handler the client calls for every message shown there; we put ours in front of it
// (one entry of a table, put back when the core stops) and pass everything on unchanged. Nothing is sent, and nothing leaves this computer.
// Also brings up the game's own line for typing while its window is hidden. See docs/findings.md.
#pragma once
#include <windows.h>
#include <stdio.h>
#include <string.h>
#include <string>
#include <vector>
namespace chat {
enum { KEEP = 200, NEWS = 40, LONGEST = 400 };
struct Line { unsigned n; std::string tab, channel, from, text; };
static std::vector<Line> g_lines; static SRWLOCK g_lock = SRWLOCK_INIT; static unsigned g_count; static volatile LONG g_changed; static void (*g_log)(const char*, ...);
static void** g_slot; typedef void (__fastcall *Handler)(void*, void*, void*, void*); static Handler g_was;

// ---------- the client's objects ----------
struct Str { union { char in[16]; const char* out; }; unsigned size, cap; }; // MSVC's std::string, as the client was built with
static bool readable(const void* p, size_t n) { return p && !IsBadReadPtr(p, n); }
static std::string get(const void* obj, int at) { const Str* s = (const Str*)((const char*)obj + at); if (!readable(s, sizeof *s) || s->size > s->cap || s->cap > 1 << 20) return ""; const char* p = s->cap < 16 ? s->in : s->out; if (!readable(p, s->size)) return ""; return std::string(p, s->size); }
enum { NODE_NAME = 0x30, NODE_NAME2 = 0x4C, CHANNEL_NAME = 0x1C, CHANNEL_NAME2 = 0x38, MSG_FROM = 0x24, MSG_TEXT = 0x40, SLOT_TARGET = 0x08 };

static std::string plain(const std::string& s) { // no markup, no control characters, valid UTF-8
    std::string o; for (size_t i = 0; i < s.size() && o.size() < LONGEST;) {
        unsigned char c = s[i];
        if (c == '<') { size_t e = s.find('>', i); if (e != std::string::npos && (isalpha((unsigned char)s[i + 1]) || s[i + 1] == '/')) { if (!_strnicmp(&s[i + 1], "br", 2)) o += ' '; i = e + 1; continue; } }
        if (c == '&') { static const struct { const char* k; char v; } E[] = {{"&lt;", '<'}, {"&gt;", '>'}, {"&amp;", '&'}, {"&quot;", '"'}, {"&apos;", '\''}, {"&nbsp;", ' '}}; bool hit = false; for (auto& e : E) if (!s.compare(i, strlen(e.k), e.k)) { o += e.v; i += strlen(e.k); hit = true; break; } if (hit) continue; }
        if (c < 0x20 || c == 0x7F) { if (!o.empty() && o.back() != ' ') o += ' '; i++; continue; } if (c < 0x80) { o += c; i++; continue; }
        int n = c >= 0xC2 && c < 0xE0 ? 1 : (c & 0xF0) == 0xE0 ? 2 : c >= 0xF0 && c < 0xF5 ? 3 : 0; bool ok = n && i + n < s.size() + 0; for (int k = 1; ok && k <= n; k++) ok = ((unsigned char)s[i + k] & 0xC0) == 0x80;
        if (ok) { o.append(s, i, n + 1); i += n + 1; } else { o += (char)(0xC0 | c >> 6); o += (char)(0x80 | (c & 0x3F)); i++; } // a lone byte: Latin-1
    }
    while (!o.empty() && o.back() == ' ') o.pop_back(); return o;
}
static void add(const std::string& tab, const std::string& channel, const std::string& from, const std::string& text) {
    AcquireSRWLockExclusive(&g_lock); g_lines.push_back({++g_count, tab, channel, from, text}); if (g_lines.size() > KEEP) g_lines.erase(g_lines.begin()); ReleaseSRWLockExclusive(&g_lock); InterlockedExchange(&g_changed, 1);
}
static std::string named(const void* o, int a, int b) { std::string s = plain(get(o, a)); return s.empty() || s[0] == '#' ? [&] { std::string t = plain(get(o, b)); return t.empty() ? s : t; }() : s; }
static void __fastcall hear(void* slot, void* edx, void* group, void* msg) { // on the client's thread, so quick
    std::string text = plain(get(msg, MSG_TEXT));
    if (!text.empty() && readable(slot, 0x28)) {
        const char* node = *(const char**)((char*)slot + SLOT_TARGET); std::string tab, channel = named(group, CHANNEL_NAME, CHANNEL_NAME2);
        if (node) { node -= 0x10; tab = named(node, NODE_NAME, NODE_NAME2); }
        static std::vector<std::string> told; std::string k = tab + " <- " + channel; bool known = false; for (auto& t : told) known |= t == k; // names of tabs and channels only, never what was said
        if (!known && told.size() < 40) { told.push_back(k); g_log("chat: tab '%.40s' ('%.40s'), channel '%.40s' ('%.40s')", node ? plain(get(node, NODE_NAME)).c_str() : "", node ? plain(get(node, NODE_NAME2)).c_str() : "", plain(get(group, CHANNEL_NAME)).c_str(), plain(get(group, CHANNEL_NAME2)).c_str()); }
        add(tab, channel, plain(get(msg, MSG_FROM)), text);
    }
    g_was(slot, edx, group, msg);
}

// ---------- finding the handler: by its class name, which the compiler left in the program ----------
static const char CLASS[] = ".?AV?$SlotFull2@VChatWindowNode_c@@U?$SignalSignatureObj2@XV?$Ptr_c@VChatGroupNode_c@@@@V?$Ptr_c@VChatGroupMessage_c@@@@VChatWindowNode_c@@@@XV?$Ptr_c@VChatGroupNode_c@@@@V?$Ptr_c@VChatGroupMessage_c@@@@@@";
static void** find(HMODULE m) {
    char* b = (char*)m; auto nt = (IMAGE_NT_HEADERS*)(b + ((IMAGE_DOS_HEADER*)b)->e_lfanew); auto s = IMAGE_FIRST_SECTION(nt); int n = nt->FileHeader.NumberOfSections;
    auto each = [&](bool code, auto f) { for (int i = 0; i < n; i++) if (!!(s[i].Characteristics & IMAGE_SCN_MEM_EXECUTE) == code && s[i].Characteristics & IMAGE_SCN_MEM_READ && s[i].SizeOfRawData) if (auto r = f(b + s[i].VirtualAddress, (size_t)(s[i].Misc.VirtualSize < s[i].SizeOfRawData ? s[i].Misc.VirtualSize : s[i].SizeOfRawData))) return r; return (char*)0; };
    auto word = [&](DWORD v, DWORD before, bool check) { return each(false, [&](char* p, size_t len) { for (size_t i = 12; i + 16 <= len; i += 4) if (*(DWORD*)(p + i) == v && (!check || (*(DWORD*)(p + i - 12) == before && *(DWORD*)(p + i - 8) == 0))) return p + i; return (char*)0; }); };
    char* name = each(false, [&](char* p, size_t len) { for (size_t i = 0; i + sizeof CLASS <= len; i += 4) if (*(DWORD*)(p + i) == *(DWORD*)CLASS && !memcmp(p + i, CLASS, sizeof CLASS)) return p + i; return (char*)0; }); if (!name) return 0;
    char* loc = word((DWORD)(name - 8), 0, true); if (!loc) return 0; char* ref = word((DWORD)(loc - 12), 0, false); if (!ref) return 0; void** table = (void**)(ref + 4); // type -> locator -> table
    unsigned char* f = (unsigned char*)table[2]; if (!each(true, [&](char* p, size_t len) { return (char*)f >= p && (char*)f + 0x140 < p + len ? p : (char*)0; })) return 0;
    for (int i = 0; i < 0x140; i++) if (f[i] == 0xC2) return f[i + 1] == 8 && f[i + 2] == 0 ? &table[2] : 0; return 0; // it must take two arguments, as ours does
}

// ---------- for the UI: chat.xml has the latest lines, chatall.xml everything kept ----------
static std::string xml(const std::string& s) { std::string o; for (char c : s) o += c == '&' ? "&amp;" : c == '<' ? "&lt;" : c == '"' ? "&quot;" : std::string(1, c); return o; }
static std::string unxml(std::string s) { static const char* E[][2] = {{"&lt;", "<"}, {"&quot;", "\""}, {"&amp;", "&"}}; for (auto& e : E) for (size_t i = 0; (i = s.find(e[0], i)) != std::string::npos; i++) s.replace(i, strlen(e[0]), e[1]); return s; }
static void write(const char* path, size_t most) {
    std::string t = "<Chat>\n"; char n[32]; AcquireSRWLockShared(&g_lock); for (size_t i = g_lines.size() > most ? g_lines.size() - most : 0; i < g_lines.size(); i++) { auto& l = g_lines[i]; snprintf(n, sizeof n, "<L n=\"%u\" w=\"", l.n); t += n + xml(l.tab) + "\" c=\"" + xml(l.channel) + "\" f=\"" + xml(l.from) + "\" t=\"" + xml(l.text) + "\"/>\n"; } ReleaseSRWLockShared(&g_lock); t += "</Chat>\n";
    char tmp[MAX_PATH + 80]; snprintf(tmp, sizeof tmp, "%s.new", path); if (FILE* f = fopen(tmp, "wb")) { bool ok = fwrite(t.data(), 1, t.size(), f) == t.size(); if (!fclose(f) && ok) MoveFileExA(tmp, path, MOVEFILE_REPLACE_EXISTING); }
}
static void recall(const char* path) { // after a reload of the core; what an earlier run of the game left is dropped
    WIN32_FILE_ATTRIBUTE_DATA a; FILETIME born, x, y, z; if (!GetFileAttributesExA(path, GetFileExInfoStandard, &a)) return; if (!GetProcessTimes(GetCurrentProcess(), &born, &x, &y, &z) || CompareFileTime(&a.ftLastWriteTime, &born) < 0) { DeleteFileA(path); return; }
    FILE* f = fopen(path, "rb"); if (!f) return; static char l[8192]; while (fgets(l, sizeof l, f)) { std::string s = l; auto at = [&](const char* k) { std::string q = std::string(" ") + k + "=\""; size_t i = s.find(q); if (i == std::string::npos) return std::string(); i += q.size(); size_t e = s.find('"', i); return e == std::string::npos ? std::string() : unxml(s.substr(i, e - i)); };
        if (s.compare(0, 3, "<L ")) continue; unsigned n = strtoul(at("n").c_str(), 0, 10); if (n > g_count) { g_count = n; g_lines.push_back({n, at("w"), at("c"), at("f"), at("t")}); } } fclose(f);
}
static char g_news[MAX_PATH + 64], g_all[MAX_PATH + 64]; static unsigned g_told; // the number the UI is given, once the file is there
static void start(const char* news, const char* all, void (*log)(const char*, ...)) {
    g_log = log; snprintf(g_news, sizeof g_news, "%s", news); snprintf(g_all, sizeof g_all, "%s", all); recall(g_all); if (g_count) g_changed = 1; else DeleteFileA(g_news);
    g_slot = find(GetModuleHandleA(0)); if (!g_slot) { log("chat: the game's chat handler was not found, so our chat window stays empty"); return; }
    DWORD o; if (!VirtualProtect(g_slot, 4, PAGE_READWRITE, &o)) { g_slot = 0; return; } g_was = (Handler)*g_slot; *g_slot = (void*)hear; VirtualProtect(g_slot, 4, o, &o); log("chat: listening");
}
static void stop() { if (g_slot) { DWORD o; if (VirtualProtect(g_slot, 4, PAGE_READWRITE, &o)) { *g_slot = (void*)g_was; VirtualProtect(g_slot, 4, o, &o); } g_slot = 0; Sleep(50); } if (g_count) write(g_all, KEEP); } // lets a call in progress finish
static void publish(DWORD now) {
    static DWORD next, nextAll; static bool all; if (g_changed && (LONG)(now - next) >= 0) { next = now + 150; InterlockedExchange(&g_changed, 0); AcquireSRWLockShared(&g_lock); unsigned n = g_count; ReleaseSRWLockShared(&g_lock); if (!g_told) write(g_all, KEEP); write(g_news, NEWS); g_told = n; all = true; }
    if (all && (LONG)(now - nextAll) >= 0) { nextAll = now + 5000; all = false; write(g_all, KEEP); }
}

// ---------- typing: the game's own input line, whose window our UI hides at other times ----------
static bool g_ours; static int g_typing; // g_ours: the UI says it has hidden that window; g_typing goes to the UI, which then shows it
static DWORD g_openAt, g_closeAt; static bool g_slash, g_asked;
static bool pressed(int vk) { return GetAsyncKeyState(vk) & 0x8000; }
static void open(DWORD now, bool slash) { g_typing = 1; g_openAt = now + 350; g_asked = true; g_slash = slash; g_closeAt = 0; } // the window needs a moment to come up
static void sent(DWORD now) { if (g_typing) g_closeAt = now + 500; }
static void type(DWORD now, bool focused, bool menu, void (*tap)(int)) {
    static bool ent, sl, esc; bool e = pressed(VK_RETURN), k = pressed(VK_OEM_2) || pressed(VK_DIVIDE), x = pressed(VK_ESCAPE), mod = pressed(VK_CONTROL) || pressed(VK_MENU) || pressed(VK_SHIFT);
    bool he = e && !ent, hk = k && !sl, hx = x && !esc; ent = e; sl = k; esc = x; if (!focused) return; if (!g_ours) { g_typing = 0; g_asked = false; return; }
    if (g_asked) { if ((LONG)(now - g_openAt) < 0 || e || k) return; g_asked = false; tap(VK_RETURN); if (g_slash) { Sleep(80); tap(VK_OEM_2); } g_log("chat: typing"); return; } // not while the key that asked is still down
    if (g_typing) { if (he || hx) g_closeAt = now + 400; if (g_closeAt && (LONG)(now - g_closeAt) >= 0) { g_typing = 0; g_closeAt = 0; g_log("chat: done typing"); } return; }
    if (!menu && !mod && (he || hk)) open(now, hk);
}
}
