// swlpad_shaders.exe: makes shaders for the switch `ready` of Perf, outside the game, and tries for `gather` whether calls of Linux get through (pages.h). Started by the addon with the name of the memory both share, never by hand; it ends when the game does. See work.h
#include "work.h"
#include "pages.h"
int WINAPI WinMain(HINSTANCE, HINSTANCE, LPSTR tail, int) { SetErrorMode(SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX); if (tail && !strcmp(tail, "pages")) TerminateProcess(GetCurrentProcess(), pages::probe()); if (tail && *tail) work::process(tail); TerminateProcess(GetCurrentProcess(), 0); return 0; } // threads may still be at work: what they do is not needed any more
