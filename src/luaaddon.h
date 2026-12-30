// Addons written in Lua: a main.lua instead of an addon.dll. Lua itself is in third_party/lua. See docs/addons.md.
// A script gets no files, no programs and no network; an error or an endless loop stops the script, not the game.
// Callers make sure only one thread is in here at a time (addons.h holds g_lock).
#pragma once
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "addon.h"
extern "C" {
#include "../third_party/lua/lua.h"
#include "../third_party/lua/lauxlib.h"
#include "../third_party/lua/lualib.h"
}
namespace luaaddon {
static const size_t MEMORY = 32 << 20; enum { CMDS = 16 };
struct Script {
    lua_State* L = 0; const AddonHost* host = 0; const AddonCanvas* canvas = 0; size_t used = 0; LARGE_INTEGER until = {}, freq = {}, born = {}; bool dead = false; char error[256] = "";
    int commands = 0; int slot = -1; // slot: into g_run
};
// The host's commands carry no pointer, so each gets a function of its own.
static struct Run { Script* s; int fn; } g_run[8][CMDS]; static Script* g_scripts[8];
static Script* me(lua_State* L) { return *(Script**)lua_getextraspace(L); }
static void* alloc(void* u, void* p, size_t was, size_t n) {
    Script* s = (Script*)u; if (!p) was = 0; if (!n) { free(p); s->used -= was; return 0; }
    if (n > was && s->used + (n - was) > MEMORY) return 0; void* q = realloc(p, n); if (q) s->used += n - was; return q;
}
static void watch(lua_State* L, lua_Debug*) { // every so many instructions: has it run too long?
    Script* s = me(L); LARGE_INTEGER t; QueryPerformanceCounter(&t); if (t.QuadPart < s->until.QuadPart) return;
    lua_sethook(L, watch, LUA_MASKCOUNT, 1); if (s->L != L) lua_sethook(s->L, watch, LUA_MASKCOUNT, 1); luaL_error(L, "took too long, is there an endless loop?"); // from here on every step fails, so pcall cannot keep it going
}
static int trace(lua_State* L) { const char* m = lua_tostring(L, 1); luaL_traceback(L, L, m ? m : "error without a text", 1); return 1; }
static void fail(Script* s, const char* what) {
    s->dead = true; snprintf(s->error, sizeof s->error, "%s", what); if (char* e = strchr(s->error, '\n')) *e = 0;
    s->host->log(s->host, "stopped by an error: %.400s", what); char b[300]; snprintf(b, sizeof b, "Addon %s stopped: %s", s->host->name, s->error); s->host->print(s->host, b);
}
// Everything that touches the script goes through here, as Lua may only run out of memory inside a protected call.
static bool call(Script* s, int args, int ms) { // function and arguments are on the stack
    if (s->dead) { lua_settop(s->L, 0); return false; } int base = lua_gettop(s->L) - args; lua_pushcfunction(s->L, trace); lua_insert(s->L, base);
    QueryPerformanceCounter(&s->until); s->until.QuadPart += s->freq.QuadPart * ms / 1000; lua_sethook(s->L, watch, LUA_MASKCOUNT, 2000);
    bool ok = lua_pcall(s->L, args, 0, base) == LUA_OK; if (!ok) { const char* m = lua_tostring(s->L, -1); fail(s, m ? m : "out of memory"); } lua_settop(s->L, base - 1); return ok;
}
// ---- what scripts can call ----
static int lLog(lua_State* L) { luaL_tolstring(L, 1, 0); me(L)->host->log(me(L)->host, "%.480s", lua_tostring(L, -1)); return 0; }
static int lPrint(lua_State* L) { luaL_tolstring(L, 1, 0); me(L)->host->print(me(L)->host, lua_tostring(L, -1)); return 0; }
static void value(lua_State* L, const char* s) { if (!lua_stringtonumber(L, s)) lua_pushstring(L, s); }
static int lData(lua_State* L) { char b[128]; const char* k = luaL_checkstring(L, 1); if (me(L)->host->data(me(L)->host, k, b, sizeof b) <= 0) lua_pushnil(L); else value(L, b); return 1; }
static int stored(lua_State* L, int (*get)(const AddonHost*, const char*, const char*, char*, int)) { // comes back as the type of the default
    char b[1024]; const char* k = luaL_checkstring(L, 1); get(me(L)->host, k, "\x01", b, sizeof b); if (*b == 1) { lua_settop(L, 2); return 1; }
    int t = lua_type(L, 2); if (t == LUA_TBOOLEAN) lua_pushboolean(L, strcmp(b, "0") && strcmp(b, "false")); else if (t == LUA_TNUMBER) { if (!lua_stringtonumber(L, b)) lua_pushvalue(L, 2); } else lua_pushstring(L, b); return 1;
}
static int lSetting(lua_State* L) { return stored(L, me(L)->host->setting); }
static int lSaved(lua_State* L) { return stored(L, me(L)->host->saved); }
static int lSave(lua_State* L) {
    const char* k = luaL_checkstring(L, 1); if (lua_isnoneornil(L, 2)) { me(L)->host->save(me(L)->host, k, 0); return 0; }
    if (lua_isboolean(L, 2)) lua_pushstring(L, lua_toboolean(L, 2) ? "1" : "0"); else { luaL_checkstring(L, 2); lua_pushvalue(L, 2); }
    const char* v = lua_tostring(L, -1); if (strlen(v) > 1000 || strpbrk(v, "\r\n")) return luaL_error(L, "save: one line of at most 1000 characters"); me(L)->host->save(me(L)->host, k, v); return 0;
}
static int keep(lua_State* L, const char* list) { luaL_checktype(L, -1, LUA_TFUNCTION); lua_getfield(L, LUA_REGISTRYINDEX, list); lua_insert(L, -2); lua_rawseti(L, -2, luaL_len(L, -2) + 1); return 0; }
static int lFrame(lua_State* L) { lua_settop(L, 1); return keep(L, "frames"); }
static int lStop(lua_State* L) { lua_settop(L, 1); return keep(L, "stops"); }
static int entry(lua_State* L, const char* list) { // {first argument, function, state}
    luaL_checktype(L, 2, LUA_TFUNCTION); lua_createtable(L, 3, 0); lua_pushvalue(L, 1); lua_rawseti(L, -2, 1); lua_pushvalue(L, 2); lua_rawseti(L, -2, 2); lua_getfield(L, LUA_REGISTRYINDEX, list); lua_insert(L, -2); lua_rawseti(L, -2, luaL_len(L, -2) + 1); return 0;
}
static int lEvery(lua_State* L) { luaL_argcheck(L, luaL_checknumber(L, 1) >= .05, 1, "at least 0.05 seconds"); return entry(L, "timers"); }
static int lOn(lua_State* L) { luaL_checkstring(L, 1); return entry(L, "watches"); }
static int lClock(lua_State* L) { LARGE_INTEGER t; QueryPerformanceCounter(&t); lua_pushnumber(L, (double)(t.QuadPart - me(L)->born.QuadPart) / me(L)->freq.QuadPart); return 1; }
static int typedIn(lua_State* L) { // command function, words
    lua_rawgeti(L, LUA_REGISTRYINDEX, (int)lua_tointeger(L, 1)); const char* words = (const char*)lua_touserdata(L, 2); lua_pushstring(L, words); int args = 1; char b[256]; snprintf(b, sizeof b, "%s", words);
    for (char* w = b; args < 10;) { w += strspn(w, " "); if (!*w) break; size_t n = strcspn(w, " "); lua_pushlstring(L, w, n); args++; w += n; } lua_call(L, args, 0); return 0; // the whole text, then word by word
}
static void typed(int slot, int n, const char* words) { Run r = g_run[slot][n]; if (!r.s || r.s->dead) return; lua_pushcfunction(r.s->L, typedIn); lua_pushinteger(r.s->L, r.fn); lua_pushlightuserdata(r.s->L, (void*)words); call(r.s, 2, 200); }
template <int I> static void tramp(const char* w) { typed(I / CMDS, I % CMDS, w); }
template <int... I> struct Seq {}; template <int N, int... I> struct Make : Make<N - 1, N - 1, I...> {}; template <int... I> struct Make<0, I...> { typedef Seq<I...> T; };
typedef void (*Tramp)(const char*); template <int... I> static Tramp pickTramp(int n, Seq<I...>) { static const Tramp t[] = {tramp<I>...}; return t[n]; }
static int lCommand(lua_State* L) {
    Script* s = me(L); const char* name = luaL_checkstring(L, 1); const char* help = luaL_checkstring(L, 2); luaL_checktype(L, 3, LUA_TFUNCTION); if (s->commands == CMDS) return luaL_error(L, "at most %d commands", (int)CMDS);
    lua_settop(L, 3); int fn = luaL_ref(L, LUA_REGISTRYINDEX), n = s->commands; g_run[s->slot][n] = {s, fn}; bool ok = s->host->command(s->host, name, help, pickTramp(s->slot * CMDS + n, Make<8 * CMDS>::T())); if (ok) s->commands++; lua_pushboolean(L, ok); return 1;
}
static int lPerson(lua_State* L) { // text, function, and for members of the group only: what the others are told
    Script* s = me(L); const char* text = luaL_checkstring(L, 1); luaL_checktype(L, 2, LUA_TFUNCTION); const char* why = luaL_optstring(L, 3, 0); if (s->commands == CMDS) return luaL_error(L, "at most %d commands", (int)CMDS);
    lua_pushvalue(L, 2); int fn = luaL_ref(L, LUA_REGISTRYINDEX), n = s->commands; g_run[s->slot][n] = {s, fn}; bool ok = s->host->person(s->host, text, why ? FOR_GROUP : FOR_ANYBODY, why, pickTramp(s->slot * CMDS + n, Make<8 * CMDS>::T())); if (ok) s->commands++; lua_pushboolean(L, ok); return 1;
}
static const AddonCanvas* paint(lua_State* L) { const AddonCanvas* c = me(L)->canvas; if (!c) luaL_error(L, "drawing works only inside swl.frame"); return c; }
static float num(lua_State* L, int i) { return (float)luaL_checknumber(L, i); }
static unsigned colour(lua_State* L, int i) { return (unsigned)(unsigned long long)luaL_checkinteger(L, i); }
static int cPanel(lua_State* L) { auto c = paint(L); float x = num(L, 2), y = num(L, 3), w = num(L, 4), h = num(L, 5); c->panel(c, x, y, w, h); return 0; }
static int cBox(lua_State* L) { auto c = paint(L); float x = num(L, 2), y = num(L, 3), w = num(L, 4), h = num(L, 5); unsigned q = colour(L, 6); c->box(c, x, y, w, h, (float)luaL_optnumber(L, 7, 0), q); return 0; }
static int cText(lua_State* L) { auto c = paint(L); float x = num(L, 2), y = num(L, 3), h = num(L, 4); unsigned q = colour(L, 5); static const char* const al[] = {"left", "middle", "right", 0}; int a = luaL_checkoption(L, 7, "left", al); luaL_tolstring(L, 6, 0); const char* t = lua_tostring(L, -1); c->text(c, x, y, h, q, t, a); return 0; }
static int cWidth(lua_State* L) { auto c = paint(L); float h = num(L, 2); lua_pushnumber(L, c->textWidth(c, h, luaL_checkstring(L, 3))); return 1; }
static void file(lua_State* L, const char* name) { // leaves the file's function; source text only: prepared bytecode could break out of Lua
    char p[MAX_PATH + 96], q[80]; snprintf(p, sizeof p, "%s%s.lua", me(L)->host->dir, name); snprintf(q, sizeof q, "@%s.lua", name); FILE* f = fopen(p, "rb"); if (!f) luaL_error(L, "%s.lua is missing", name);
    fseek(f, 0, SEEK_END); long n = ftell(f); rewind(f); char* b = n >= 0 && n < 1 << 20 ? (char*)malloc(n + 1) : 0; if (b) n = (long)fread(b, 1, n, f); fclose(f); if (!b) luaL_error(L, "%s.lua is too large", name);
    int at = n >= 3 && !memcmp(b, "\xEF\xBB\xBF", 3) ? 3 : 0, bad = luaL_loadbufferx(L, b + at, n - at, q, "t"); free(b); if (bad) lua_error(L);
}
static int lRequire(lua_State* L) { // another file of the same addon
    const char* n = luaL_checkstring(L, 1); size_t l = strlen(n); for (const char* c = n; *c; c++) if (!isalnum((BYTE)*c) && *c != '_') l = 0; if (!l || l > 40) return luaL_error(L, "require: a file name without folder and ending");
    lua_getfield(L, LUA_REGISTRYINDEX, "files"); lua_getfield(L, -1, n); if (!lua_isnil(L, -1)) return 1; lua_pop(L, 1); file(L, n);
    lua_call(L, 0, 1); if (lua_isnil(L, -1)) { lua_pop(L, 1); lua_pushboolean(L, 1); } lua_pushvalue(L, -1); lua_setfield(L, -3, n); return 1;
}
// ---- life ----
static int each(lua_State* L, const char* list, int (*what)(lua_State*, int)) { // what(L, index of the entry on the stack)
    lua_getfield(L, LUA_REGISTRYINDEX, list); int t = lua_gettop(L); for (int i = 1, n = (int)luaL_len(L, t); i <= n; i++) { lua_rawgeti(L, t, i); what(L, t + 1); lua_settop(L, t); } lua_settop(L, t - 1); return 0;
}
static int stopIn(lua_State* L) { return each(L, "stops", [](lua_State* L, int at) { lua_pushvalue(L, at); lua_call(L, 0, 0); return 0; }); }
static void close(Script* s) {
    if (s->L && !s->dead) { lua_pushcfunction(s->L, stopIn); call(s, 0, 200); }
    if (s->slot >= 0) { memset(g_run[s->slot], 0, sizeof g_run[0]); g_scripts[s->slot] = 0; }
    if (s->L) { s->dead = true; lua_sethook(s->L, 0, 0, 0); lua_close(s->L); } delete s;
}
static int setup(lua_State* L) {
    static const luaL_Reg libs[] = {{"_G", luaopen_base}, {"string", luaopen_string}, {"table", luaopen_table}, {"math", luaopen_math}, {"utf8", luaopen_utf8}, {"coroutine", luaopen_coroutine}, {"os", luaopen_os}, {0, 0}};
    for (const luaL_Reg* l = libs; l->name; l++) { luaL_requiref(L, l->name, l->func, 1); lua_pop(L, 1); }
    for (auto n : {"dofile", "loadfile", "load", "collectgarbage", "print"}) { lua_pushnil(L); lua_setglobal(L, n); }
    lua_getglobal(L, "string"); lua_pushnil(L); lua_setfield(L, -2, "dump"); lua_pop(L, 1);
    lua_getglobal(L, "os"); for (auto n : {"execute", "exit", "getenv", "remove", "rename", "setlocale", "tmpname"}) { lua_pushnil(L); lua_setfield(L, -2, n); } lua_pop(L, 1);
    for (auto n : {"frames", "timers", "watches", "stops", "files"}) { lua_newtable(L); lua_setfield(L, LUA_REGISTRYINDEX, n); }
    static const luaL_Reg api[] = {{"log", lLog}, {"print", lPrint}, {"data", lData}, {"setting", lSetting}, {"saved", lSaved}, {"save", lSave}, {"command", lCommand}, {"person", lPerson}, {"frame", lFrame}, {"every", lEvery}, {"on", lOn}, {"stop", lStop}, {"clock", lClock}, {0, 0}};
    luaL_newlib(L, api); lua_setglobal(L, "swl"); lua_pushcfunction(L, lRequire); lua_setglobal(L, "require"); lua_pushcfunction(L, lPrint); lua_setglobal(L, "print");
    static const luaL_Reg draw[] = {{"panel", cPanel}, {"box", cBox}, {"text", cText}, {"textwidth", cWidth}, {0, 0}}; luaL_newlib(L, draw); lua_setfield(L, LUA_REGISTRYINDEX, "canvas"); return 0;
}
static Script* open(const AddonHost* host) { // null, with the reason logged, if it does not run
    int slot = 0; while (slot < 8 && g_scripts[slot]) slot++; if (slot == 8) { host->log(host, "at most 8 Lua addons at a time"); return 0; }
    Script* s = new Script; s->host = host; s->L = lua_newstate(alloc, s); if (!s->L) { delete s; return 0; } *(Script**)lua_getextraspace(s->L) = s; s->slot = slot; g_scripts[slot] = s; QueryPerformanceFrequency(&s->freq); QueryPerformanceCounter(&s->born);
    lua_pushcfunction(s->L, setup); if (!call(s, 0, 500)) { close(s); return 0; }
    lua_pushcfunction(s->L, [](lua_State* L) { file(L, "main"); lua_call(L, 0, 0); return 0; }); if (!call(s, 0, 500)) { close(s); return 0; } return s;
}
static double g_now; // while one frame runs
static int frameIn(lua_State* L) {
    each(L, "watches", [](lua_State* L, int at) { // {key, function, last value}: game data that changed
        Script* s = me(L); lua_rawgeti(L, at, 1); lua_rawgeti(L, at, 3); const char* was = lua_tostring(L, -1); char b[128] = ""; s->host->data(s->host, lua_tostring(L, at + 1), b, sizeof b); if (!strcmp(was ? was : "", b)) return 0;
        lua_pushstring(L, b); lua_rawseti(L, at, 3); lua_rawgeti(L, at, 2); if (*b) value(L, b); else lua_pushnil(L); if (was && *was) value(L, was); else lua_pushnil(L); lua_call(L, 2, 0); return 0; });
    each(L, "timers", [](lua_State* L, int at) { // {seconds, function, due}
        lua_rawgeti(L, at, 1); double gap = lua_tonumber(L, -1); lua_rawgeti(L, at, 3); bool first = lua_isnil(L, -1); if (!first && g_now < lua_tonumber(L, -1)) return 0;
        lua_pushnumber(L, g_now + gap); lua_rawseti(L, at, 3); if (!first) { lua_rawgeti(L, at, 2); lua_call(L, 0, 0); } return 0; });
    return each(L, "frames", [](lua_State* L, int at) {
        const AddonCanvas* c = me(L)->canvas; lua_pushvalue(L, at); lua_getfield(L, LUA_REGISTRYINDEX, "canvas"); lua_pushnumber(L, c->width); lua_setfield(L, -2, "width"); lua_pushnumber(L, c->height); lua_setfield(L, -2, "height"); lua_call(L, 1, 0); return 0; });
}
static void frame(Script* s, const AddonCanvas* c) {
    if (s->dead) return; LARGE_INTEGER t; QueryPerformanceCounter(&t); g_now = (double)(t.QuadPart - s->born.QuadPart) / s->freq.QuadPart; s->canvas = c; lua_pushcfunction(s->L, frameIn); call(s, 0, 100); s->canvas = 0;
}
}
