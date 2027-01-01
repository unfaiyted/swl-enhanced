// Lines of other programs that help to find a fault, and the sentence of ours that stands in a report in their place: src/sieve.h. Names and addresses of servers, accounts and folders in them stay out that way, whatever they look like.
// Also read by tools/forms.py (for install.ps1 and get.sh) and tools/swlreport.py (for old reports), line by line: one line each, {"how it begins", "what we say", a number follows}.
#pragma once
namespace phrases {
struct Phrase { const char *has, *says; bool number; };
static const Phrase CLIENT[] = { // ClientLog.txt
    {"HandleRead Error: The network connection was aborted by the local system", "the connection was ended from this side", false},
    {"HandleRead Error: ", "the connection broke", false},
    {"HandleWrite Error: ", "the connection broke while sending", false},
    {"Connecting to TerritoryManager at ", "asks for the server of a zone", false},
    {"DisconnectTerritoryManager() called", "leaves the server of a zone", false},
    {"Connecting to the Universe Manager at ", "asks for the server of the login", false},
    {"Lost connection to the territory manager", "the connection to the server of the zone is lost", false},
    {"Lost connection to the Territory Manager", "the connection to the server of the zone is lost", false},
    {"Lost connection to server", "the connection to the server is lost", false},
    {"Failed to connect to game server", "the server cannot be reached", false},
    {"Failed to connect to ", "a server cannot be reached", false},
    {"Login timed out", "the login took too long", false},
    {"Playfield loading timed out", "the server was too slow with a zone", false},
    {0, 0, false}};
static const Phrase LAUNCHER[] = { // Patcher.log
    {"Patch server nslookup (exitcode: ", "looked up the server for updates, result", true},
    {"Patch server nslookup: error", "could not look up the server for updates", false},
    {"failed with cURL error ", "a download failed, number", true},
    {"Fatal Error: Could not connect to patch server", "the server for updates cannot be reached", false},
    {"Fatal Error: Failed to download ", "a file that is needed could not be downloaded", false},
    {"Failed to download RDBHashes", "the list of the game's files could not be downloaded", false},
    {"FileTree initialized", "the list of the game's files is there", false},
    {0, 0, false}};
}
