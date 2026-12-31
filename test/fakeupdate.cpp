// Stands in for swlpad_update.exe in test/launcher.sh: its two signals and nothing else. FAKE_UPDATE=ready|fails|nothing|busy|button. Started with "auto" it also waits for the word to go on, and its exit code says what came out
#include <windows.h>
#include <stdio.h>
#include <string.h>
int main(int n, char** a) {
    const bool self = n > 1 && !strcmp(a[1], "auto");
    if (n > 1 && !strcmp(a[1], "report")) { if (FILE* f = fopen("updater.txt", "a")) { fprintf(f, "report%s\n", n > 2 && !strcmp(a[2], "asked") ? " asked" : ""); fclose(f); } return 0; } // "Report a problem" is a mode of the same program
    char how[16] = ""; GetEnvironmentVariableA("FAKE_UPDATE", how, sizeof how); if (FILE* f = fopen("updater.txt", "a")) { fprintf(f, "%s\n", self ? "auto" : "started"); fclose(f); } if (!strcmp(how, "nothing")) return 1; if (!strcmp(how, "busy")) return 5;
    HANDLE began = OpenEventA(EVENT_MODIFY_STATE, FALSE, "Local\\swlpad-update-began"), ready = OpenEventA(EVENT_MODIFY_STATE, FALSE, "Local\\swlpad-update-ready"); if (!began || !ready) return 1;
    SetEvent(began); Sleep(800); if (self) { if (!strcmp(how, "fails")) return 7; if (!strcmp(how, "button")) return 8; HANDLE go = OpenEventA(SYNCHRONIZE, FALSE, "Local\\swlpad-update-go"); SetEvent(ready); if (!go || WaitForSingleObject(go, 15000)) return 6; if (FILE* f = fopen("updater.txt", "a")) { fprintf(f, "go\n"); fclose(f); } Sleep(500); return 0; } if (!strcmp(how, "ready")) { SetEvent(ready); Sleep(500); } return 0;
}
