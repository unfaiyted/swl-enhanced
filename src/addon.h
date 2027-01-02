// Everything an addon needs: include this one file. See docs/addons.md.
// Plain C layout, so any compiler that can make a 32-bit Windows DLL will do.
#pragma once
enum { ADDON_ABI = 8 }; // the host only ever grows at its end, so addons built for 6 go on working: the core tells from swlpad_abi, below, what an addon was built for

struct AddonRumble { unsigned char low, high; unsigned short ms; }; // one step: low is the strong, slow motor on the left, high the light, quick one on the right, 0 to 255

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
    const struct AddonStage* (*stage)(const AddonHost*, int version);                        // for our developer's addon "stage" only, null for all others: docs/stage.md
    void (*rest)(const AddonHost*, long long until);                                         // from frame() only: this frame is shown no sooner than at this QueryPerformanceCounter time, at most 100 ms later. The core waits, after all addons have drawn
    // Lets the controller rumble: up to 16 steps, 2 seconds at most. Several at once are mixed, the strongest wins. Null and 0 end what this addon has playing. False if no controller can.
    bool (*rumble)(const AddonHost*, const AddonRumble* steps, int count);
    // An entry in our menu for another player. run gets "kind number group" when it is chosen: the two halves of the game's id for that player, and 1 if they are in the group or raid. Never at the same time as frame().
    // who: FOR_ANYBODY or FOR_GROUP. otherwise: with FOR_GROUP, all others see the entry grey with these words; null leaves it out for them.
    // The same run once more changes its entry, text null takes it away. Up to 4 for each addon; false if there is no room. Ends with the addon.
    bool (*person)(const AddonHost*, const char* text, int who, const char* otherwise, void (*run)(const char* person));
    // How a button in our own screens feels (FEEL_...). The core plays it itself in the moment of the press; the last addon that says so decides. Null and 0: nothing. Ends with the addon. Since interface 8.
    void (*feel)(const AddonHost*, int what, const AddonRumble* steps, int count);
};
enum { FEEL_HELD = 1, FEEL_MOVE, FEEL_PRESS, FEEL_BACK, FEEL_END, FEEL_REFUSED, FEEL_DONE, FEELS }; // HELD: each step while a direction is held. END: there is nothing in that direction. The first four in the order of their weight, as Menu in settings.h counts on it
enum { FOR_ANYBODY = 1, FOR_GROUP = 2 };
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
// Opens our own screens and moves the marks in them, for pictures. The core decides what is allowed (src/stage.h) and stops by itself when the player touches anything.
struct AddonStageState { int size; int live, screen, ready, front, held; char name[16], why[64]; int shooting, go, again, writing; unsigned flags, handed; int mode, door; }; // live: 1 on, 2 on and clean, 3 clean while the player plays, 4 on the list of characters. screen, name: what is open, 0 nothing. ready: a picture may be taken. why: what ended it. The rest is for the director, docs/showcase.md: it is there; presses of its two buttons; somebody types; what goes on (1 a fight, 2 a loot window, 4 a conversation); reports handed in; how somebody plays: 0 a controller, 1 our hotbars instead of the game's bar, 2 the game's own, 3 that with extra hotbars door: 1 the list of characters, 2 the loading picture after it.
struct AddonStage {
    int version;
    bool (*run)(const AddonHost*, const char* words, char* answer, int size); // one command, from a thread of yours: waits until it is done. False: the answer says why not
    void (*state)(const AddonHost*, AddonStageState*);                        // any thread; set size first
    bool (*dev)(const AddonHost*, const char* words, char* answer, int size); // since version 2: our own chat commands for tools/dev, src/devhand.h. The answer is lines of "key=value"
};
// The one export, called on a thread of ours. Return null to refuse.
#define SWLPAD_ADDON extern "C" { extern __declspec(dllexport) const int swlpad_abi; const int swlpad_abi = ADDON_ABI; } \
    extern "C" __declspec(dllexport) const Addon* swlpad_addon(const AddonHost* host)
