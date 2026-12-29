// The wait before code of ours may go away. Without Windows, so test/perf_test.cpp can check it.
#pragma once
// Call it after every way into our code is closed. inside(): how many threads are in it. A thread that took the way in just before it was closed may count itself late, so nobody may be there at two looks 20 ms apart; if somebody is, it goes on waiting. Another hook that is busy now and then only makes it take longer.
template <class Inside, class Wait> static bool settled(Inside inside, Wait wait) { wait(50); for (int i = 0; i < 200; i++) { if (!inside()) { wait(20); if (!inside()) return true; } wait(5); } return false; }
