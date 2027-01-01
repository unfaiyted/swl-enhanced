// The work of compiling shaders, outside the game: a second process of ours (helper.cpp, swlpad_shaders.exe) with as many threads as it is given. So neither the memory for it nor a crash in the compiler is the game's. The same threads can run inside the game if no process can be started.
// Only the compiler's DLL and the shader sources that lie in the game's folder are used, with the calls and the flags of the client, so what comes out is the same to the byte.
#pragma once
#include <windows.h>
#include <stdio.h>
#include <string>
#include <vector>
#include <map>
#include <set>
#include "quick.h"
#include "variants.h"
namespace work {
enum { SLOTS = 32, TEXT = 6144, MOST = 0x8000, THREADS = 32 }; enum { FREE, ASKED, TAKEN, DONE, BAD, SAME }; /* SAME: another one has or gets the same text, so the same shader comes out */ enum : unsigned { MAGIC = 0x354B5753, SLOW = 0x80000000 }; // SLOW: in the id, only the client's way
struct Slot { volatile LONG state; unsigned id, flags, len, quick, once, refused; every::Text proof; float ms; char source[64], target[12], text[TEXT]; unsigned char code[MOST]; }; // text: "NAME=1\n" for each option
struct Room { unsigned magic; DWORD game; volatile LONG stop, begun, alive, threads, low, used; char sources[MAX_PATH], compiler[MAX_PATH], kept[MAX_PATH]; Slot slot[SLOTS]; }; // shared by both. begun: a sign of life before there are threads, counted up while it reads the file of variants.h, which can take long on a slow disk. alive: threads at work. threads: how many may work, may change at any time. low: only what nobody else wants. used: the processor time of the second process so far, in ms, told by itself: asked from outside Wine seems to say next to nothing. kept: the file of variants.h
// In a slot once: only if nobody has made this text before; proof says which it was
struct Kept { HANDLE h = INVALID_HANDLE_VALUE; Kept(const char* name) { if (*name) h = CreateFileA(name, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0); } ~Kept() { if (h != INVALID_HANDLE_VALUE) CloseHandle(h); } unsigned size() { return h == INVALID_HANDLE_VALUE ? 0 : GetFileSize(h, 0); } bool read(unsigned at, void* p, unsigned n) { OVERLAPPED o = {}; o.Offset = at; DWORD got = 0; return ReadFile(h, p, n, &got, &o) && got == n; } };
struct Macro { const char *name, *value; }; struct Blob : IUnknown { virtual void* WINAPI GetBufferPointer() = 0; virtual SIZE_T WINAPI GetBufferSize() = 0; };
struct Tools { typedef HRESULT(WINAPI* Prepare)(const void*, SIZE_T, const char*, const Macro*, void*, Blob**, Blob**); typedef HRESULT(WINAPI* Compile)(const void*, SIZE_T, const char*, const Macro*, void*, const char*, const char*, UINT, UINT, Blob**, Blob**);
    Prepare prepare = 0; Compile compile = 0; HMODULE m = 0; std::string dir; std::map<std::string, std::string> files; std::set<every::Text> had; SRWLOCK lock = SRWLOCK_INIT;
    bool claim(const every::Text& t) { AcquireSRWLockExclusive(&lock); bool first = had.insert(t).second; ReleaseSRWLockExclusive(&lock); return first; } void leave(const every::Text& t) { AcquireSRWLockExclusive(&lock); had.erase(t); ReleaseSRWLockExclusive(&lock); }
    bool open(Room& r) { dir = r.sources; { Kept k(r.kept); every::scan(k, [&](const every::Row& x, unsigned) { InterlockedIncrement(&r.begun); if (x.size) had.insert(x.text); }); } InterlockedIncrement(&r.begun); m = LoadLibraryExA(r.compiler, 0, LOAD_WITH_ALTERED_SEARCH_PATH); if (m) { prepare = (Prepare)GetProcAddress(m, "D3DPreprocess"); compile = (Compile)GetProcAddress(m, "D3DCompile"); } return prepare && compile; }
    void close() { if (m) FreeLibrary(m); m = 0; files.clear(); had.clear(); }
    const std::string* file(const char* name) { // stays where it is once it is read. Null: not there, or a way out of the folder
        if (!shipped::below(name)) return 0; AcquireSRWLockExclusive(&lock); auto i = files.find(name); if (i == files.end()) { std::string s; if (FILE* f = fopen((dir + name).c_str(), "rb")) { char b[16384]; size_t n; while (s.size() < 1 << 20 && (n = fread(b, 1, sizeof b, f))) s.append(b, n); if (ferror(f)) s.clear(); fclose(f); } i = files.emplace(name, s).first; } ReleaseSRWLockExclusive(&lock); return i->second.empty() ? 0 : &i->second; } };
struct Include { Tools* t; Include(Tools* t) : t(t) {} virtual HRESULT WINAPI Open(int, const char* name, const void*, const void** data, UINT* n) { auto s = t->file(name); if (!s) return E_FAIL; *data = s->data(); *n = (UINT)s->size(); return S_OK; } virtual HRESULT WINAPI Close(const void*) { return S_OK; } }; // as Direct3D wants it: two functions, no more
static bool refusal(HRESULT h, const std::string& said) { return h < 0 && h != E_OUTOFMEMORY && said.find("error X") != said.npos && said.find("memory") == said.npos; } // the compiler itself says no to this source, and will the next time
static bool make(Tools& t, Slot& s, bool& same) {
    same = false; s.quick = s.refused = 0; s.proof = {}; // the slot had another one before
    std::vector<Macro> d; std::string text(s.text, strnlen(s.text, TEXT)); for (size_t at = 0; at < text.size();) { size_t e = text.find('\n', at), q = text.find('=', at); if (e == text.npos || q > e) return false; text[e] = text[q] = 0; d.push_back({&text[at], &text[q + 1]}); at = e + 1; } d.push_back({0, 0});
    auto src = t.file(s.source); if (!src) return false; Include in(&t); Blob *plain = 0, *code = 0, *said = 0; HRESULT h = t.prepare(src->data(), src->size(), s.source, d.data(), &in, &plain, &said); if (said) said->Release(); said = 0;
    if (s.once && h >= 0 && plain) { s.proof = every::named(s.target, s.flags, (const char*)plain->GetBufferPointer(), plain->GetBufferSize()); if (!t.claim(s.proof)) { plain->Release(); same = true; return true; } }
    if (h >= 0 && plain && !(s.id & SLOW)) { std::string whole((const char*)plain->GetBufferPointer(), plain->GetBufferSize()), made[2], all; size_t from, to; unsigned n; if (brief::array(whole, from, to, n)) { bool ok = true; for (int i = 0; ok && i < 2; i++) { std::string few = brief::with(whole, from, to, brief::FEW + i); h = t.compile(few.data(), few.size(), 0, 0, 0, "main", s.target, s.flags, 0, &code, &said); ok = h >= 0 && code; if (ok) made[i].assign((const char*)code->GetBufferPointer(), code->GetBufferSize()); if (code) code->Release(); if (said) said->Release(); code = said = 0; }
            h = 0; if (ok && brief::grow(made[0], made[1], n, all) && all.size() <= MOST) { plain->Release(); s.len = (unsigned)all.size(); memcpy(s.code, all.data(), s.len); s.quick = 1; return true; } } } // see quick.h; otherwise the client's way
    if (h >= 0 && plain) h = t.compile(plain->GetBufferPointer(), plain->GetBufferSize(), 0, 0, 0, "main", s.target, s.flags, 0, &code, &said); bool ok = h >= 0 && code && code->GetBufferSize() <= MOST; if (ok) { s.len = (unsigned)code->GetBufferSize(); memcpy(s.code, code->GetBufferPointer(), s.len); } if (!ok && plain && said) s.refused = refusal(h, std::string((const char*)said->GetBufferPointer(), said->GetBufferSize())); for (Blob* b : {plain, code, said}) if (b) b->Release(); if (!ok && s.once) t.leave(s.proof); return ok;
}
struct Hand { Room* r; Tools* t; HANDLE ask, done; int n; };
static DWORD WINAPI hand(void* p) { // one thread
    Hand h = *(Hand*)p; delete (Hand*)p; Room& r = *h.r; InterlockedIncrement(&r.alive); LARGE_INTEGER q, a, b; QueryPerformanceFrequency(&q); int low = -1;
    while (!r.stop) { if (h.n >= r.threads) { Sleep(50); continue; } WaitForSingleObject(h.ask, 200);
        for (auto& s : r.slot) { if (r.stop || h.n >= r.threads) break; if (InterlockedCompareExchange(&s.state, TAKEN, ASKED) != ASKED) continue; if (low != r.low) { low = r.low; SetThreadPriority(GetCurrentThread(), low ? THREAD_PRIORITY_IDLE : THREAD_PRIORITY_BELOW_NORMAL); } QueryPerformanceCounter(&a); bool same, ok = make(*h.t, s, same); QueryPerformanceCounter(&b); s.ms = (float)((b.QuadPart - a.QuadPart) * 1e3 / q.QuadPart); InterlockedExchange(&s.state, !ok ? BAD : same ? SAME : DONE); SetEvent(h.done); } }
    InterlockedDecrement(&r.alive); return 0;
}
static void names(const char* tail, char* room, char* ask, char* done) { sprintf(room, "swlpad_work_%s", tail); sprintf(ask, "%s_a", room); sprintf(done, "%s_d", room); }
static int most() { SYSTEM_INFO i; GetSystemInfo(&i); int n = (int)i.dwNumberOfProcessors; return n < 1 ? 1 : n > THREADS ? (int)THREADS : n; }
static void process(const char* tail) { // the second process, from beginning to end
    if (strlen(tail) > 40) return; char a[64], b[64], c[64]; names(tail, a, b, c); HANDLE m = OpenFileMappingA(FILE_MAP_ALL_ACCESS, FALSE, a), ask = OpenSemaphoreA(SYNCHRONIZE, FALSE, b), done = OpenEventA(EVENT_MODIFY_STATE, FALSE, c); auto r = m ? (Room*)MapViewOfFile(m, FILE_MAP_ALL_ACCESS, 0, 0, sizeof(Room)) : 0; if (!r || !ask || !done || r->magic != MAGIC) return; InterlockedIncrement(&r->begun);
    HANDLE game = OpenProcess(SYNCHRONIZE, FALSE, r->game); static Tools t; if (!game || !t.open(*r)) return; SetPriorityClass(GetCurrentProcess(), BELOW_NORMAL_PRIORITY_CLASS);
    for (int i = 0, n = most(); i < n; i++) if (HANDLE h = CreateThread(0, 1 << 20, hand, new Hand{r, &t, ask, done, i}, 0, 0)) CloseHandle(h);
    while (!r->stop && WaitForSingleObject(game, 200) == WAIT_TIMEOUT) { FILETIME a, b, k, u; auto ms = [](const FILETIME& f) { return ((ULONGLONG)f.dwHighDateTime << 32 | f.dwLowDateTime) / 10000; }; if (GetProcessTimes(GetCurrentProcess(), &a, &b, &k, &u)) r->used = (LONG)(ms(k) + ms(u)); } // the game is gone or does not need us: whatever is half done is lost, and nothing else
}
}
