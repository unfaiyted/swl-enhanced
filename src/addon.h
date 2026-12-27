// Everything an addon needs: include this one file. See docs/addons.md.
// Plain C layout, so any compiler that can make a 32-bit Windows DLL will do.
#pragma once
enum { ADDON_ABI = 3 };

struct AddonHost { // what we offer; pass the pointer itself as first argument. Any thread may call these
    int abi; const char* name; const char* dir;                                              // dir: the addon's own folder, ends in a backslash
    void (*log)(const AddonHost*, const char* format, ...);                                  // goes to swlpad.log
    int (*data)(const AddonHost*, const char* key, char* out, int size);                     // live game data as text; returns its length, or -1 if not known (yet)
    int (*setting)(const AddonHost*, const char* key, const char* otherwise, char* out, int size); // from [Settings] in the addon's addon.ini
    void (*save)(const AddonHost*, const char* key, const char* value);                      // remembers something in saved.ini
    int (*saved)(const AddonHost*, const char* key, const char* otherwise, char* out, int size);
    // Registers the chat command /name. run gets the words typed after it, never at the same time as frame(). name: up to 20 lower-case letters and digits.
    // False if the name is taken. Ends with the addon.
    bool (*command)(const AddonHost*, const char* name, const char* help, void (*run)(const char* words));
    void (*print)(const AddonHost*, const char* text);                                       // a line in the game's chat window, seen only by the player
};
// Drawing. Units: the screen is 900 high or more, whatever its resolution. Colours are 0xAARRGGBB. Text is UTF-8.
struct AddonCanvas {
    int size; float width, height; unsigned frame;
    void (*panel)(const AddonCanvas*, float x, float y, float w, float h);                   // start here: boxes and text are placed inside the panel. At most 8 panels
    void (*box)(const AddonCanvas*, float x, float y, float w, float h, float radius, unsigned colour);
    void (*text)(const AddonCanvas*, float x, float y, float height, unsigned colour, const char* text, int align); // align: 0 x is the left end, 1 the middle, 2 the right end
    float (*textWidth)(const AddonCanvas*, float height, const char* text);
    void* swapChain;                                                                         // IDXGISwapChain*, for those who draw themselves; leave the pipeline as it was
};
struct Addon {
    int abi; const char* title;
    void (*frame)(const AddonCanvas*); // every frame, on the game's drawing thread: be quick. May be null
    bool (*stop)();                    // undo everything, end your threads; false = not safe to unload. May be null
};
// The one export, called on a thread of ours. Return null to refuse.
#define SWLPAD_ADDON extern "C" __declspec(dllexport) const Addon* swlpad_addon(const AddonHost* host)
