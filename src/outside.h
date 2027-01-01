// What the player is told in the game about the launcher: the guard (guard.h) has left our panel out of it, and in the launcher itself nothing of ours is there to say so. /padlauncher lets it in again. A short look into one small file at the start of the core, on a thread of ours.
#pragma once
#include "addons.h"
#include "session.h"
#include "guard.h"
namespace outside {
enum { COMMAND = 99999 }; /* of the numbers that go straight to the core, SwlPadChat.as, the last one */ static char g_dir[MAX_PATH + 2];
static void back(const char*) { session::Box b; const bool out = session::read(g_dir, 0, &b, session::LAUNCHER) && (b.part == session::LEFT || b.part == session::BAD || b.bad), ok = session::again(g_dir); addons::say("the panel in the launcher: %s", !ok ? "there is no note to change" : out ? "let in again" : "was not left out");
    addons::addLine(!ok ? "There is no note about the last start of the launcher, so nothing keeps our panel out of it." : out ? "Our panel will be in the launcher again the next time you open it." : "Our panel was not left out of the launcher. If it is missing, swlpad_launcher.log in the game's folder says why.", 0); }
static void begin() { // on the thread of the addons, when their folder for commands is there
    if (!addons::addCommand(0, COMMAND, "padlauncher", "our panel in the game's launcher: let it in again after it was left out", back)) addons::say("chat command /%s is not available", "padlauncher");
    session::Box b; if (!session::read(g_dir, 0, &b, session::LAUNCHER) || b.part != session::LEFT || b.bad < guard::TIMES || b.asked) return; session::asked(g_dir, 1, session::LAUNCHER); addons::notice("Our panel stays out of the game's launcher, as two starts with it did not end well. /padlauncher lets it in again"); }
static void start(const char* dir) { snprintf(g_dir, sizeof g_dir, "%s", dir); addons::g_more = begin; } // before addons::start
}
