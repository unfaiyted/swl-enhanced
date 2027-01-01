// Listens to the game's chat window. Each of its tabs has a handler the client calls for every message shown there; we put ours in front of it
// (one entry of a table, put back when the core stops) and pass everything on unchanged. Nothing is sent, and nothing leaves this computer.
// See docs/findings.md. Typing is in typing.h.
#pragma once
#include <windows.h>
#include <stdio.h>
#include <string.h>
#include <string>
#include <vector>
#include "patch.h"
#include "links.h"
#include "history.h"
#include "due.h"
namespace chat {
static history::Lines g_lines; /* only the writer's, below */ static volatile unsigned g_count; /* the number of the newest line */ static void (*g_log)(const char*, ...);
static void** g_slot; typedef void (__fastcall *Handler)(void*, void*, void*, void*); static Handler g_was;

// ---------- the client's objects ----------
struct Str { union { char in[16]; const char* out; }; unsigned size, cap; }; // MSVC's std::string, as the client was built with
static bool readable(const void* p, size_t n) { return p && !IsBadReadPtr(p, n); }
static std::string get(const void* obj, int at) { const Str* s = (const Str*)((const char*)obj + at); if (!readable(s, sizeof *s) || s->size > s->cap || s->cap > 1 << 20) return ""; const char* p = s->cap < 16 ? s->in : s->out; if (!readable(p, s->size)) return ""; return std::string(p, s->size); }
enum { NODE_NAME = 0x30, NODE_NAME2 = 0x4C, CHANNEL_NAME = 0x1C, CHANNEL_NAME2 = 0x38, MSG_FROM = 0x24, MSG_TEXT = 0x40, SLOT_TARGET = 0x08 };

using links::plain;
// The client's thread only hangs a line onto this list and goes on: it never waits for us, whatever the writer is doing. Counting, sorting out and the files are the writer's
struct Raw { Raw* next; std::string tab, channel, from, text, links; char at[8]; }; static void* volatile g_in; // the newest first
static void add(const std::string& tab, const std::string& channel, const std::string& from, const std::string& text, const std::string& links = "") {
    Raw* r = new Raw{0, tab, channel, from, text, links, ""}; SYSTEMTIME c; GetLocalTime(&c); snprintf(r->at, sizeof r->at, "%02u:%02u", c.wHour % 100u, c.wMinute % 100u);
    void* was; do r->next = (Raw*)(was = g_in); while (InterlockedCompareExchangePointer(&g_in, r, was) != was);
}
static bool take() { // the writer's: what has come since, in its order
    Raw *r = (Raw*)InterlockedExchangePointer(&g_in, 0), *first = 0; if (!r) return false; while (r) { Raw* n = r->next; r->next = first; first = r; r = n; }
    while (first) { g_lines.add(first->tab, first->channel, first->from, first->text, first->at, first->links); Raw* n = first->next; delete first; first = n; } g_count = g_lines.count; return true;
}
static std::string named(const void* o, int a, int b) { std::string s = plain(get(o, a)); return s.empty() || s[0] == '#' ? [&] { std::string t = plain(get(o, b)); return t.empty() ? s : t; }() : s; }
static void __fastcall hear(void* slot, void* edx, void* group, void* msg) { // on the client's thread, so quick
    patch::In in;
    std::vector<links::Link> refs; std::string raw = get(msg, MSG_TEXT), text = plain(raw, &refs);
    static int shapes; if (shapes < 40) { std::string h = links::shape(raw, refs.size()); if (!h.empty()) { shapes++; g_log("chat: a name in brackets is not a link here: %s", h.c_str()); } } // how it was written, not what
    if (!text.empty() && readable(slot, 0x28)) {
        const char* node = *(const char**)((char*)slot + SLOT_TARGET); std::string tab, channel = named(group, CHANNEL_NAME, CHANNEL_NAME2);
        if (node) { node -= 0x10; tab = named(node, NODE_NAME, NODE_NAME2); }
        static std::vector<std::string> told; std::string k = tab + " <- " + channel; bool known = false; for (auto& t : told) known |= t == k; // names of tabs and channels only, never what was said
        if (!known && told.size() < 40) { told.push_back(k); g_log("chat: tab '%.40s' ('%.40s'), channel '%.40s' ('%.40s')", node ? plain(get(node, NODE_NAME)).c_str() : "", node ? plain(get(node, NODE_NAME2)).c_str() : "", plain(get(group, CHANNEL_NAME)).c_str(), plain(get(group, CHANNEL_NAME2)).c_str()); }
        add(tab, channel, plain(get(msg, MSG_FROM)), text, links::told(text, refs));
    }
    g_was(slot, edx, group, msg);
}
// Some answers of the game to what the player has written, such as "you are not in that channel", are not messages of a channel: they are put into a tab directly, and if its window is hidden they are dropped. So they are heard here.
typedef void (__fastcall *Note)(void*, void*, const void*, int); static Note g_noteWas; static void** g_noteSlot;
static void __fastcall note(void* node, void* edx, const void* s, int more) { patch::In in; std::string t = plain(get(s, 0)); if (!t.empty()) add(named(node, NODE_NAME, NODE_NAME2), "System", "", t); g_noteWas(node, edx, s, more); }

// ---------- finding the handler: by its class name, which the compiler left in the program ----------
static const char CLASS[] = ".?AV?$SlotFull2@VChatWindowNode_c@@U?$SignalSignatureObj2@XV?$Ptr_c@VChatGroupNode_c@@@@V?$Ptr_c@VChatGroupMessage_c@@@@VChatWindowNode_c@@@@XV?$Ptr_c@VChatGroupNode_c@@@@V?$Ptr_c@VChatGroupMessage_c@@@@@@";
static bool poke(void** at, void* v) { DWORD o; if (!VirtualProtect(at, 4, PAGE_READWRITE, &o)) return false; *at = v; VirtualProtect(at, 4, o, &o); return true; }
static void** find(HMODULE m) {
    void** t = patch::vtable(m, CLASS); if (!t || !patch::code(t[2], 0x140)) return 0; unsigned char* f = (unsigned char*)t[2];
    for (int i = 0; i < 0x140; i++) if (f[i] == 0xC2) return f[i + 1] == 8 && f[i + 2] == 0 ? &t[2] : 0; return 0; // it must take two arguments, as ours does
}
static void** findNote(HMODULE m) { // the tab's own function for a line without a channel
    void** t = patch::vtable(m, ".?AVChatWindowNode_c@@"); return t && patch::code(t[7], 0x60) && patch::same((patch::U8*)t[7], "55 8B EC 83 E4 F8 83 EC 54 A1 ?? ?? ?? ?? 33 C4 89 44 24 50 8B 55 08 53 56 8B D9 57 8D 4C 24 40") ? &t[7] : 0;
}

// ---------- for the UI: chat.xml has the latest lines, chatall.xml everything kept ----------
static std::string unxml(std::string s) { static const char* E[][2] = {{"&lt;", "<"}, {"&quot;", "\""}, {"&amp;", "&"}}; for (auto& e : E) for (size_t i = 0; (i = s.find(e[0], i)) != std::string::npos; i++) s.replace(i, strlen(e[0]), e[1]); return s; }
static volatile bool g_hush; // another game has the files of this folder (store::second): its interface would show our lines. They wait here until we have the files
static volatile bool g_left; // as in store.h: the writer hung, and the files are the next core's
static unsigned write(const char* path, bool everything) { // the number of the newest line in it; 0: not written
    std::string t = g_lines.file(everything); const unsigned n = g_lines.count;
    char tmp[MAX_PATH + 80]; snprintf(tmp, sizeof tmp, "%s.new", path); if (FILE* f = fopen(tmp, "wb")) { bool ok = fwrite(t.data(), 1, t.size(), f) == t.size(); if (!fclose(f) && ok && !g_left && !g_hush && MoveFileExA(tmp, path, MOVEFILE_REPLACE_EXISTING) && (!everything || (g_lines.whole = n, true))) return n; } return 0;
}
static void recall(const char* path) { // after a reload of the core; what an earlier run of the game left is dropped
    WIN32_FILE_ATTRIBUTE_DATA a; FILETIME born, x, y, z; if (!GetFileAttributesExA(path, GetFileExInfoStandard, &a)) return; if (!GetProcessTimes(GetCurrentProcess(), &born, &x, &y, &z) || CompareFileTime(&a.ftLastWriteTime, &born) < 0) { DeleteFileA(path); return; }
    FILE* f = fopen(path, "rb"); if (!f) return; static char l[16384]; while (fgets(l, sizeof l, f)) { std::string s = l; auto at = [&](const char* k) { std::string q = std::string(" ") + k + "=\""; size_t i = s.find(q); if (i == std::string::npos) return std::string(); i += q.size(); size_t e = s.find('"', i); return e == std::string::npos ? std::string() : unxml(s.substr(i, e - i)); };
        if (s.compare(0, 3, "<L ")) continue; unsigned n = strtoul(at("n").c_str(), 0, 10); if (n > g_count && s.back() == '\n') { g_count = n; g_lines.put(n, at("w"), at("c"), s); } } fclose(f);
}
static char g_news[MAX_PATH + 64], g_all[MAX_PATH + 64]; static volatile unsigned g_told; /* the number the UI is given, once the file is there */ static HANDLE g_wake, g_thread; static volatile bool g_end, g_native; static volatile DWORD g_owes; // when the writer has something to do again although no line has come; 0: nothing
static void work(DWORD now) { // the lines since chatall.xml are always in chat.xml, so between the two nothing is missing, however fast they come
    static DWORD nextAll; static bool clean, again; const bool fresh = take(); g_owes = 0; if (g_hush) { clean = false; g_told = 0; g_lines.whole = 0; g_owes = due::in(now, 500); return; }
    if (g_native) { if (!clean) { DeleteFileA(g_news); DeleteFileA(g_all); g_told = 0; g_lines.whole = 0; clean = true; } return; } // the game's own controls: nobody reads the files. What was said stays in memory, for when the controller is back
    if (!g_count) return; const bool first = !g_told, all = g_told != g_lines.whole && due::at(now, nextAll);
    if (fresh || again || first || all) { clean = false; if (g_left) return; if (first || g_lines.piled() || all) { nextAll = due::in(now, 5000); write(g_all, true); } if (g_left) return; const unsigned n = write(g_news, false); again = !n; if (n) g_told = n; } // told is what the file really has. chat.xml comes last, so it is never behind chatall.xml
    g_owes = again ? due::in(now, 150) : g_told != g_lines.whole ? due::stamp(nextAll) : 0;
}
static DWORD WINAPI writer(void*) { while (WaitForSingleObject(g_wake, INFINITE) == WAIT_OBJECT_0 && !g_end) work(GetTickCount());
#ifdef CORE_HANGS
    Sleep(CORE_HANGS);
#endif
    return 0; }
static void start(const char* news, const char* all, void (*log)(const char*, ...)) {
    g_log = log; snprintf(g_news, sizeof g_news, "%s", news); snprintf(g_all, sizeof g_all, "%s", all); if (!g_hush) { recall(g_all); if (!g_count) DeleteFileA(g_news); } if (g_count || g_hush) g_owes = due::stamp(GetTickCount());
    g_slot = find(GetModuleHandleA(0)); if (!g_slot) { log("chat: the game's chat handler was not found, so our chat window stays empty"); return; }
    g_wake = CreateEventA(0, FALSE, FALSE, 0); g_end = false; g_thread = g_wake ? CreateThread(0, 0, writer, 0, 0, 0) : 0; if (!g_thread) { log("chat: no thread for its files, so our chat window stays empty"); g_slot = 0; return; } SetThreadPriority(g_thread, THREAD_PRIORITY_BELOW_NORMAL);
    g_was = (Handler)*g_slot; if (!poke(g_slot, (void*)hear)) { g_slot = 0; return; } log("chat: listening");
    g_noteSlot = findNote(GetModuleHandleA(0)); if (g_noteSlot) { g_noteWas = (Note)*g_noteSlot; if (!poke(g_noteSlot, (void*)note)) g_noteSlot = 0; } if (!g_noteSlot) log("chat: answers the game puts into a tab directly are not heard");
}
static bool stop() { // for another core. False: the writer still hangs in a file, so this code must not go
    if (g_noteSlot) poke(g_noteSlot, (void*)g_noteWas); if (g_slot) { poke(g_slot, (void*)g_was); g_slot = 0; Sleep(50); } g_noteSlot = 0; // lets a call in progress finish
    if (g_thread) { g_end = true; SetEvent(g_wake); if (WaitForSingleObject(g_thread, 5000) != WAIT_OBJECT_0) { g_left = true; return false; } CloseHandle(g_thread); g_thread = 0; CloseHandle(g_wake); g_wake = 0; } take(); if (g_count) write(g_all, true); return true; // the next core reads it, whichever controls are on
}
static void publish(DWORD now, bool native) { // from the thread that reads the controller: it only wakes the writer, about six times a second while lines come
    static DWORD next; if (!g_thread || !due::at(now, next)) return; const bool turned = native != g_native; g_native = native; const DWORD owes = g_owes; if (!turned && !g_in && !(owes && due::at(now, owes)) && !(native && g_told)) return; next = now + (native ? 1000 : 150); SetEvent(g_wake);
}

}
