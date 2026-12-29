// tree: the client keeps everything that can be seen in a tree of boxes, and with each box a mask: who may see something in it. Whenever a thing comes, goes or moves to another box, it works out the mask anew from all things of the box. With a thousand new things in one box that is a thousand times a thousand steps; in a recording two frames had some 10 ms of it.
// One of these walks is a slip: when a thing moves, the client goes through its old box before it has taken the thing out, so it cannot find anything changed. The others nearly always find what was there before.
// We stand at the four calls and look at the first thing of the box only: if it may be seen by all, and the mask of the box says so already, the walk could but find the same (all bits stay all bits, whatever else is or-ed to them) and would stop there. Then we leave it out. In every other case the client walks as before. So each mask is the client's own to the bit, at any time, and nothing can be missing from the picture.
// This client gives every thing all bits when it is made and never changes them.
#pragma once
extern "C" { __attribute__((used)) void *swlpad_treeWas, **swlpad_treeThings, **swlpad_treeBoxes; __attribute__((used)) volatile unsigned swlpad_treeN[2]; } // the client's walk; where it keeps its two tables; left out, walked. Only for the log
namespace tweak { namespace tree {
// 4(%esp): the box, which we take off as the client's does. Box: its first thing at 4, its number at 8. Thing in a box: its number at 4. Tables: 8 bytes a thing, mask at 4; 24 bytes a box, mask at 0x14
__attribute__((naked)) static void onWalk() { __asm__(PATCH_IN "pushl %ecx; movl 8(%esp),%eax; testl %eax,%eax; je 1f; movl 4(%eax),%edx; testl %edx,%edx; je 1f; movl 4(%edx),%edx; movl _swlpad_treeThings,%ecx; movl (%ecx),%ecx; cmpl $-1,4(%ecx,%edx,8); jne 1f; "
    "movl 8(%eax),%eax; leal (%eax,%eax,2),%eax; movl _swlpad_treeBoxes,%ecx; movl (%ecx),%ecx; cmpl $-1,0x14(%ecx,%eax,8); jne 1f; incl _swlpad_treeN; popl %ecx; " PATCH_OUT "ret $4; 1: incl _swlpad_treeN+4; popl %ecx; " PATCH_OUT "jmp *_swlpad_treeWas"); }
static patch::Call g_call[4];
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8* f = only(m, "57 8B 7C 24 08 85 FF 0F 84 A0 00 00 00 53 55 56 8B 47 08 8B 1D ?? ?? ?? ?? 8D 04 40 8B 4C C3 14 8D 34 C3 8B 47 04 89 4C 24 14 33 C9 85 C0 74 14 8B 15 ?? ?? ?? ?? 8B 68 04 8B 40 08 0B 4C EA 04 85 C0 75 F2 F6 07 06 74 4D"); // the walk
        U8* at[4] = {only(m, "E8 ?? ?? ?? ?? 57 8B CB E8 ?? ?? ?? ?? 56 E8 ?? ?? ?? ?? 83 C4 04 5F B8 01 00 00 00"), only(m, "E8 ?? ?? ?? ?? 57 8B CB E8 ?? ?? ?? ?? 83 05 ?? ?? ?? ?? 01 83 05 ?? ?? ?? ?? 01 5F 8B C6 5E 5B C2 08 00"), // taken out; put in
            only(m, "E8 ?? ?? ?? ?? 53 8B CD E8 ?? ?? ?? ?? 8B 46 0C 85 C0 74 08 8B 56 08 89 50 08 EB 06"), only(m, "E8 ?? ?? ?? ?? 57 8B CD E8 ?? ?? ?? ?? 8B 57 08 A1 ?? ?? ?? ?? 83 04 90 01")}; // moved: the old box, the new one
        ok = f && same(f + 0x96, "3B 4C 24 14 89 4E 14 74 0B 8B 7F 24 85 FF 0F 85 66 FF FF FF 5E 5D 5B 5F C2 04 00"); // writes the mask, and goes up only if it is another
        for (int i = 0; ok && i < 4; i++) { ok = at[i] && target(at[i] + 8) == f; if (ok) g_call[i] = {at[i] + 8, (void*)onWalk, f}; }
        if (ok) { swlpad_treeWas = f; swlpad_treeBoxes = *(void***)(f + 21); swlpad_treeThings = *(void***)(f + 50); ok = inside(swlpad_treeBoxes) && inside(swlpad_treeThings); } }
    snprintf(why, size, ok ? "the walk was found" : "this client is not as expected"); return ok;
}
static bool set(bool on) {
    using namespace patch; bool ok = true; if (on) { swlpad_treeN[0] = swlpad_treeN[1] = 0; for (auto& c : g_call) ok = ok && lead(c); if (ok) return true; }
    for (auto& c : g_call) ok = undo(c) && ok; return quiet() && ok && !on;
}
static int tell(char* o, int size) { static unsigned then[2]; unsigned n[2]; for (int i = 0; i < 2; i++) { unsigned v = swlpad_treeN[i]; n[i] = v < then[i] ? v : v - then[i]; then[i] = v; } return snprintf(o, size, "%u walks through the things of a box left out, %u made", n[0], n[1]); } // since the last time
} }
