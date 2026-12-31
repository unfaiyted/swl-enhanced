// Stands in for swlpad_update.exe in test/launcher.sh: its two signals and nothing else. FAKE_UPDATE=ready|fails|nothing|busy
#include <windows.h>
#include <stdio.h>
#include <string.h>
int main() {
    char how[16] = ""; GetEnvironmentVariableA("FAKE_UPDATE", how, sizeof how); if (FILE* f = fopen("updater.txt", "a")) { fprintf(f, "started\n"); fclose(f); } if (!strcmp(how, "nothing")) return 1; if (!strcmp(how, "busy")) return 5;
    HANDLE began = OpenEventA(EVENT_MODIFY_STATE, FALSE, "Local\\swlpad-update-began"), ready = OpenEventA(EVENT_MODIFY_STATE, FALSE, "Local\\swlpad-update-ready"); if (!began || !ready) return 1;
    SetEvent(began); Sleep(800); if (!strcmp(how, "ready")) { SetEvent(ready); Sleep(500); } return 0;
}
