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

// What is needed to have the launcher fetch single files (src/launcherorder.h). By itself: if something here is not as expected, only that is left out, and the panel and the controller work as ever. Where in the program: 0x400000 more than here. Study: docs/client/launcher.md, "Clothes, weapons and figures"
struct LauncherOrders { unsigned long order, save /* functions */, source, manager, errors /* downloads it gave up */, bytes /* received, 64 bit */, state /* of its patching thread */, marks /* three bytes: repair, compact, "Apply" */, ending, http /* the object of its downloads */, httpLock; LauncherCode code[9]; };
static const LauncherOrders launcherOrders = {0x06F240, 0x078900, 0x779230, 0x779268, 0x779260, 0x779248, 0x784B2C, 0x784C18, 0x779238, 0x786738, 0x784C78, {
    {0x06F240, "558bec83e4f881ecac000000a1????????5356578944241cb0118d7c2414e8cd3efdff8b7d0c8a57", "ordering a file"},
    {0x07B34A, "8b118b49045089959cfcffff8b55e46a00528d8588fcffff660fefc050660fd68588fcffff660fd68590fcffff898d98fcffffe8be3effff", "how the launcher itself orders one"},
    {0x0680C0, "558bec81ecb8040000538b5d0833c08945ec8b4b0856578945f8c745f003000000f6c101", "handing it to the downloads"},
    {0x0702B0, "558bec83e4f883ec2c568b75088b4678a9000000b0757c803d????????007436", "a file has come"},
    {0x078900, "558bec83e4f881ec1c010000807d0c00538b5d08568d43305789442414507408ff15????????eb44ff15????????85c00f84350500008b8388000000a9008000", "saving the index"},
    {0x058E53, "c7435c0e0000008b430485c0", "patching is done"},
    {0x04B430, "80b9af00000000b001740966c781af0000000001a2????????888116010000c3", "the mark for Apply"},
    {0x057E9F, "51b900260000ba????????a2????????c605????????0188", "the marks for repair"},
    {0x004E29, "a1????????c605????????013bc3745d8b908800000083ca08bf????????899088000000", "how the launcher ends"}}};
