// Work that must be done on the render thread between two frames: the last call the client makes before it shows a frame goes through us, only while somebody needs it.
#pragma once
#define NOT_FOUND "this client is not as expected; if it was before, restart the game" // also after a place could not be put back: then it still leads to an older copy of us
namespace tweak { namespace frame {
static patch::Call g_call; static int g_users; static volatile LONG g_count; // frames since it was first led here
enum { PLACES = 64 }; static volatile bool g_note; static volatile LONG g_places[PLACES], g_moves, g_place; // on which processor the thread was at this call, only while g_note: for halves.h
enum { JOBS = 6 }; static void (*g_do[JOBS])(); static volatile LONG g_due[JOBS];
extern "C" { void* swlpad_drawFrame; __attribute__((used, force_align_arg_pointer)) void swlpad_drawJobs() { g_count++; if (g_note) { LONG p = GetCurrentProcessorNumber() & (PLACES - 1); g_places[p]++; g_moves += p != g_place; g_place = p; } for (int i = 0; i < JOBS; i++) if (g_due[i]) { g_do[i](); InterlockedExchange(&g_due[i], 0); } } }
__attribute__((naked)) static void onFrame() { __asm__(PATCH_IN PATCH_SAVE "call _swlpad_drawJobs; " PATCH_LOAD PATCH_OUT "jmp *_swlpad_drawFrame"); }
static bool find() { using namespace patch; static bool looked; if (!looked) { looked = true; U8* p = only(client(), "E8 ?? ?? ?? ?? BB 01 00 00 00 85 5D 08 0F 85 ?? ?? ?? ?? A1 ?? ?? ?? ?? 8B 08 8B 51 20 57 6A 00 50 FF D2 85 C0"); if (U8* f = p ? target(p) : 0) { g_call = {p, (void*)onFrame, f}; swlpad_drawFrame = f; } } return g_call.at != 0; }
static bool hold() { if (!find()) return false; if (!g_users && !patch::lead(g_call)) return false; g_users++; return true; }
static bool drop() { if (--g_users) return true; patch::undo(g_call); return patch::quiet(); }
static void post(int i, void (*f)()) { if (!g_due[i]) { g_do[i] = f; InterlockedExchange(&g_due[i], 1); } }
static bool done(int i, int ms) { for (; g_due[i] && ms > 0; ms -= 5) Sleep(5); return !g_due[i]; }
} }
