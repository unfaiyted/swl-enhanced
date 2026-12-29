// How long the client may take in new textures in one frame. No Windows and nothing of the client, so ./build.sh test can check it.
#pragma once
namespace spread {
struct Budget {
    enum { LEAST = 3, STEPS = 4 }; // ms in a frame; every frame in a row that leaves something over adds a quarter of a ms, so a long queue (a loading screen, a teleport) is not slowed down for long
    int late = 0;
    double allowed() const { return LEAST + (double)late / STEPS; }
    bool stop(double ms, bool more) const { return more && ms >= allowed(); } // asked after each texture, so at least one is done in every frame
    void end(bool left) { if (!left) late = 0; else if (late < 4000) late++; }
};
}
