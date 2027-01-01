// Short codes for what is known to go wrong, for reports and for docs/problems.md, where each has its line (test/logging.py compares). A code is a hint and no proof. Numbers are never used again for something else.
#pragma once
// number, one plain sentence
#define SWL_CODES(X) \
    X(101, "Our part for the launcher is missing or was not loaded.") \
    X(102, "This is another version of the launcher than the one we know, so our part does nothing there.") \
    X(103, "The launcher stopped drawing or stopped answering.") \
    X(104, "Clicks in the launcher land beside what was clicked, probably because of the scaling of Windows.") \
    X(105, "Windows has been on for more than 25 days, and versions of ours before 0.1.0-pre.12 do nothing then.") \
    X(106, "The launcher ended badly while our part was in it.") \
    X(201, "The start stopped while a part of ours was being switched on.") \
    X(202, "The game crashed in the driver of the graphics card.") \
    X(203, "The game ended by itself, and nobody had asked it to.") \
    X(204, "A file of ours is gone, and a virus scanner has probably taken it.") \
    X(205, "The files of ours are not all of the same version.") \
    X(206, "The game runs with DirectX 9, where nothing of ours can be drawn.") \
    X(207, "A part of ours could not put everything back in time when it was switched off or replaced.") \
    X(208, "Several starts in a row ended badly.") \
    X(209, "The game crashed in a part of ours.") \
    X(210, "The stack of the game ran full, probably because an overlay and our loader called each other in a circle.") \
    X(301, "No controller was found.") \
    X(302, "The same controller comes twice, probably through Steam Input and directly.") \
    X(303, "A controller is there, but none of its buttons has done anything.") \
    X(304, "The game was not the window in front, so the controller was not used.") \
    X(401, "Our interface did not answer.") \
    X(402, "Another change of the game's windows may be in the way of ours.") \
    X(403, "The settings file is damaged, or cannot be read or written.") \
    X(404, "Three DirectX files of Microsoft are missing on Linux, so menus can stay white and load slowly.") \
    X(501, "The connection to the game's server was lost or did not come about.") \
    X(502, "Reading from the disk took most of the loading time.") \
    X(503, "The game had hardly any memory left.") \
    X(504, "Making shaders took most of the time.") \
    X(505, "The game has used up most of the addresses a 32-bit program can have.") \
    X(506, "Shaders could not be made beforehand, so the first visit to a place can stutter.") \
    X(601, "Another program is hooked into the game, such as an overlay or a recorder.") \
    X(701, "This is another version of the game than the one we know, so some parts stay off.")
namespace codes { inline const char* words(int code) { switch (code) {
#define X(number, sentence) case number: return sentence;
    SWL_CODES(X)
#undef X
    } return 0; } }
