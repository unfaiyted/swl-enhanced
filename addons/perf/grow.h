// More columns for perf.csv: sizes in the client that may grow while you play. Called on the addon's own thread, once per line.
#pragma once
namespace grow {
static const char HEAD[] = "";                              // names of the columns, each with a comma before it: ",a,b"
static bool start(HANDLE /*end*/) { return true; }          // look for the places once; end: stop waiting when this is set
static int line(char* o, int size) { *o = 0; return size; } // the values in the same order, each with a comma before it; empty for a place that was not found
static bool stop() { return true; }                         // take every hook out; false: client threads may still be in our code
}
