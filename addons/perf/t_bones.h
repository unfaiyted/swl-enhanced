// bones: when a skeleton has been loaded, the client looks through the name of each of its bones for "bonefx:", which marks a place for an effect. It takes every name apart letter by letter, makes each letter large by way of the C library's language settings, and compares it with a pattern that it takes apart anew as well. Hardly any bone has the mark, and hundreds of bones come at once.
// The mark has a ':' in it. A name without one cannot contain it, and that is seen at a glance. Whatever has a ':', a '&' (the client reads "&#58;" as ':') or any byte that is not plain ASCII (there are several ways to write a ':' with those) is the client's to judge, and so is every question that is not this very one.
// Outside the game: test/findbones.h, with every name in the installed game's skeletons
#pragma once
extern "C" { __attribute__((used)) void* swlpad_bonesWas; __attribute__((used)) volatile unsigned swlpad_bonesN[3]; } // the client's search. Seen at a glance, their letters, handed on. Only for the log
namespace tweak { namespace bones {
// (text, mark, from, to, letters), which the one who is called takes off the stack; the place or -1 in eax. A text: up to 15 letters at 0, or where they are; number at 0x10, room at 0x14. Only eax, ecx and edx are changed, as by the client's own
__attribute__((naked)) static void onFind() { __asm__(PATCH_IN "movl 8(%esp),%eax; cmpl $0,12(%esp); jne 9f; cmpl $-1,16(%esp); jne 9f; cmpl $-1,20(%esp); jne 9f; cmpl $7,0x10(%eax); jne 9f; cmpl $0x10,0x14(%eax); jae 9f; cmpl $0x656E6F62,(%eax); jne 9f; cmpl $0x3A786665,3(%eax); jne 9f; " // "bone", "efx:"
    "movl 4(%esp),%edx; movl 0x10(%edx),%ecx; cmpl $0x10,0x14(%edx); jb 1f; movl (%edx),%edx; 1: testl %ecx,%ecx; je 3f; 2: movb -1(%edx,%ecx),%al; cmpb $0x3A,%al; je 9f; cmpb $0x26,%al; je 9f; testb %al,%al; js 9f; decl %ecx; jne 2b; "
    "3: movl 4(%esp),%edx; movl 0x10(%edx),%edx; addl %edx,_swlpad_bonesN+4; incl _swlpad_bonesN; orl $-1,%eax; " PATCH_OUT "ret $20; 9: incl _swlpad_bonesN+8; " PATCH_OUT "jmp *_swlpad_bonesWas"); }
static patch::Call g_call;
static bool can(char* why, int size) {
    using namespace patch; static bool looked, ok; if (!looked) { looked = true; HMODULE m = client();
        U8 *at = only(m, "6A FF 6A FF 6A 00 8D 94 24 C0 00 00 00 52 8D 44 24 74 50 E8 ?? ?? ?? ?? 83 F8 FF 0F 84"), *f = at ? target(at + 19) : 0;
        ok = f && same(f, "55 8B EC 83 E4 F8 8B 45 0C 8B 40 10 83 EC 2C 53 8B 5D 10 56 57 85 C0 75 09 5F 5E 5B 8B E5 5D C2 14 00 8B 7D 14 3B DF"); if (ok) { g_call = {at + 19, (void*)onFind, f}; swlpad_bonesWas = f; } }
    snprintf(why, size, ok ? "the search was found" : "this client is not as expected"); return ok;
}
static bool set(bool on) { using namespace patch; if (on) return lead(g_call); bool ok = undo(g_call); return quiet() && ok; }
static int tell(char* o, int size) { static unsigned then[3]; unsigned n[3]; for (int i = 0; i < 3; i++) { unsigned v = swlpad_bonesN[i]; n[i] = v - then[i]; then[i] = v; } return snprintf(o, size, "%u names of bones without a mark, seen at a glance (%u letters not taken apart), %u looked through by the client", n[0], n[1], n[2]); } // since the last time
} }
