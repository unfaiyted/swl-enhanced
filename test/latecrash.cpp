// A DLL that breaks while the process ends, when there are no other threads any more, for test/crash.sh
#include <windows.h>
extern "C" __declspec(dllimport) DWORD WINAPI ReportFault(void*, DWORD);
BOOL WINAPI DllMain(HINSTANCE, DWORD why, void* ends) { if (why == DLL_PROCESS_DETACH && ends) ReportFault(0, 0); return TRUE; } // straight to where a crash goes: Windows and Wine catch one in here themselves
