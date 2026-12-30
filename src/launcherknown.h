// The one version of Funcom's launcher (ClientPatcher.exe) this was made for, and what is looked at to be sure of it. "??" is a part of an address, which moves with the program.
// test/launcher_known.py holds the installed file against this list without starting it.
#pragma once
struct LauncherCode { unsigned long at; const char* bytes; const char* what; };
struct LauncherKnown { unsigned long stamp, size, movie, gui, getVariable, getCursorPos, updateLayered; LauncherCode code[6]; }; // all addresses counted from where the program begins; gui: +0x110 window, +0xE8 width, +0xEC height
static const LauncherKnown launcherKnown = {0x60184D21, 0x7FD000, 0x784D94, 0x7793FC, 0x115160, 0x43D378, 0x43D360, {
    {0x115160, "558bec8b490c8b018b80a00000005dffe0", "read a value of the Flash"},
    {0x063AF0, "558bec83ec20a1????????33c58945fc8d45e450ff15????????8b97100100008d4dec5152ff15????????8b45e42b45ec", "where the pointer is"},
    {0x0637A0, "558bec538b5d0c56578b7d0881fb81000000751b8b45148b3085f67457566aeb57ff15????????89", "the window's messages"},
    {0x063830, "558bec83e4f883ec34538b5d0856578b7d0c83ff10772b74178bc783e8020f85b501000050ff15", "the pointer's messages"},
    {0x063690, "558bec83ec10568bf08b86a80000008b088b510c5750ffd23d680876880f84e30000003d69087688", "drawing"},
    {0x06376B, "8b8e000100006a028d96fc000000526a008d45f8508b8610010000518d55f0526a006a0050ff15????????5f5e8be55dc3", "handing the picture over"}}};
