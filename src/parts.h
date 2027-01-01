// What our parts have found out about themselves in this start: two words of bits in the box (session.h), `fine` and `wrong`. Both for the same part: it was wrong first and has been fine since (session::give takes the bit of `fine` away), so it is settled and nobody is told of it as a fault. Neither: nobody has looked, or it had no occasion.
// tools/swlbox.py reads this table, so keep one part a line. Numbers are never used again for something else.
#pragma once
namespace parts {
// name, bit, in words
#define SWL_PARTS(X) \
    X(MESSAGES, 0, "the client's messages reach us") \
    X(GRAPHICS, 1, "the client asked for its graphics") \
    X(CORE, 2, "our core") \
    X(SETTINGS, 3, "the settings file") \
    X(UI, 4, "our interface answers") \
    X(CONTROLLER, 5, "a controller is there") \
    X(USED, 6, "the controller is used") \
    X(FRONT, 7, "the game is in front") \
    X(CLIENT, 8, "the client is the one we know") \
    X(HELPER, 9, "shaders are made beforehand") \
    X(ADDRESSES, 10, "free addresses") \
    X(MEMORY, 11, "free memory") \
    X(LOADING, 12, "loading screens") \
    X(PUTBACK, 13, "everything was put back") \
    X(ALONE, 14, "no other program in the game")
enum Part { NOBODY = -1,
#define X(name, bit, words) name = bit,
    SWL_PARTS(X)
#undef X
    MANY };
inline const char* words(int part) { switch (part) {
#define X(name, bit, words) case bit: return words;
    SWL_PARTS(X)
#undef X
    } return 0; }
inline int of(int code) { switch (code) { case 301: return CONTROLLER; case 303: return USED; case 304: return FRONT; case 401: return UI; case 403: return SETTINGS; case 503: return MEMORY; case 506: return HELPER; } return NOBODY; } // whose being fine again settles one of codes.h. Not in it: what stays true although later it goes well, as a loading screen that was slow
inline bool settled(int code, unsigned fine) { const int p = of(code); return p >= 0 && fine >> p & 1; }
}
